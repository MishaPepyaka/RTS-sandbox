extends RefCounted

const BACKGROUND := Color("111619")
const PANEL := Color("1a2024")
const TEXT := Color("e8eeee")
const MUTED := Color("9aaab0")
const CYAN := Color("36d9df")
const AMBER := Color("f5b83d")
const BLUE := Color("75b9e7")
const RED := Color("ed8973")
const GAP := 8
const LEFT := 300
const TOP := 56
const BOTTOM := 156
const RADAR := 158

static func box(bg: Color, border: Color, padding := 8) -> StyleBoxFlat:
	var result := StyleBoxFlat.new()
	result.bg_color = bg
	result.border_color = border
	result.set_border_width_all(1)
	result.set_corner_radius_all(3)
	result.content_margin_left = padding
	result.content_margin_right = padding
	result.content_margin_top = 5
	result.content_margin_bottom = 5
	return result

static func build() -> Theme:
	var result := Theme.new()
	result.default_font_size = 13
	for type in ["Label", "Button", "OptionButton", "LineEdit", "PopupMenu"]:
		result.set_color("font_color", type, TEXT)
		result.set_color("font_disabled_color", type, MUTED.darkened(0.2))
	for type in ["Button", "OptionButton"]:
		result.set_stylebox("normal", type, box(Color("252d32"), Color("47545b")))
		result.set_stylebox("hover", type, box(Color("33434a"), CYAN))
		result.set_stylebox("pressed", type, box(Color("17474d"), CYAN))
		result.set_stylebox("disabled", type, box(Color("161c20"), Color("2a343a")))
		result.set_stylebox("focus", type, box(Color(0,0,0,0), AMBER))
		result.set_color("font_hover_color", type, Color.WHITE)
		result.set_color("font_pressed_color", type, CYAN)
	result.set_stylebox("panel", "PanelContainer", box(PANEL, Color("354148")))
	result.set_stylebox("panel", "PopupMenu", box(PANEL, Color("47545b")))
	result.set_stylebox("normal", "LineEdit", box(BACKGROUND, Color("47545b")))
	result.set_stylebox("focus", "LineEdit", box(Color(0,0,0,0), CYAN))
	result.set_color("font_placeholder_color", "LineEdit", MUTED)
	result.set_color("caret_color", "LineEdit", CYAN)
	result.set_color("selection_color", "LineEdit", Color("17616a"))
	for type in ["VBoxContainer", "HBoxContainer", "GridContainer"]:
		result.set_constant("separation", type, 6)
	return result
