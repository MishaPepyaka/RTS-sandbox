# RTS Sandbox

A free, single-player battle sandbox built with Godot 4. Assemble two armies,
control either side, and test mixed battles with 149 unit variants: Warcraft II
(38), StarCraft (58), and Red Alert (53). English is the default; Russian is
available from the language selector.

## Run locally

Install Godot 4.7, Python 3 and the converter dependencies:

```sh
python -m pip install -r tools/requirements-sprites.txt
./run-demo.sh
```

Place source downloads at the paths listed in `references/manifest.json`.
The launch script prepares verified local sprite references and imports Godot
assets. Download provenance and preparation details are in
[references/README.md](references/README.md). Original game assets are not
included in Git and retain their owners' rights.

## Play

Choose a game, unit, team and quantity. Place squads, then press **Fight!**.
Drag to select; right-click to move or attack. `1`/`2` switches teams,
`A` enables attack-move, `S` holds position and `Space` pauses.
**Restore setup** replays the last arrangement. Up to 400 units are supported.
See [controls and limitations](docs/sandbox.md).

## Development

```sh
python -m unittest discover -s tests -v
python tools/test_demo.py
```

The Godot runner isolates preferences and checks combat, animation, selection,
localization, layout and scene startup. Run checks after commits. Headless
checks do not substitute for a visual playtest. See [architecture](docs/architecture.md).

## License

Original project code and documentation use [PolyForm Noncommercial 1.0.0](LICENSE).
You may use, modify and share them for permitted noncommercial purposes.
This is source-available software; the commercial-use restriction means it is
not OSI open source. The project is a free fan sandbox, without affiliation
or endorsement by the original games' publishers.

This license does not grant rights to third-party game artwork or trademarks.
See [third-party notices](THIRD_PARTY_NOTICES.md) before redistributing assets.
