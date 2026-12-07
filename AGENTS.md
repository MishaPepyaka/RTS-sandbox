# Repository Guidelines

## Scope and Workflow
This repository contains a single-player RTS battle sandbox. Use local Git;
do not push unless requested. Commit completed tasks, then run relevant tests
against the committed tree. Report results and material limitations. Add
meaningful regression tests when changing behavior.

## Agent Task Flow
Read this file and `TASKS.md` first. Follow `docs/agent-workflow.md` when taking
or delegating work. Execute only approved `ready` tasks with satisfied dependencies.
Use one agent for small tasks; delegate only independent work with disjoint file
ownership. The coordinator assigns tasks and updates the queue; workers do not
claim tasks concurrently. Pass a short task brief rather than full chat history.
Read only relevant files, report concise results, and run checks after commits.

## Project Structure
Godot runtime scripts, scenes, interface translations and integration tests live
in `game/`. `game/data/` contains unit definitions and import reports. `tools/`
contains Python asset converters and the isolated Godot test runner; `tests/`
covers converters and content contracts. `docs/` explains architecture and
controls. `references/manifest.json` records source URLs, hashes and provenance.
Generated atlases and downloaded archives are ignored by Git.

## Development Commands
- `./run-demo.sh`: prepare local assets, import resources and launch the sandbox.
- `./run-sandbox.sh`: launch the same battle sandbox directly.
- `python tools/prepare_demo.py`: verify references and generate runtime atlases.
- `python -m unittest discover -s tests -v`: run Python regression tests.
- `python tools/test_demo.py`: run headless Godot checks with isolated preferences.

## Style and Languages
Use tabs in GDScript, four spaces in Python and two spaces in JSON. Use English
identifiers, snake_case functions and stable unit IDs. Follow adjacent formatting;
there is no separate formatter configuration. Keep simulation independent of
presentation. Player-facing messages belong in locale catalogs. Default to
English, offer Russian, persist the selection and fall back to English.

## Testing and Reviews
Cover orders, combat, delayed impacts, animations, selection, catalog filtering,
localization and layout. Name Python tests `test_*.py`; engine checks live in
`game/tests/`. No numerical coverage threshold is configured. Perform desktop
visual checks when available and distinguish them from headless checks.
Use short imperative commit subjects. PR descriptions should explain changed
behavior and validation; attach screenshots for visible UI changes when possible.

## Assets and Licensing
Preserve provenance and third-party notices. The noncommercial project license
does not relicense original game artwork. Keep credentials, personal preferences,
caches and generated exports out of Git.
