# UI-B: Tactical Minimal

## Outcome

Implement [concept B](../ui-concepts/b-tactical-minimal.png) as native Godot
controls: charcoal panels, cyan selection/spawn accents, amber Fight button,
compact typography and a large battlefield. The image is a visual reference;
do not use it as a screenshot background or copy its invented stats and labels.
Retain all 149 units, simulation behavior, English/Russian support and controls.

## Layout and scope

- Top: title, both team counts, Fight, Pause, speed and language selection.
- Left: game filter, search, scrollable unit thumbnails, team, quantity and Spawn;
  minimap below. Use actual catalog icons and translated names.
- Center: battlefield fills the remaining space above the bottom HUD.
- Bottom: selected-unit count/info, up to 12 selectable icons, Move/Attack/Stop.
  Keep larger selections intact. Keep Restore, Clear, Example armies, Remove
  selected and Help accessible through compact secondary controls.
- Use the image's docked arrangement; no metal ornament, screws or CRT effects.
  At 1280×720 and 1440×900, controls must remain usable without overlapping the
  battlefield input region. Scroll the catalog rather than shrinking text.

No simulation rebalance, new abilities, extra game modes or asset reimport is
part of this task. Do not remove functions merely absent from the concept image.

## UI-B-01 — Theme and component contract

Create a reusable theme with named colors, spacing, typography and control states.
Record exact panel dimensions and minimum sizes here before handing off workers.
Define component construction, signals and refresh methods for catalog and HUD.
The coordinator owns simulation state and connects signals in `sandbox.gd`;
components display supplied data and emit user intent. Avoid a new UI framework.

Acceptance: hover, focus, pressed, selected and disabled states are distinguishable;
labels fit in both languages; API contracts let the next two tasks run separately.
Validate Godot import and inspect the theme/layout against the reference.

## UI-B-02 — Catalog and placement

Build the left catalog component using the agreed API. Preserve all-game filters,
English/Russian search, unit IDs, quantity 1–100, both teams and placement while
paused. Show the selected unit and real stats. Maintain both click-to-place and
add-to-team-zone actions. Keep translations in the existing catalogs.

Acceptance: all 149 entries remain reachable; filtering never loses the selected
unit state; long names fit; empty search results are readable; typing does not
trigger game hotkeys. Validate component construction and locale key parity.

## UI-B-03 — Toolbar and command HUD

Build top and bottom components against the agreed API. Bind displayed counts,
speed and pause state through refresh methods. Supply command signals, selected
unit information and 12 icon slots using actual atlas regions.

Acceptance: icon click/Shift-click behavior is retained; empty selection is clear;
team colors agree with the battlefield; all existing actions remain accessible.
Validate component construction and signal payloads. Do not edit shared locale
files: use agreed keys and return additional key requests to the coordinator.

## UI-B-04 — Runtime integration

Connect components to existing handlers, place the minimap below the catalog and
replace the previous panel layout. Keep simulation and rendering code independent
of UI styling. Remove obsolete UI construction after the replacement works.

Acceptance: spawn, fight, pause, speed, restore, clear, selection, camera and
minimap navigation work; panels intercept clicks; battlefield coordinates and
drag selection remain correct after resize. Run `python tools/test_demo.py`.
If legacy geometry assertions fail, report them to UI-B-05; do not silently
disable assertions or treat failed checks as a completed task.

## UI-B-05 — Regression checks

Update geometry assertions to the new layout while preserving behavioral checks.
Cover both viewport sizes and languages, catalog scrolling/search focus,
selection beyond 12 units, minimap navigation, placement and command dispatch.
Coordinate any necessary assertion migration with UI-B-04 in the same integration
commit so that the committed tree passes before either task is marked done.

Run `python tools/test_demo.py` and
`python -m unittest discover -s tests -p test_demo_catalogs.py -v` after commits.
Failures requiring runtime fixes return to the owning task with a concrete repro.

## UI-B-06 — Visual acceptance and delivery

Capture the running implementation in English and Russian at 1280×720 and
1440×900, with a populated catalog and selected units. Save screenshots under
`docs/ui-review/` with size/language in filenames. Inspect clipping, contrast,
hover/disabled states and the balance between battlefield and panels. Link the
screenshots from the docs and update control instructions where necessary.

If desktop capture is unavailable, report that blocker and leave visual acceptance
pending; generated concepts and headless tests do not count as visual validation.

## Agent scheduling

Sequence: 01 → (02 and 03 in parallel) → 04 + coordinated 05 → 06.
Use at most two workers with disjoint writable files. Coordinator owns shared
integration, test edits, queue updates and commits. Pass this brief, the selected
PNG and only the relevant API/source locations; do not forward full chat history.
Do not start implementation or push as part of creating this task breakdown.

## Agreed native component contract

Theme: `TacticalTheme.build()` returns the shared Theme; named constants BACKGROUND,
PANEL, TEXT, MUTED, CYAN, AMBER, BLUE, RED, GAP=8, LEFT=300, TOP=56,
BOTTOM=156, RADAR=158. Panels have 8 px padding, 13 px body text, 16 px headings,
32 px minimum controls; 12 selection slots use 6 columns and two 40 px rows.
At both target sizes: top (8,8,w-16,56); catalog (8,72,300,h-246);
radar (8,h-166,300,158); field (316,72,w-324,h-244);
bottom info (316,h-164,w-640,156); commands (w-316,h-164,308,156).
Minimum window 1280×720. Catalog scroll area alone expands; no outer scrolling.

Catalog extends PanelContainer. `configure(catalog: Dictionary, icons: Dictionary,
translate: Callable, search_names: Dictionary)` builds controls. Public members:
team_picker OptionButton, count_picker OptionButton, game_picker OptionButton,
search LineEdit, roster Dictionary, roster_info Label, spawn_action Button.
Signals: kind_chosen(kind), team_chosen(team), quantity_chosen(count),
placement_toggled(), zone_requested(). Methods `refresh_language(translate)`,
`filter_roster()`, `refresh(kind, team, placing, info)` preserve chosen kind while
filtering. Icons are supplied AtlasTextures; search_names maps IDs to both-language
names. Existing quantity choices 1,5,10,25,50,100 are preserved.

HUD extends RefCounted and creates public top, footer, command_panel PanelContainers.
`configure(translate: Callable)` creates controls; coordinator adds panels to tree.
Public members stats, pause_button, speed_picker, language, selected_title,
selected_info, toast, selection_grid, selection_slots. Signals `action_requested(key)`,
`speed_chosen(value)`, `language_chosen(code)`, `slot_chosen(index)`.
`refresh_language(translate)` updates static labels and tooltips.
`refresh(state: Dictionary)` accepts counts text, paused, speed, language,
selected_title, selected_info, toast, slots (array of dictionaries icon, tooltip,
color). Slot signals retain Shift interpretation in coordinator. Actions use existing
locale keys plus `move_order` (Move), `no_results` (catalog empty state). Coordinator
owns shared locale additions after catalog agent finishes. HUD must use compact
labels/tooltip secondary actions so Russian fits 308 px command panel. No component
reads simulation or mutates application state.
