extends RefCounted
class_name UiTheme


static func make_panel_style(bg: Color = Color(0.05, 0.05, 0.09, 0.93), border: Color = Color(0.76, 0.67, 0.45, 0.85), pad_h: int = 8, pad_v: int = 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(0)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


static func make_bar_bg(border: Color = Color(0.68, 0.72, 0.82, 0.75)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.05, 0.09, 0.92)
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(0)
	return sb


static func make_bar_fill(fill_color: Color, inset: int = 1) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill_color
	sb.set_corner_radius_all(0)
	sb.expand_margin_left = -inset
	sb.expand_margin_right = -inset
	sb.expand_margin_top = -inset
	sb.expand_margin_bottom = -inset
	return sb


static func style_button(btn: Button, accent: Color = Color(0.86, 0.74, 0.42, 1.0)) -> void:
	if btn == null:
		return
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.08, 0.09, 0.14, 0.9)
	normal.border_color = Color(accent.r * 0.65, accent.g * 0.65, accent.b * 0.65, 0.75)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(0)
	normal.content_margin_left = 8
	normal.content_margin_right = 8
	normal.content_margin_top = 3
	normal.content_margin_bottom = 3

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.14, 0.15, 0.23, 0.95)
	hover.border_color = accent

	var focus := hover.duplicate() as StyleBoxFlat
	focus.bg_color = Color(0.16, 0.17, 0.26, 0.98)
	focus.border_color = Color(1.0, 0.92, 0.62, 1.0)
	focus.set_border_width_all(1)

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(accent.r * 0.28, accent.g * 0.28, accent.b * 0.28, 0.95)
	pressed.border_color = Color(1.0, 0.96, 0.78, 1.0)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("focus", focus)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_color_override("font_color", Color(0.95, 0.95, 0.97, 1.0))
	btn.add_theme_color_override("font_focus_color", Color(1.0, 0.95, 0.75, 1.0))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.96, 0.82, 1.0))
