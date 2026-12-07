# Classic RTS sprite references

Downloaded on 2026-12-04 for the requested local reference collection. Original files live in `downloads/`, excluded from Git. The user-requested local demo stages verified sprite sheets into ignored `game/assets/` via `tools/prepare_demo.py`; see [sandbox scope](../docs/sandbox.md). The tracked manifest records exact download URLs, sizes, and SHA-256 hashes. Run `python tools/check_references.py` to verify the local collection.

## Warcraft II

Ten PNG sheets from the [DevCrumbs Warcraft-II project](https://github.com/DevCrumbs/Warcraft-II), pinned to commit `fd4fab4c629783d6acc18c34bdaac15fcfb54dd1`: Footman, Archer, Grunt, human buildings, orc buildings, summer tiles, Troll Axe Thrower, Gryphon Rider, Dragon, and projectile effects; also `config.xml` for frame coordinates. These are the project's arranged sheets, not a verified complete dump of original animations.

The [Spriters Resource catalog](https://www.spriters-resource.com/ms_dos/warcraftii/) also lists workers, ships, effects, and terrain. Direct PNG retrieval from that site returned HTTP 403 here; none of those downloads is counted as saved.

## StarCraft

`starcraft/bwmapgfx.zip` contains 472 GRP files and eight terrain tilesets, from [bwmapgfx](https://github.com/dada78641/bwmapgfx), commit `997130ec718841ef74e0aafe29a193aa66bec975`. These are native game resources, not PNG animation atlases. The publisher describes this collection as graphics for map and replay rendering; completeness of unit animation sequences is not established. The sandbox converter exports 58 unit variants with idle, movement, attack and death timelines from the additional IScript/image/sprite tables. Badlands terrain is decoded from its native tile files.

## Red Alert

`red-alert/ra-quickinstall.zip` is the original-resource package distributed through the [OpenRA mirror list](https://www.openra.net/packages/ra-quickinstall-mirrors.txt). ZIP integrity passes, and SHA-1 matches `44241f68e69db9511db82cf83c174737ccda300b` in [OpenRA's installer definition](https://github.com/OpenRA/OpenRA/blob/bleed/mods/ra-content/installer/downloads.yaml). The sandbox converter extracts MIX/SHP resources into 53 unit atlases.

## Cossacks

`cossacks/` contains a rendered building example, a test GP file, and its palette from [Gpak-tools](https://github.com/klym1/Gpak-tools). This is a small format sample, not a full Cossacks sprite set. The tool supports Cossacks GP decoding; extracting a complete collection requires original game archives. The sample's exact game edition and unit identification have not been verified.

## Provenance and use

These downloads are not licensed as original assets for RTS Sandbox. Blizzard graphics remain Blizzard property, as stated by [bwmapgfx](https://github.com/dada78641/bwmapgfx) and the [Warcraft project art notes](https://github.com/DevCrumbs/Warcraft-II/wiki/6.-Art-Bible). [OpenRA](https://www.openra.net/legal/) explicitly distinguishes its engine license from EA's original assets. No reuse license for the Gpak sample artwork was established. Preserve this provenance when reviewing or converting files.

## Conversion metadata

Red Alert frame-sequence facts in `game/data/ra_sequences.json` were derived from
[OpenRA sequences at b70cab2](https://github.com/OpenRA/OpenRA/tree/b70cab2b43d831039b21528ac88f46180ae02b88/mods/ra/sequences).
The independent Python format readers reference OpenRA MIX/SHP, LCW and XOR
format handling. StarCraft filenames were checked against
[ShieldBattery/bw-chk](https://github.com/ShieldBattery/bw-chk/blob/master/units.js).
See [sandbox coverage](../docs/sandbox.md) for missing files and limitations.

## Animation fixes

`starcraft/iscript.bin`, `images.dat`, `images.tbl` and `sprites.dat` come from
[PyMS's bundled reference data, commit 6e325d2e9474716fa2be3aca6479ff7d29dbaab5](https://github.com/poiuyqwert/PyMS/tree/6e325d2e9474716fa2be3aca6479ff7d29dbaab5/PyMS/MPQ).
The manifest pins each URL, size and SHA-256. The independent visual IScript
reader uses the format definitions in PyMS `IScriptBIN`, `ImagesDAT` and
`CodeCommands`; it does not execute downloaded Python or a game executable.

[OpenRA's palette documentation](https://github.com/OpenRA/OpenRA/wiki/Palettes-and-Remaps)
identifies Red Alert index 4 as a shadow. The importer maps this index to
translucent black rather than showing its placeholder green palette color.

## Additional Warcraft II units

`warcraft2/maindat.war` is the original graphics archive included in
[war2tools at f782a6614d240547f029728a2d4bbb306768e804](https://github.com/war2/war2tools/tree/f782a6614d240547f029728a2d4bbb306768e804/data).
The format and archive-entry mapping were checked against war2tools `sprites.c`
and Wargus `wartool.cpp`/`wartool.h`. Original artwork retains its game-owner
rights; the tools' source licenses do not license this artwork.

The three `wargus-*.lua` reference files are from
[Wargus at 24672aed09c5732f555fad4d52f24ce6f050ae32](https://github.com/Wargus/wargus/tree/24672aed09c5732f555fad4d52f24ce6f050ae32/scripts).
They remain ignored downloads with their original license headers. Only derived
frame indices and waits are stored in `game/data/warcraft_sequences.json`.
The importer adds 28 distinct new sprite sets and four explicitly marked upgrades
that share art. `game/data/warcraft_roster.json` records source entries, palette
selection, localization and demo stats. All downloads have hashes in the manifest.
