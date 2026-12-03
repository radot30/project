class_name UiTheme
extends RefCounted

const COL_BG_DARK := Color("#16231D")
const COL_BG_PANEL := Color("#1F3229")
const COL_BG_CARD := Color("#273F34")
const COL_CREAM := Color("#FFF7E8")
const COL_WARM_SUB := Color("#D8CBB3")
const COL_ACCENT_ORANGE := Color("#F57C00")
const COL_ACCENT_GREEN := Color("#2E9E5B")
const COL_ACCENT_GOLD := Color("#FBC02D")
const COL_ACCENT_RED := Color("#E53935")
const COL_ACCENT_BLUE := Color("#29B6F6")
const COL_BORDER := Color("#3B5C4C")

static func format_rp(amount: int) -> String:
	var negative := amount < 0
	var s := str(absi(amount))
	var out := ""
	var count := 0
	for i in range(s.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = "." + out
		out = s[i] + out
		count += 1
	return ("-Rp " if negative else "Rp ") + out

static func make_panel(bg: Color, radius: int = 14, border_col: Color = Color(0, 0, 0, 0), border_w: int = 0, pad_x: int = 14, pad_y: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	if border_w > 0:
		sb.border_color = border_col
		sb.set_border_width_all(border_w)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb

static func style_button(btn: Button, bg: Color, text_col: Color = Color.WHITE, radius: int = 12, font_size: int = 18) -> void:
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_disabled_color", Color(0.75, 0.75, 0.75, 0.65))
	btn.add_theme_stylebox_override("normal", make_panel(bg, radius, bg.lightened(0.15), 1, 14, 10))
	btn.add_theme_stylebox_override("hover", make_panel(bg.lightened(0.08), radius, bg.lightened(0.25), 1, 14, 10))
	btn.add_theme_stylebox_override("pressed", make_panel(bg.darkened(0.12), radius, bg, 1, 14, 10))
	btn.add_theme_stylebox_override("disabled", make_panel(Color("#394640"), radius, Color("#4D5E56"), 1, 14, 10))
	btn.focus_mode = Control.FOCUS_NONE

static func make_label(text: String, size: int = 18, col: Color = COL_CREAM, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", col)
	lbl.horizontal_alignment = align
	return lbl
