# Tactical Minimal visual review

Status: **blocked — desktop display unavailable**. UI-B-06 remains pending.
No generated concept or headless result is claimed as a runtime visual review.

The desktop launch attempted during implementation reported:

```text
ERROR: X11 Display is not available
ERROR: Can't connect to a Wayland display.
ERROR: Unable to create DisplayServer, all display drivers failed.
```

The implementation passed 300 Godot checks, including both languages and window
sizes, native resizing, panel click interception, actual placement routing, catalog
scrolling, search focus, commands, minimap navigation and selections above 12 units.
Locale parity and component construction checks also passed. These checks cannot
establish rendered clipping, contrast, hover appearance or overall visual balance.

## Capture on an accessible desktop

From the repository root after preparing assets, capture all four combinations:

```sh
for resolution in 1280x720 1440x900; do
  for language in en ru; do
    XDG_DATA_HOME=/tmp/rts-ui-review-data \
    XDG_CONFIG_HOME=/tmp/rts-ui-review-config \
    XDG_CACHE_HOME=/tmp/rts-ui-review-cache \
    godot --path game -- \
      --language "$language" --review-size "$resolution" \
      --screenshot "$PWD/docs/ui-review/${resolution}-${language}.png"
  done
done
```

The capture path waits for example armies to load, selects the controlled army
and refreshes the HUD before saving. Inspect the real PNGs and manually exercise
hover, focused search, disabled empty-selection commands and secondary tooltips.
Check long unit names, both team colors, the last catalog entries, minimap clicks,
paused placement and command destinations. Then link the four screenshots here
and mark UI-B-06 done only after visual acceptance.
