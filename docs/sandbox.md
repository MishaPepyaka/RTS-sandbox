# Battle sandbox

Launch `./run-demo.sh` or `./run-sandbox.sh`.
Filter the catalog by game and search English/Russian names or stable unit IDs.
Select blue/red, a unit, and quantity; click the battlefield to place it or
use **Add to team zone**. Placement works while paused. **Fight!** records the
current layout and orders both armies to engage. **Restore setup** restores
that layout at full health. Layouts last for the current session.

## Controls

- Drag a green selection rectangle; right-click ground to move or an enemy to attack.
- Shift-click adds/removes a unit; Shift-drag adds a group. Double-click or
  Ctrl-click selects friendly units of the same type within the current view.
- Selected friendlies have green ellipses; inspected enemies have red ellipses.
  Segmented health bars change from green to yellow/red as health falls.
- `1` / `2`: control blue / red; `A`: attack-move; `Space`: pause.
- `Delete`: remove selected friendly units; `Home`: center the arena.
- Mouse wheel: zoom; arrow keys: pan. Right-click cancels placement or an armed command.
- **Move** / **Attack** then click the battlefield to issue a movement / attack-move
  order during playback. **Stop** holds position. Orders retain existing pause behavior.
- Groups contain 1–100 units; the total limit is 400. Playback: 0.5×, 1×, 2×.

## Available assets and behavior

The catalog exposes 149 variants: Warcraft II (38), StarCraft (58), and
Red Alert (53). Support, transport and creature entries are included;
healing, cargo, spells, cloaking and original faction rules are not implemented.
Naval units can move over the arena's flat ground. Team rings identify armies;
original sprite palette colors do not indicate ownership. Stats are demo presets.

Warcraft II has directional walking, attacks and deaths from the source XML
(dragon attack is a single pose). Red Alert infantry uses available walk,
shoot and death sequences; vehicles mostly use facings and turret composites.
StarCraft uses frame sequences and waits extracted from IScript for idle,
movement, attacks and death, with eight facings, turret/engine overlays and
separate death sprites. Units whose original bodies are static (such as some
vehicles) retain static bodies; no artificial walking is added. This is a visual
IScript reader, not the full game VM: random/conditional gameplay branches,
audio, special abilities and exact original combat rules are not reproduced.

Native plasma, rockets, grenades, acid and cannon shells have separate flight
and impact clips. Small-arms tracers and hydralisk needles are drawn directly;
Warcraft arrows, axes, fire and frost retain their original sheet. Effect sprites
are centered on their flight position. Red Alert palette index 4 is decoded as
a translucent black shadow, leaving genuine green artwork intact.
Damage occurs on impact, with enemy-only splash.
Melee cannot hit flying targets; support entries do not attack.

Cossacks downloads contain building samples, not troops. Nine requested
Red Alert variants lack separate matching SHP files (Flak truck and civilian
3–10). The exact inventory is in `game/data/native_import_report.json`.

## Preparation and verification

`tools/prepare_demo.py` verifies original archive hashes and stages ignored
PNG atlases plus `game/assets/native_stamp.json`. `tools/import_native_units.py`
reads GRP, MIX and SHP, caches by input hashes and exports frame coordinates.
Install `tools/requirements-sprites.txt` for these converters. No game executable
is run. See `references/manifest.json` for downloaded archive provenance.

Warcraft animation facts come from DevCrumbs/Warcraft-II's pinned `config.xml`.
Red Alert sequence facts were extracted from OpenRA `mods/ra/sequences/`;
format references are OpenRA's MIX/SHP, LCW and XOR readers. StarCraft filenames
were checked against ShieldBattery/bw-chk's `units.js`. Generated atlases retain
the original games' asset rights and are intended for this local reference demo.

Run `python -m unittest discover -s tests -v` and `python tools/test_demo.py`.
The latter tests arena combat, all catalog entries, filtering,
localization and scene startup in an isolated user profile. Headless checks
do not replace a desktop visual playtest.

## Tactical Minimal UI and terrain

The sandbox uses flat charcoal panels, cyan catalog selection and an amber Fight
button. The top toolbar displays army counts, combat counters, playback and language.
The left column contains the searchable catalog, team/quantity controls, placement
and add-to-zone actions, with the minimap below. Search matches both English and
Russian names regardless of the selected UI language. Only the catalog list scrolls.

The bottom HUD shows selected-unit information and twelve real atlas thumbnails.
Clicking a thumbnail isolates that unit; Shift-click removes it. Twelve is a display
limit, not a selection cap. Move, Attack and Stop sit beside six secondary buttons:
Select team (◎), Remove selected (−), Restore setup (↶), Clear (×), Example armies
(▦) and Help (?). Hover a button for its translated action name. Long status text
and selected-unit details are also available in tooltips.

The native layout and input routing pass automated checks in English and Russian
at 1280×720 and 1440×900. Desktop visual acceptance is **pending** because the
implementation environment cannot connect to X11 or Wayland. See the
[review status and screenshot procedure](ui-review/README.md).

The terrain and minimap use actual StarCraft Badlands dirt megatiles decoded from
CV5/VX4/VR4/WPE. Common left/right variants are placed deterministically; this
flat arena does not implement StarCraft's isometric elevation/pathing system.

`tools/starcraft_animation.py`, `tools/projectile_sprites.py` and
`tools/starcraft_terrain.py` generate the ignored runtime atlases and metadata.
IScript, image tables and sprite-image mapping are hash-verified downloads from
[PyMS at 6e325d2](https://github.com/poiuyqwert/PyMS/tree/6e325d2e9474716fa2be3aca6479ff7d29dbaab5/PyMS/MPQ).
Frame canvases share stable anchors, so larger death/overlay images do not move
the standing unit. UI icon regions exclude transparent canvas padding.

## Expanded Warcraft II roster

The 38 Warcraft II entries include the initial six, 28 additional sprite sets,
and four upgrades sharing existing art (paladin, ogre-mage, ranger, berserker).
New groups include peasants/peons, knights/ogres, mages/death knights,
ballistae/catapults, demolition squads, transports/tankers, warships/submarines,
flying scouts, summoned units and three critters. Warcraft entries appear under
the existing game filter with English and Russian names.

`tools/warcraft_sprites.py` reads the hash-verified original `maindat.war`,
decodes its compressed entries and exports eight directions from five source
facings. Frame/wait sequences come from pinned Wargus animation definitions;
`tools/extract_warcraft_sequences.py` extracts only numeric facts without running
Lua. The frame release time drives attack windup, including slow siege weapons.
Ships with single-frame movement preserve their original directional poses.
Special abilities, demolition suicide, harvesting, healing and transport cargo
are not implemented for these sandbox entries. Ships still move on flat ground.
