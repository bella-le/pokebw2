"""The expansion's configs in include/config/, read by the data packers, so that one setting there chooses the behavior
of the code and the values of the data.

A config is a generation, GEN_5 to GEN_9 of config/general.h, and a build that isn't the expansion's defines no
EXPANSION, which gives every config its value under #else, the original game's. A data file (res/moves/<move>/data.json,
res/pokemon/<species>/data.json) has the original values in its own fields and the later generations' changes in
"generations":

    "power": 95,
    ...
    "generations": {
        "GEN_6": { "power": 90 }
    }

for_generation applies the changes up to the configured generation, oldest first; a field can have a config of its own,
as the types have. An object's changes are of the
fields they name ("base_stats": { "attack": 90 }), and a list's are the whole new list.
"""
import copy
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from tools.data.datajson import ROOT, DataError, evaluate, label, validate  # noqa: E402

INCLUDE_DIR = ROOT / "include"
DIRECTIVE = re.compile(r"\s*#\s*(\w+)\s*(.*?)\s*(?://.*)?$")


def read_header(path: Path, macros: dict[str, str]):
    """Adds the macros that a config header defines to macros, which has those defined before it. The headers use only
    #ifdef, #ifndef, #else, #endif, #include and #define, so any other directive is an error."""
    where = label(path)
    taken: list[bool] = []  # Whether the lines of each open conditional are read
    for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        match = DIRECTIVE.match(line)
        if match is None:
            continue
        directive, rest = match.groups()
        if directive in ("ifdef", "ifndef"):
            taken.append((rest in macros) == (directive == "ifdef"))
        elif directive in ("else", "endif"):
            if not taken:
                raise DataError(f"{where}:{number}: #{directive} without a condition")
            condition = taken.pop()
            if directive == "else":
                taken.append(not condition)
        elif directive not in ("include", "define"):
            raise DataError(f"{where}:{number}: the data packers don't read #{directive} in a config header")
        elif all(taken) and directive == "include":
            read_header(INCLUDE_DIR / rest.strip('"'), macros)
        elif all(taken):
            name, _, value = rest.partition(" ")
            macros[name] = value.strip()


def config_value(header: str, name: str, expansion: bool) -> int:
    """Returns the value of a config of a header in include/, as "config/battle.h", in the expansion's build or in
    the original game's."""
    path = INCLUDE_DIR / header
    macros = {"EXPANSION": ""} if expansion else {}
    read_header(path, macros)
    if name not in macros:
        raise DataError(f"{label(path)}: {name} is not defined")
    # A value can be another macro, as GEN_LATEST is, whose own value is read first
    values: dict[str, int] = {}
    pending = [name]
    while pending:
        words = [word for word in re.findall(r"\b[A-Za-z_]\w*\b", macros[pending[-1]])
                 if word in macros and word not in values]
        if set(words) & set(pending):
            raise DataError(f"{label(path)}: {name} is defined by itself")
        if words:
            pending += words[:1]
            continue
        macro = pending.pop()
        try:
            values[macro] = evaluate(macros[macro], values)
        except (NameError, SyntaxError):
            raise DataError(f"{label(path)}: {macro} is {macros[macro]!r}, not a number or a generation") from None
    return values[name]


def merge(data: dict, changes: dict):
    for field, item in changes.items():
        if isinstance(item, dict) and isinstance(data.get(field), dict):
            merge(data[field], item)
        else:
            data[field] = copy.deepcopy(item)


def for_generation(data: dict, generation: int, schema: dict, where: str, fields: dict[str, int] | None = None) -> dict:
    """Returns a data file's data as of a generation: its own fields with the changes of its "generations" up to
    that one, checked against the schema again. fields gives a generation of its own to some of the fields."""
    fields = fields or {}
    changes = {int(name.removeprefix("GEN_")): fields for name, fields in data.get("generations", {}).items()}
    result = {field: copy.deepcopy(item) for field, item in data.items() if field != "generations"}
    for number in sorted(changes):
        merge(result, {field: item for field, item in changes[number].items()
                       if number <= fields.get(field, generation)})
    try:
        validate(result, schema, "")
    except DataError as error:
        upto = ", ".join([f"GEN_{generation}", *(f"GEN_{number} for {field}" for field, number in fields.items())])
        raise DataError(f"{where}: with the changes up to {upto}: {error}") from None
    return result
