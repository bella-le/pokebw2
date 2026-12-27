# Build details

The [README](../README.md#build) covers the standard build and required ROM filenames and SHA1s.

## Requirements

Use Linux, WSL on Windows, or macOS with Python 3.11+, ninja, and LLVM. Both `clang` and `llvm-objcopy` must be on
your `PATH`; they assemble the game's scripts.

`configure.py` downloads a [pinned wibo build](https://github.com/fuddlesworth/wibo/releases/tag/pokebw2-sjis-1),
a [pinned sjiswrap build](https://github.com/fuddlesworth/sjiswrap/releases/tag/v1.2.2-pokebw2.1), objdiff, the
Metrowerks CodeWarrior tools and dsd. The Metrowerks tools are Windows programs, run through wibo, and the compilers
also through sjiswrap, which gives them the UTF-8 sources in Shift JIS, the encoding of the game's own text.
The pinned build includes upstream's Win32 x87 initialization, so compiler output is consistent on Linux and macOS.
`configure.py` checks the SHA256 of wibo and sjiswrap and replaces older cached binaries. To use an existing Wine
installation instead:

```sh
python3 configure.py --wine wine
```

### macOS

The downloaded macOS wibo build is x86-64. Apple silicon requires Rosetta 2:

```sh
softwareupdate --install-rosetta
```

The build invokes GNU `sha1sum`, and Homebrew's LLVM is not linked by default. Install the tools and add them to your
`PATH`:

```sh
brew install coreutils ninja llvm xz
export PATH="$(brew --prefix coreutils)/libexec/gnubin:$PATH"
export PATH="$(brew --prefix llvm)/bin:$PATH"
```

## ROMs and verification

Supply your own dumps at `orig/baserom_b2_us.nds` and/or `orig/baserom_w2_us.nds`, matching the SHA1s in the README.
`tools/build/verify_dsi_rom.py` can also check a dump against the digests in its header.

`configure.py` selects every version with an available base ROM, or the versions passed as arguments:

```sh
python3 configure.py b2_us w2_us
ninja
```

`ninja` extracts and delinks each ROM, compiles the sources, links with `mwldarm`, rebuilds the ROM and checks its
SHA1. `ninja progress` prints matching progress.

## dsd toolchain

The build uses DSi hybrid support from the `dsi-hybrid` forks of
[ds-rom](https://github.com/fuddlesworth/ds-rom/tree/dsi-hybrid) and
[ds-decomp](https://github.com/fuddlesworth/ds-decomp/tree/dsi-hybrid).

`configure.py` updates dsd when `DSD_VERSION` changes. `--dsd-from-source` builds that release with Cargo instead
of downloading a binary. To use your own build, pass `--dsd PATH` or copy it to `tools/dsd`; a copy without
`tools/dsd.rev` is never replaced.

## Testing in an emulator

`tools/emulator/play.py` plays a ROM without a window, from a list of key presses, and writes a sheet of screenshots:

```sh
python3 -m venv .venv && .venv/bin/pip install py-desmume pillow
.venv/bin/python tools/emulator/play.py build/pokewhite2_us.nds sheet.png --sav orig/saves/w2.sav \
    continue SELECT+R:8:120:s
```

That goes from the title screen into the saved game and opens the debug menu. `orig/saves/` isn't committed: make
`w2.sav` and `b2.sav` once, with `intro`, then a save from the X menu, and `--save-sav`. Its docstring has the steps.

## Modified builds

- `python3 configure.py --bugfix` enables fixes guarded by `BUGFIX`. Only files marked complete are linked from C,
  so fixes in incomplete files do not apply yet.
- `python3 configure.py` builds the expansion, with the features chosen in `include/config/`, such as
  `B_CRIT_MULTIPLIER` in `config/battle.h`. Each is set to the generation whose behavior it takes. Some choose the
  values of the data in `res/` too, such as `B_UPDATED_MOVE_DATA`: see
  [Later generations' values](data.md#later-generations-values).
- `config/debug.h`'s `DEBUG_MENU` adds a debug menu to the field: hold R and press SELECT. It gives Pokémon and items,
  starts battles, warps, and edits flags; its script is `res/field/scripts/global_debug_menu.s`. A field script that
  uses an undefined name still assembles, with 0 in its place: check a new one with `llvm-nm -u` on its `.o` in `build/`.
- `python3 configure.py --matching` leaves the features out (they are all `GEN_5`) and checks the ROM's SHA1, which
  fails now that the expansion adds script and text files of its own.
- `python3 configure.py --shift 0x100` moves the code to test changes in code size. See
  [Shifting](configs.md#shifting).

Run `ninja` after configuring. Every build but `--matching` skips the matching checks.
