"""expansion_config.py's reading of the config headers and its changes of the later generations.

    .venv/bin/python -m unittest tools.data.test_expansion_config
"""
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

from tools.data import expansion_config
from tools.data.datajson import DataError

GENERAL = "#define GEN_5 5\n#define GEN_6 6\n#define GEN_9 9\n#define GEN_LATEST GEN_9\n"
BATTLE = """#ifndef GUARD
#define GUARD
#include "config/general.h"
#ifdef EXPANSION
#define B_MOVES GEN_LATEST // the newest
#else
#define B_MOVES GEN_5
#endif // EXPANSION
#endif
"""
SCHEMA = {"type": "object", "additionalProperties": False,
          "properties": {"power": {"type": "integer", "maximum": 255}, "stats": {"type": "object"},
                         "flags": {"type": "array"}}}


class ConfigTests(unittest.TestCase):
    def value(self, battle, expansion):
        with tempfile.TemporaryDirectory() as temp, patch.object(expansion_config, "INCLUDE_DIR", Path(temp)):
            (Path(temp) / "config").mkdir()
            (Path(temp) / "config/general.h").write_text(GENERAL)
            (Path(temp) / "config/battle.h").write_text(battle)
            return expansion_config.config_value("config/battle.h", "B_MOVES", expansion)

    def test_the_build_chooses_the_value(self):
        self.assertEqual(self.value(BATTLE, True), 9)
        self.assertEqual(self.value(BATTLE, False), 5)
        self.assertEqual(self.value(BATTLE.replace("GEN_LATEST", "GEN_6"), True), 6)

    def test_what_it_cannot_read_is_an_error(self):
        for battle in (BATTLE.replace("GEN_LATEST", "GEN_NEXT"), BATTLE.replace("GEN_LATEST", "B_MOVES"),
                       BATTLE.replace("#ifdef EXPANSION", "#if EXPANSION"), "#define OTHER 1\n"):
            with self.assertRaises(DataError):
                self.value(battle, True)


class GenerationTests(unittest.TestCase):
    DATA = {"power": 40, "stats": {"hp": 1, "speed": 2}, "flags": ["A", "B"],
            "generations": {"GEN_7": {"power": 60}, "GEN_6": {"power": 50, "stats": {"speed": 3}, "flags": ["B"]}}}

    def data(self, generation):
        return expansion_config.for_generation(self.DATA, generation, SCHEMA, "test")

    def test_the_changes_apply_up_to_the_generation(self):
        self.assertEqual(self.data(5), {"power": 40, "stats": {"hp": 1, "speed": 2}, "flags": ["A", "B"]})
        self.assertEqual(self.data(6), {"power": 50, "stats": {"hp": 1, "speed": 3}, "flags": ["B"]})
        self.assertEqual(self.data(9), {"power": 60, "stats": {"hp": 1, "speed": 3}, "flags": ["B"]})
        self.assertEqual(self.DATA["stats"], {"hp": 1, "speed": 2})

    def test_a_field_can_have_its_own_generation(self):
        self.assertEqual(expansion_config.for_generation(self.DATA, 5, SCHEMA, "test", {"flags": 6}),
                         {"power": 40, "stats": {"hp": 1, "speed": 2}, "flags": ["B"]})
        self.assertEqual(expansion_config.for_generation(self.DATA, 9, SCHEMA, "test", {"flags": 5}),
                         {"power": 60, "stats": {"hp": 1, "speed": 3}, "flags": ["A", "B"]})

    def test_the_result_is_checked(self):
        with self.assertRaises(DataError):
            expansion_config.for_generation({"power": 1, "generations": {"GEN_6": {"power": 256}}}, 6, SCHEMA, "test")


if __name__ == "__main__":
    unittest.main()
