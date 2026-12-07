# UI concepts

Three preview concepts generated with the built-in imagegen tool. These are
design explorations, not implemented interface screenshots.

- A — Classic Console: metal panels, green displays, bottom command console.
- B — Tactical Minimal: slim charcoal panels, cyan accents, more open field.
- C — Battle Workshop: army editor, bottom unit library, setup inspector.

## PNG previews

- [A — Classic Console](ui-concepts/a-classic-console.png)
- [B — Tactical Minimal](ui-concepts/b-tactical-minimal.png)
- [C — Battle Workshop](ui-concepts/c-battle-workshop.png)

## Prompt set

### A

Use case: ui-mockup. Create one polished 16:9 desktop screenshot-style interface concept for a free single-player RTS battle sandbox titled "RTS SANDBOX". This is a design preview, not a poster. No invented lore, storyline, flags, political emblems, hero narrative, or official game logos. Main battlefield occupies at least 65% of screen, showing many small readable pre-rendered isometric sprite soldiers, fantasy melee troops and armored vehicles arranged into blue and red teams on brown rocky terrain. Green selection ellipses and segmented health bars; a few visible projectiles. Functional UI: unit catalog with game filters "All", "Warcraft II", "StarCraft", "Red Alert"; search, unit thumbnails, Team Blue / Team Red, Quantity 25, Spawn, Fight, Pause, speed 1x, minimap, selected-unit panel, Move / Attack / Stop. English labels, legible compact typography, believable interactive controls, clear visual hierarchy. No pricing, monetization, account screens, or decorative character portraits taking battlefield space. Variant A: CLASSIC CONSOLE. Authentic late-1990s RTS feel with chunky dark gunmetal panels, small screws, restrained worn edges and green CRT readouts. Bottom HUD across full width: minimap on left, twelve selected-unit thumbnails in middle, compact 3x3 command grid right. Narrow unit catalog panel on right above the bottom HUD. Thin top status strip. Pixel-crisp sprite rendering, muted warm battlefield and dark industrial UI. Rich crafted interface detail, but enough contrast and whitespace for usability. Place a small "A · CLASSIC CONSOLE" label at top-left.

### B

Use case: ui-mockup. Create one polished 16:9 desktop screenshot-style interface concept for a free single-player RTS battle sandbox titled "RTS SANDBOX". This is a design preview, not a poster. No invented lore, storyline, flags, political emblems, hero narrative, or official game logos. Main battlefield occupies at least 65% of screen, showing many small readable pre-rendered isometric sprite soldiers, fantasy melee troops and armored vehicles arranged into blue and red teams on brown rocky terrain. Green selection ellipses and segmented health bars; a few visible projectiles. Functional UI: unit catalog with game filters "All", "Warcraft II", "StarCraft", "Red Alert"; search, unit thumbnails, Team Blue / Team Red, Quantity 25, Spawn, Fight, Pause, speed 1x, minimap, selected-unit panel, Move / Attack / Stop. English labels, legible compact typography, believable interactive controls, clear visual hierarchy. No pricing, monetization, account screens, or decorative character portraits taking battlefield space. Variant B: TACTICAL MINIMAL. Modern clean tactical UI with slim flat charcoal panels, off-white typography, restrained cyan and amber accents. The battlefield is nearly edge-to-edge. Unit browser is a compact left sidebar; minimap floats bottom-left; slim selected-unit ribbon runs along bottom-center; a small 3x3 command palette bottom-right. Team counts and playback controls are a narrow centered top toolbar. Thin precise outlines, generous hierarchy, crisp icons, minimal ornament, no neon glow or glass blur. Place a small "B · TACTICAL MINIMAL" label at top-left.

### C

Use case: ui-mockup. Create one polished 16:9 desktop screenshot-style interface concept for a free single-player RTS battle sandbox titled "RTS SANDBOX". This is a design preview, not a poster. No invented lore, storyline, flags, political emblems, hero narrative, or official game logos. Main battlefield occupies at least 65% of screen, showing many small readable pre-rendered isometric sprite soldiers, fantasy melee troops and armored vehicles arranged into blue and red teams on brown rocky terrain. Green selection ellipses and segmented health bars; a few visible projectiles. Functional UI: unit catalog with game filters "All", "Warcraft II", "StarCraft", "Red Alert"; search, unit thumbnails, Team Blue / Team Red, Quantity 25, Spawn, Fight, Pause, speed 1x, minimap, selected-unit panel, Move / Attack / Stop. English labels, legible compact typography, believable interactive controls, clear visual hierarchy. No pricing, monetization, account screens, or decorative character portraits taking battlefield space. Variant C: BATTLE WORKSHOP. A polished RTS sandbox editor interface designed for building and replaying huge battles. Dark slate and warm gray modular docked panels with amber highlights; practical industrial game-tool look. Top action bar prominently displays "Setup" / "Battle", "Fight", "Pause", "Reset". A bottom drawer is a horizontal searchable unit library with compact colorful sprite cards and game filter tabs. A compact right inspector has Team Blue / Team Red, Quantity 25, Spawn, selected-unit stats and commands. Minimap at lower-left above the unit drawer. Battlefield remains large and dominant. Clear scene setup controls, strong distinction between spawning and commanding. Place a small "C · BATTLE WORKSHOP" label at top-left.
 

## Implementation status

Variant B is implemented with native Godot controls. The reference remains a
concept, not a runtime screenshot. Catalog rows show actual imported thumbnails
and localized names; existing gameplay actions remain available.

Post-commit headless tests passed for both target sizes and languages. Desktop
screenshots and visual acceptance remain pending; see [UI review](ui-review/README.md).
