# Architecture

## Runtime

Godot 4 runs `game/scenes/sandbox.tscn`. `sandbox.gd` owns army setup, catalog
filters, playback controls and session-only layout restoration. `main.gd`
provides shared UI, modal, localization and fixed-step scheduling helpers.

`arena_simulation.gd` is a standalone RefCounted simulation with a 50 ms step.
It owns units, team orders, attack windup, projectile impacts, damage and deaths.
Spatial buckets limit nearby target and separation queries. Both teams are
controllable; 400 units is the enforced population cap.

`battlefield.gd` renders terrain, animated sprites, selection and effects.
`minimap.gd` renders the same world coordinates. `sprite_frames.gd` selects
animation regions and timing; presentation does not apply combat damage.

## Data and assets

`game/data/units.json` defines base units. Python converters produce ignored
atlases and metadata under `game/assets/` from hash-verified references.
Generated unit metadata supplies stats, translated names and animation clips.
`game/locales/` supplies interface messages. English is the initial language;
preferences persist independently of the in-memory army layout.

## Verification

Python tests cover binary readers, animation conversion, inventory and locale
contracts. Godot tests exercise simulation, input, UI and scene boot using an
isolated profile. Visual checks still require a desktop session.
