#!/usr/bin/env python3
"""Writes the ROM config of a modified build, which dsd can pack without an ARM7 BIOS.

Usage: modified_rom_config.py ROM_CONFIG OUTPUT

ARM9 main holds the digest of every overlay, so a change to any overlay can change main's compressed size, which main
stores in its build info, inside the 0x4000 bytes that dsd compares with the original's before it reuses the secure
area's stored values. Only the first 0x800 bytes are encrypted, and those a mod leaves alone. This drops the hash that
dsd compares (`plaintext_sha1`) from a copy of the DSi config, next to OUTPUT, and points OUTPUT at the copy.

The header's secure area CRC and its hash of ARM9 with the secure area then stay the original's, so they don't describe
the modified ARM9. A changed ROM's header signature is invalid in any case.
"""

import re
import sys
from pathlib import Path


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    rom_config, output = Path(sys.argv[1]), Path(sys.argv[2])
    if rom_config.parent != output.parent:
        sys.exit("the output must be next to the ROM config, whose paths are relative to it")

    text = rom_config.read_text(encoding="utf-8")
    match = re.search(r"^dsi:\n  config: (.+)$", text, re.MULTILINE)
    if not match:
        sys.exit(f"{rom_config}: no DSi config")
    dsi_text = (rom_config.parent / match[1]).read_text(encoding="utf-8")
    dsi_text, count = re.subn(r"^  plaintext_sha1: .*\n", "", dsi_text, flags=re.MULTILINE)
    if count != 1:
        sys.exit(f"{match[1]}: expected one plaintext_sha1, found {count}")

    dsi_output = output.with_name("dsi_modified.yaml")
    dsi_output.write_text(dsi_text, encoding="utf-8")
    output.write_text(text[:match.start(1)] + dsi_output.name + text[match.end(1):], encoding="utf-8")


if __name__ == "__main__":
    main()
