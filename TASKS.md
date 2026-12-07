# Task queue

Only user-approved work enters `ready`. Ideas remain `proposal` until approved.
The coordinator owns this file; workers request assignments rather than editing it.

| ID | Status | Owner | Task / acceptance | Files | Depends on | Validation |
| --- | --- | --- | --- | --- | --- | --- |
| FLOW-001 | done | coordinator | Document concise task intake, delegation and delivery | AGENTS.md, TASKS.md, docs/agent-workflow.md | — | Documentation links and diff checks |
| UI-B-01 | done | coordinator | Define minimal theme and layout contract | game/scripts/tactical_theme.gd, docs/tasks/ui-b.md | — | Godot import; contrast and layout review |
| UI-B-02 | done | catalog | Implement left catalog, team and spawn controls | game/scripts/tactical_catalog.gd, game/locales/*.json | UI-B-01 | Catalog component checks; locale parity |
| UI-B-03 | done | hud | Implement top toolbar and bottom selection/command HUD | game/scripts/tactical_hud.gd | UI-B-01 | HUD component checks |
| UI-B-04 | done | coordinator | Integrate components and move minimap to left column | game/scripts/sandbox.gd, game/scripts/main.gd, game/scripts/minimap.gd, game/scripts/battlefield.gd | UI-B-02, UI-B-03 | Godot integration suite |
| UI-B-05 | done | coordinator | Verify input, localization and responsive layout | game/tests/test_arena.gd, tests/test_demo_catalogs.py | UI-B-04 (coordinated integration) | Godot suite; locale tests |
| UI-B-06 | blocked | coordinator | Review screenshots and document delivered UI | docs/sandbox.md, docs/ui-concepts.md, docs/ui-review/ | UI-B-05 | Desktop review at both sizes/languages; documentation checks |

## UI-B — Tactical Minimal

Selected direction: [variant B](docs/ui-concepts/b-tactical-minimal.png).
Implementation brief and acceptance: [UI-B](docs/tasks/ui-b.md).
Implementation was authorized in the subsequent UI request. UI-B-01 through
UI-B-05 passed post-commit validation; desktop visual acceptance is tracked below.
The parent task is complete only when UI-B-01 through UI-B-06 are done.

UI-B-06 blocker: sandbox desktop launch cannot connect to X11 or Wayland.
[Review status and capture instructions](docs/ui-review/README.md) record the
remaining four runtime screenshots and visual checks. UI implementation and
automated verification are complete; visual acceptance is not.

## Task fields

Each new row must specify one observable outcome, acceptance criteria, allowed
files or directories, dependencies and a relevant validation command. Split work
when it has independent outcomes, not merely to occupy available agents.

Statuses: `proposal` → `ready` → `active` → `review` → `done`.
Use `blocked` with the exact missing input; return to `ready` when resolved.
Move older completed rows to a short archive only when this queue becomes noisy.
