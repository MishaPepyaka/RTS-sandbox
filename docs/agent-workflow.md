# Agent workflow

## 1. Intake

Read `AGENTS.md`, `TASKS.md` and `git status --short`. The coordinator converts the
user's approved request into small, testable tasks. Include outcome, acceptance,
file ownership, dependencies and validation. Do not invent backlog work.

Pick the first `ready` task whose dependencies are `done`. The coordinator records
its owner and marks it `active` before dispatch. A worker receives one task at a
time. No ready tasks means report that state; do not poll or manufacture work.

## 2. Choose execution size

Use one agent for documentation, small fixes and tightly coupled changes.
Delegate only when at least two substantial tasks can proceed independently.
Default to at most two workers plus the coordinator; use fewer whenever sufficient.
Do not create separate planning, research or review agents for routine changes.

Workers must have disjoint writable files. Serialize changes to shared files;
the coordinator owns integration, shared tests and queue edits. Workers must not
reset, stash, stage, commit or push another worker's changes. In a shared checkout,
only the coordinator commits. Use isolated worktrees when isolation is necessary,
then integrate completed commits sequentially and validate the resulting tree.

## 3. Dispatch a compact brief

Prefer a fresh agent context (`fork_turns="none"` where supported). Send only:

```text
Task: ID — observable outcome
Repo: /home/misha/Projects/RTS
Read: AGENTS.md, docs/agent-workflow.md, relevant paths/lines
Write: exact owned files
Accept: observable completion conditions
Check: relevant commands
Constraints: dependencies, interface contracts, user decisions
Return: changed files; checks/results; blockers or integration notes
```

Supply any relevant user instruction missing from repository documents. Never
copy the entire conversation or dump large source files into the brief. Workers
do not delegate further unless explicitly assigned that responsibility.

## 4. Work with bounded context

Search with `rg` before reading; inspect matching functions and their callers.
Read wider only when dependencies or failures require it. Do not repeatedly read
unchanged instructions, generated atlases, archives or complete test logs.
Batch independent reads. Keep successful command output short; inspect useful
failure details. Use repository facts before web research; browse when external
or current information is needed. Avoid speculative refactors.

Send updates on a finding, blocker or completed result, not every tool call.
Keep progress visible during long work. Ask for missing decisions only when they
block the task; continue independent authorized work while waiting.

## 5. Integrate and verify

Workers return changed paths, a short behavior summary and validation results.
The coordinator marks `review`, inspects the diff and acceptance criteria, and
commits the completed change. Run relevant checks **after the commit**:

- Documentation only: `git show --check HEAD` and changed local link checks.
- Python converters: affected unittest modules; broaden for shared readers.
- Gameplay/UI: `python tools/test_demo.py`; Python checks if data tools changed.
- Shared import/runtime changes: both full Python and Godot suites.

Add meaningful regression coverage for behavioral changes. Reuse unchanged test
results during development, but do not skip the post-commit checks. Failures need
a fix commit and another relevant run. Do not repeat passing suites without a
new change or unresolved concern. Mark `done` only after acceptance and checks
pass. Queue-only bookkeeping needs documentation checks, not gameplay reruns.

## 6. Deliver and stop

Report outcome, commit ID, checks and remaining limitations in a few lines.
Push only when requested. Take the next approved ready task if it is within the
current request; otherwise stop. This queue is a coordination convention, not an
installed background scheduler: agents take tasks only during an active run.
