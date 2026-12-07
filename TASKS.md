# Task queue

Only user-approved work enters `ready`. Ideas remain `proposal` until approved.
The coordinator owns this file; workers request assignments rather than editing it.

| ID | Status | Owner | Task / acceptance | Files | Depends on | Validation |
| --- | --- | --- | --- | --- | --- | --- |
| FLOW-001 | done | coordinator | Document concise task intake, delegation and delivery | AGENTS.md, TASKS.md, docs/agent-workflow.md | — | Documentation links and diff checks |

No ready tasks currently. Do not start UI implementation until a variant and
implementation scope are selected. Existing UI images are design previews.

## Task fields

Each new row must specify one observable outcome, acceptance criteria, allowed
files or directories, dependencies and a relevant validation command. Split work
when it has independent outcomes, not merely to occupy available agents.

Statuses: `proposal` → `ready` → `active` → `review` → `done`.
Use `blocked` with the exact missing input; return to `ready` when resolved.
Move older completed rows to a short archive only when this queue becomes noisy.
