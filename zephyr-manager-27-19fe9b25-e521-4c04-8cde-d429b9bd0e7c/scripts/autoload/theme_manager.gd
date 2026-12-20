extends Node

## ZEPHYR MANAGER 27 — Native C++ / AAA Sports Engine UI Theme System
## Precision-engineered dark slate/petrol surfaces (#060d15, #0a1522, #0f1f30),
## 45-degree chamfered corners, 1px metallic/cyan hairlines, specular top edges & tabular mono telemetry.

const COL_BG_DEEP := Color("#060d15")
const COL_BG_SURFACE := Color("#0a1522")
const COL_BG_CARD := Color("#0f1f30")
const COL_BG_CARD_ALPHA := Color(0.039, 0.082, 0.133, 0.94)
const COL_SURFACE_DEEP := Color(0.024, 0.051, 0.082, 0.95)
const COL_SURFACE_ELEVATED := Color(0.059, 0.122, 0.188, 0.96)
const COL_SURFACE_HERO := Color(0.043, 0.098, 0.157, 0.97)
const COL_ROW_EVEN := Color(0.028, 0.059, 0.094, 0.92)
const COL_ROW_ODD := Color(0.043, 0.088, 0.140, 0.92)

const COL_BORDER := Color(0.133, 0.827, 0.933, 0.25)
const COL_BORDER_SUBTLE := Color(0.45, 0.72, 0.88, 0.14)
const COL_BORDER_METALLIC := Color(0.56, 0.74, 0.88, 0.24)
const COL_BORDER_BRIGHT := Color("#22d3ee")
const COL_SPECULAR_TOP := Color(0.45, 0.90, 1.0, 0.36)

const COL_CYAN := Color("#22d3ee")
const COL_CYAN_BRIGHT := Color("#38e8ff")
const COL_CYAN_DIM := Color(0.133, 0.827, 0.933, 0.12)
const COL_GREEN := Color("#10b981")
const COL_GREEN_BRIGHT := Color("#34d399")
const COL_AMBER := Color("#f59e0b")
const COL_GOLD := Color("#fbbf24")
const COL_RED := Color("#ef4444")
const COL_TEXT := Color("#eef4f8")
const COL_TEXT_MUTED := Color("#8ea4ba")
const COL_TEXT_DIM := Color("#5c738a")

var app_theme: Theme
var font_bold: FontVariation
var font_regular: FontVariation
var font_mono: FontVariation
var _logo_shader: Shader

var _toast_layer: CanvasLayer
var _toast_vbox: VBoxContainer


func _ready() -> void:
	if ResourceLoader.exists("res://assets/shaders/logo_blend.gdshader"):
		_logo_shader = load("res://assets/shaders/logo_blend.gdshader")
	_build_fonts()
	_build_theme()
	_setup_toast_layer()


func is_touch() -> bool:
	return DisplayServer.is_touchscreen_available() or OS.has_feature("web_android") or OS.has_feature("web_ios")


func min_btn_h() -> int:
	return 52 if is_touch() else 40


func _build_fonts() -> void:
	var fallbacks: Array[Font] = []
	if ResourceLoader.exists("res://assets/fonts/NotoSans-Bold.ttf"):
		fallbacks.append(load("res://assets/fonts/NotoSans-Bold.ttf"))
	if ResourceLoader.exists("res://assets/fonts/NotoSansSymbols2-Regular.ttf"):
		fallbacks.append(load("res://assets/fonts/NotoSansSymbols2-Regular.ttf"))
	if ResourceLoader.exists("res://assets/fonts/NotoEmoji-Regular.ttf"):
		fallbacks.append(load("res://assets/fonts/NotoEmoji-Regular.ttf"))

	font_bold = FontVariation.new()
	if ResourceLoader.exists("res://assets/fonts/ChakraPetch-Bold.ttf"):
		font_bold.base_font = load("res://assets/fonts/ChakraPetch-Bold.ttf")
	elif fallbacks.size() > 0:
		font_bold.base_font = fallbacks[0]
	font_bold.fallbacks = fallbacks

	font_regular = FontVariation.new()
	if ResourceLoader.exists("res://assets/fonts/ChakraPetch-Regular.ttf"):
		font_regular.base_font = load("res://assets/fonts/ChakraPetch-Regular.ttf")
	elif fallbacks.size() > 0:
		font_regular.base_font = fallbacks[0]
	font_regular.fallbacks = fallbacks

	font_mono = FontVariation.new()
	if ResourceLoader.exists("res://assets/fonts/SpaceMono-Bold.ttf"):
		font_mono.base_font = load("res://assets/fonts/SpaceMono-Bold.ttf")
	else:
		font_mono.base_font = font_bold.base_font
	font_mono.fallbacks = fallbacks


func _apply_chamfer(sb: StyleBoxFlat, radius: int) -> void:
	# corner_detail = 1 produces crisp 45-degree architectural chamfered corners (native C++ engine look)
	var r := mini(radius, 6)
	sb.set_corner_radius_all(r)
	sb.corner_detail = 1
	sb.anti_aliasing = true
	sb.border_blend = false


func _build_theme() -> void:
	app_theme = Theme.new()
	app_theme.default_font = font_regular
	app_theme.default_font_size = 15 if not is_touch() else 18

	# PanelContainer — precision-engineered dark slate with 1px hairline
	var panel_sb := make_panel_style(COL_BG_CARD_ALPHA, COL_BORDER, 4, 1)
	app_theme.set_stylebox("panel", "PanelContainer", panel_sb)

	# Default Button — razor-sharp tactile dark slate console button
	var btn_norm := make_panel_style(Color(0.043, 0.090, 0.145, 0.94), Color(0.133, 0.827, 0.933, 0.22), 3, 1)
	btn_norm.border_width_top = 1
	btn_norm.content_margin_left = 13
	btn_norm.content_margin_right = 13
	btn_norm.content_margin_top = 7
	btn_norm.content_margin_bottom = 7
	btn_norm.shadow_color = Color(0.0, 0.015, 0.035, 0.35)
	btn_norm.shadow_size = 3
	btn_norm.shadow_offset = Vector2(0, 2)

	var btn_hover := make_panel_style(Color(0.075, 0.155, 0.235, 0.98), Color(0.133, 0.827, 0.933, 0.72), 3, 1)
	btn_hover.border_width_top = 2
	btn_hover.content_margin_left = 13
	btn_hover.content_margin_right = 13
	btn_hover.content_margin_top = 6
	btn_hover.content_margin_bottom = 7
	btn_hover.shadow_color = Color(0.0, 0.68, 0.85, 0.16)
	btn_hover.shadow_size = 6
	btn_hover.shadow_offset = Vector2(0, 2)

	var btn_press := make_panel_style(Color(0.032, 0.195, 0.285, 1.0), COL_CYAN_BRIGHT, 3, 1)
	btn_press.content_margin_left = 13
	btn_press.content_margin_right = 13
	btn_press.content_margin_top = 8
	btn_press.content_margin_bottom = 6
	btn_press.shadow_size = 0

	var btn_dis := make_panel_style(Color(0.028, 0.055, 0.090, 0.60), Color(0.22, 0.32, 0.42, 0.16), 3, 1)
	btn_dis.content_margin_left = 13
	btn_dis.content_margin_right = 13
	btn_dis.content_margin_top = 7
	btn_dis.content_margin_bottom = 7
	btn_dis.shadow_size = 0

	app_theme.set_stylebox("normal", "Button", btn_norm)
	app_theme.set_stylebox("hover", "Button", btn_hover)
	app_theme.set_stylebox("pressed", "Button", btn_press)
	app_theme.set_stylebox("focus", "Button", btn_hover)
	app_theme.set_stylebox("disabled", "Button", btn_dis)
	app_theme.set_font("font", "Button", font_bold)
	app_theme.set_color("font_color", "Button", COL_TEXT)
	app_theme.set_color("font_hover_color", "Button", Color.WHITE)
	app_theme.set_color("font_pressed_color", "Button", COL_CYAN_BRIGHT)
	app_theme.set_color("font_disabled_color", "Button", COL_TEXT_DIM)

	# OptionButton
	app_theme.set_stylebox("normal", "OptionButton", btn_norm)
	app_theme.set_stylebox("hover", "OptionButton", btn_hover)
	app_theme.set_stylebox("pressed", "OptionButton", btn_press)
	app_theme.set_font("font", "OptionButton", font_bold)
	app_theme.set_color("font_color", "OptionButton", COL_TEXT)
	app_theme.set_color("font_hover_color", "OptionButton", Color.WHITE)

	# LineEdit & TextEdit — crisp dark recessed console input
	var input_sb := make_panel_style(Color(0.018, 0.042, 0.072, 0.99), Color(0.133, 0.827, 0.933, 0.28), 3, 1)
	input_sb.content_margin_left = 12
	input_sb.content_margin_right = 12
	input_sb.content_margin_top = 7
	input_sb.content_margin_bottom = 7
	input_sb.shadow_size = 0
	var input_foc := make_panel_style(Color(0.028, 0.068, 0.115, 1.0), COL_CYAN, 3, 1)
	input_foc.border_width_bottom = 2
	input_foc.content_margin_left = 12
	input_foc.content_margin_right = 12
	input_foc.content_margin_top = 7
	input_foc.content_margin_bottom = 6
	input_foc.shadow_color = Color(0.133, 0.827, 0.933, 0.18)
	input_foc.shadow_size = 6
	app_theme.set_stylebox("normal", "LineEdit", input_sb)
	app_theme.set_stylebox("focus", "LineEdit", input_foc)
	app_theme.set_stylebox("read_only", "LineEdit", btn_dis)
	app_theme.set_color("font_color", "LineEdit", Color.WHITE)
	app_theme.set_color("font_placeholder_color", "LineEdit", COL_TEXT_DIM)
	app_theme.set_color("caret_color", "LineEdit", COL_CYAN_BRIGHT)
	app_theme.set_color("selection_color", "LineEdit", Color(0.133, 0.827, 0.933, 0.35))
	app_theme.set_stylebox("normal", "TextEdit", input_sb)
	app_theme.set_stylebox("focus", "TextEdit", input_foc)
	app_theme.set_color("font_color", "TextEdit", Color.WHITE)
	app_theme.set_color("font_placeholder_color", "TextEdit", COL_TEXT_DIM)
	app_theme.set_color("caret_color", "TextEdit", COL_CYAN_BRIGHT)
	app_theme.set_color("selection_color", "TextEdit", Color(0.133, 0.827, 0.933, 0.35))

	# ProgressBar — razor-sharp telemetry gauge
	var pb_bg := StyleBoxFlat.new()
	pb_bg.bg_color = Color(0.016, 0.038, 0.068, 0.96)
	pb_bg.border_color = Color(0.24, 0.44, 0.58, 0.25)
	pb_bg.set_border_width_all(1)
	_apply_chamfer(pb_bg, 2)
	var pb_fill := StyleBoxFlat.new()
	pb_fill.bg_color = COL_CYAN
	_apply_chamfer(pb_fill, 2)
	app_theme.set_stylebox("background", "ProgressBar", pb_bg)
	app_theme.set_stylebox("fill", "ProgressBar", pb_fill)

	# Sleek razor-thin ScrollBars
	var sb_track := StyleBoxFlat.new()
	sb_track.bg_color = Color(0.016, 0.038, 0.066, 0.55)
	sb_track.set_corner_radius_all(1)
	sb_track.content_margin_left = 3
	sb_track.content_margin_right = 3
	sb_track.content_margin_top = 3
	sb_track.content_margin_bottom = 3
	var sb_grab := StyleBoxFlat.new()
	sb_grab.bg_color = Color(0.133, 0.827, 0.933, 0.30)
	sb_grab.set_corner_radius_all(1)
	var sb_grab_hov := StyleBoxFlat.new()
	sb_grab_hov.bg_color = Color(0.133, 0.827, 0.933, 0.65)
	sb_grab_hov.set_corner_radius_all(1)
	var sb_grab_prs := StyleBoxFlat.new()
	sb_grab_prs.bg_color = COL_CYAN_BRIGHT
	sb_grab_prs.set_corner_radius_all(1)

	for sbar in ["VScrollBar", "HScrollBar"]:
		app_theme.set_stylebox("scroll", sbar, sb_track)
		app_theme.set_stylebox("grabber", sbar, sb_grab)
		app_theme.set_stylebox("grabber_highlight", sbar, sb_grab_hov)
		app_theme.set_stylebox("grabber_pressed", sbar, sb_grab_prs)

	# Label colors
	app_theme.set_color("font_color", "Label", COL_TEXT)

	# CheckButton
	app_theme.set_font("font", "CheckButton", font_bold)
	app_theme.set_color("font_color", "CheckButton", COL_TEXT)
	app_theme.set_color("font_hover_color", "CheckButton", Color.WHITE)
	app_theme.set_color("font_pressed_color", "CheckButton", COL_CYAN_BRIGHT)

	# PopupMenu
	var pop_sb := make_panel_style(Color(0.024, 0.058, 0.098, 0.99), Color(0.133, 0.827, 0.933, 0.42), 3, 1)
	pop_sb.border_width_top = 2
	pop_sb.shadow_color = Color(0.0, 0.02, 0.05, 0.72)
	pop_sb.shadow_size = 14
	app_theme.set_stylebox("panel", "PopupMenu", pop_sb)
	app_theme.set_color("font_color", "PopupMenu", COL_TEXT)
	app_theme.set_color("font_hover_color", "PopupMenu", COL_CYAN_BRIGHT)

	# RichTextLabel
	app_theme.set_font("normal_font", "RichTextLabel", font_regular)
	app_theme.set_font("bold_font", "RichTextLabel", font_bold)
	app_theme.set_font("mono_font", "RichTextLabel", font_mono)
	app_theme.set_color("default_color", "RichTextLabel", COL_TEXT)


## Creates a seamlessly integrated logo TextureRect that keys out solid dark backdrops
## and adds a soft radial edge feather + optional animated metallic sheen.
func make_blended_logo(tex_path: String, size_px: Vector2, shield_only: bool = false, sheen: float = 0.20) -> TextureRect:
	var tr := TextureRect.new()
	tr.custom_minimum_size = size_px
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(tex_path):
		tr.texture = load(tex_path)
	if _logo_shader != null:
		var mat := ShaderMaterial.new()
		mat.shader = _logo_shader
		if shield_only:
			mat.set_shader_parameter("uv_min", Vector2(0.415, 0.225))
			mat.set_shader_parameter("uv_max", Vector2(0.585, 0.395))
			mat.set_shader_parameter("key_low", 0.05)
			mat.set_shader_parameter("key_high", 0.15)
			mat.set_shader_parameter("edge_fade_start", 0.48)
			mat.set_shader_parameter("edge_fade_end", 0.56)
		else:
			mat.set_shader_parameter("uv_min", Vector2(0.0, 0.0))
			mat.set_shader_parameter("uv_max", Vector2(1.0, 1.0))
			mat.set_shader_parameter("key_low", 0.05)
			mat.set_shader_parameter("key_high", 0.17)
			mat.set_shader_parameter("edge_fade_start", 0.42)
			mat.set_shader_parameter("edge_fade_end", 0.54)
		mat.set_shader_parameter("sheen_strength", sheen)
		mat.set_shader_parameter("sheen_speed", 0.28)
		tr.material = mat
	return tr


## Ensures any LineEdit is cleanly focusable, editable, and uses Godot's native keyboard & IME input.
func configure_text_input(ed: LineEdit) -> void:
	if ed == null:
		return
	ed.editable = true
	ed.focus_mode = Control.FOCUS_ALL
	ed.selecting_enabled = true
	ed.context_menu_enabled = true
	ed.caret_blink = true
	ed.virtual_keyboard_enabled = true
	ed.virtual_keyboard_show_on_focus = true
	ed.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
	ed.keep_editing_on_text_submit = false
	ed.mouse_filter = Control.MOUSE_FILTER_STOP
	if not ed.has_meta("_input_configured"):
		ed.set_meta("_input_configured", true)
		ed.gui_input.connect(func(ev: InputEvent) -> void:
			if not is_instance_valid(ed) or not ed.is_inside_tree():
				return
			if ev is InputEventScreenTouch and ev.pressed:
				if not ed.has_focus():
					ed.grab_focus()
				if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
					DisplayServer.virtual_keyboard_show(ed.text, Rect2(), DisplayServer.KEYBOARD_TYPE_DEFAULT)
			elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				if not ed.has_focus():
					ed.grab_focus()
				if is_touch() and DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
					DisplayServer.virtual_keyboard_show(ed.text, Rect2(), DisplayServer.KEYBOARD_TYPE_DEFAULT)
		)


func make_panel_style(bg: Color, border: Color, radius: int = 4, border_w: int = 1) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	_apply_chamfer(sb, radius)
	sb.shadow_color = Color(0.0, 0.015, 0.035, 0.42)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb


func make_glass_card(accent: Color = COL_BORDER, top_accent: bool = false, left_accent: bool = false, radius: int = 4, bg: Color = COL_SURFACE_DEEP) -> StyleBoxFlat:
	var subtle_bdr := Color(accent.r, accent.g, accent.b, minf(accent.a, 0.26))
	var sb := make_panel_style(bg, subtle_bdr, mini(radius, 5), 1)
	if top_accent:
		sb.border_width_top = 2
		sb.border_color = Color(accent.r, accent.g, accent.b, clampf(accent.a, 0.40, 0.68))
	if left_accent:
		sb.border_width_left = 3
		sb.border_color = Color(accent.r, accent.g, accent.b, clampf(accent.a, 0.45, 0.78))
	sb.shadow_color = Color(0.0, 0.015, 0.04, 0.44)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 3)
	return sb


func make_hero_card(accent: Color = COL_CYAN, radius: int = 5) -> StyleBoxFlat:
	var sb := make_panel_style(COL_SURFACE_HERO, Color(accent.r, accent.g, accent.b, 0.42), mini(radius, 6), 1)
	sb.border_width_top = 2
	sb.border_width_left = 3
	sb.shadow_color = Color(0.0, 0.02, 0.055, 0.54)
	sb.shadow_size = 12
	sb.shadow_offset = Vector2(0, 4)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 13
	sb.content_margin_bottom = 13
	return sb


func make_pill_style(bg: Color, border: Color, radius: int = 3) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = Color(border.r, border.g, border.b, clampf(border.a, 0.32, 0.65))
	sb.set_border_width_all(1)
	_apply_chamfer(sb, mini(radius, 4))
	sb.content_margin_left = 9
	sb.content_margin_right = 9
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	return sb


func make_pill_badge(text: String, accent: Color, bg_alpha: float = 0.14, font_size: int = 11, use_mono: bool = false) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := Color(accent.r * 0.65, accent.g * 0.65, accent.b * 0.65, minf(bg_alpha, 0.20))
	var bdr := Color(accent.r, accent.g, accent.b, 0.44)
	var sb := make_pill_style(bg, bdr, 2)
	sb.border_width_left = 2
	p.add_theme_stylebox_override("panel", sb)
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_override("font", font_mono if use_mono else font_bold)
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", accent.lightened(0.28))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(lbl)
	return p


func make_mono_label(text: String, size_px: int = 13, col: Color = COL_TEXT, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = align
	lbl.add_theme_font_override("font", font_mono)
	lbl.add_theme_font_size_override("font_size", size_px)
	lbl.add_theme_color_override("font_color", col)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return lbl


## Precision section header with uppercase title, optional right mono tag, and sharp dual-tone hairline
func make_section_header(title: String, tag_text: String = "", accent: Color = COL_CYAN) -> VBoxContainer:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(hb)

	var bar := ColorRect.new()
	bar.custom_minimum_size = Vector2(3, 15)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.color = accent
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(bar)

	var lbl := Label.new()
	lbl.text = title
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_override("font", font_bold)
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(lbl)

	if not tag_text.is_empty():
		var tag := make_mono_label(tag_text, 11, accent.lightened(0.18), HORIZONTAL_ALIGNMENT_RIGHT)
		hb.add_child(tag)

	var line_hb := HBoxContainer.new()
	line_hb.add_theme_constant_override("separation", 0)
	line_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(line_hb)

	var lead := ColorRect.new()
	lead.custom_minimum_size = Vector2(44, 1)
	lead.color = Color(accent.r, accent.g, accent.b, 0.80)
	lead.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line_hb.add_child(lead)

	var rest := ColorRect.new()
	rest.custom_minimum_size.y = 1
	rest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rest.color = Color(accent.r, accent.g, accent.b, 0.16)
	rest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line_hb.add_child(rest)

	return vb


## Compact telemetry KPI tile (e.g. "18" / "OYNANABİLİR LİG")
func make_kpi_tile(value_txt: String, caption_txt: String, accent: Color = COL_CYAN) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := make_glass_card(accent, true, false, 3, Color(0.026, 0.059, 0.098, 0.94))
	sb.shadow_size = 0
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 7
	sb.content_margin_bottom = 7
	card.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 1)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(vb)

	var val := make_mono_label(value_txt, 17, accent.lightened(0.22))
	vb.add_child(val)
	var cap := Label.new()
	cap.text = caption_txt
	cap.add_theme_font_override("font", font_bold)
	cap.add_theme_font_size_override("font_size", 10)
	cap.add_theme_color_override("font_color", COL_TEXT_MUTED)
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(cap)
	return card


func make_stat_bar(value_pct: float, fill_col: Color, height: int = 6) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.min_value = 0.0
	pb.max_value = 100.0
	pb.value = clampf(value_pct, 0.0, 100.0)
	pb.show_percentage = false
	pb.custom_minimum_size.y = height
	pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.015, 0.036, 0.064, 0.98)
	bg.border_color = Color(0.24, 0.42, 0.56, 0.24)
	bg.set_border_width_all(1)
	_apply_chamfer(bg, 1)
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_col
	_apply_chamfer(fill, 1)
	pb.add_theme_stylebox_override("background", bg)
	pb.add_theme_stylebox_override("fill", fill)
	return pb


func make_accent_divider(col: Color = COL_BORDER) -> ColorRect:
	var d := ColorRect.new()
	d.custom_minimum_size.y = 1
	d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d.color = col
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return d


func style_primary_button(btn: Button) -> void:
	var norm := make_panel_style(Color(0.047, 0.34, 0.46, 0.96), Color(0.22, 0.88, 0.98, 0.72), 3, 1)
	norm.border_width_top = 2
	norm.border_width_left = 3
	norm.content_margin_left = 15
	norm.content_margin_right = 15
	norm.content_margin_top = 8
	norm.content_margin_bottom = 8
	norm.shadow_color = Color(0.0, 0.72, 0.88, 0.20)
	norm.shadow_size = 8
	norm.shadow_offset = Vector2(0, 2)

	var hov := make_panel_style(Color(0.068, 0.45, 0.59, 1.0), COL_CYAN_BRIGHT, 3, 1)
	hov.border_width_top = 2
	hov.border_width_left = 3
	hov.content_margin_left = 15
	hov.content_margin_right = 15
	hov.content_margin_top = 8
	hov.content_margin_bottom = 8
	hov.shadow_color = Color(0.0, 0.85, 1.0, 0.32)
	hov.shadow_size = 12
	hov.shadow_offset = Vector2(0, 2)

	var prs := make_panel_style(Color(0.030, 0.26, 0.37, 1.0), COL_CYAN, 3, 1)
	prs.border_width_left = 3
	prs.content_margin_left = 15
	prs.content_margin_right = 15
	prs.content_margin_top = 9
	prs.content_margin_bottom = 7
	prs.shadow_size = 0

	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", prs)
	btn.add_theme_font_override("font", font_bold)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.custom_minimum_size.y = maxf(btn.custom_minimum_size.y, float(min_btn_h()))
	btn.focus_mode = Control.FOCUS_NONE
	attach_button_fx(btn)


func style_nav_active(btn: Button) -> void:
	var norm := make_panel_style(Color(0.055, 0.165, 0.250, 0.98), Color(0.133, 0.827, 0.933, 0.45), 3, 1)
	norm.border_width_left = 3
	norm.border_color = COL_CYAN_BRIGHT
	norm.content_margin_left = 13
	norm.content_margin_right = 13
	norm.content_margin_top = 8
	norm.content_margin_bottom = 8
	norm.shadow_color = Color(0.0, 0.55, 0.72, 0.14)
	norm.shadow_size = 6
	norm.shadow_offset = Vector2(0, 2)

	var hov := make_panel_style(Color(0.072, 0.210, 0.310, 1.0), COL_CYAN_BRIGHT, 3, 1)
	hov.border_width_left = 3
	hov.content_margin_left = 13
	hov.content_margin_right = 13
	hov.content_margin_top = 8
	hov.content_margin_bottom = 8

	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", hov)
	btn.add_theme_font_override("font", font_bold)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_hover_color", COL_CYAN_BRIGHT)
	btn.focus_mode = Control.FOCUS_NONE


func style_pill_button(btn: Button, active: bool, accent: Color = COL_CYAN) -> void:
	if active:
		var norm := make_panel_style(Color(accent.r * 0.24, accent.g * 0.36, accent.b * 0.44, 0.98), Color(accent.r, accent.g, accent.b, 0.82), 3, 1)
		norm.border_width_bottom = 2
		norm.content_margin_left = 11
		norm.content_margin_right = 11
		norm.content_margin_top = 5
		norm.content_margin_bottom = 5
		norm.shadow_size = 4
		btn.add_theme_stylebox_override("normal", norm)
		btn.add_theme_stylebox_override("hover", norm)
		btn.add_theme_stylebox_override("pressed", norm)
		btn.add_theme_color_override("font_color", Color.WHITE)
	else:
		var norm := make_panel_style(Color(0.032, 0.072, 0.118, 0.92), Color(0.133, 0.827, 0.933, 0.20), 3, 1)
		norm.content_margin_left = 11
		norm.content_margin_right = 11
		norm.content_margin_top = 5
		norm.content_margin_bottom = 5
		norm.shadow_size = 0
		var hov := make_panel_style(Color(0.058, 0.135, 0.215, 0.98), Color(0.133, 0.827, 0.933, 0.55), 3, 1)
		hov.content_margin_left = 11
		hov.content_margin_right = 11
		hov.content_margin_top = 5
		hov.content_margin_bottom = 5
		btn.add_theme_stylebox_override("normal", norm)
		btn.add_theme_stylebox_override("hover", hov)
		btn.add_theme_stylebox_override("pressed", hov)
		btn.add_theme_color_override("font_color", COL_TEXT_MUTED)
	btn.focus_mode = Control.FOCUS_NONE


func style_danger_button(btn: Button) -> void:
	var norm := make_panel_style(Color(0.34, 0.075, 0.105, 0.96), Color(0.94, 0.27, 0.27, 0.65), 3, 1)
	norm.border_width_left = 3
	norm.shadow_color = Color(0.0, 0.015, 0.035, 0.35)
	norm.shadow_size = 5
	var hov := make_panel_style(Color(0.48, 0.105, 0.145, 1.0), Color("#fca5a5"), 3, 1)
	hov.border_width_left = 3
	hov.shadow_size = 8
	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", norm)
	btn.add_theme_font_override("font", font_bold)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.custom_minimum_size.y = maxf(btn.custom_minimum_size.y, float(min_btn_h()))
	btn.focus_mode = Control.FOCUS_NONE
	attach_button_fx(btn)


func style_success_button(btn: Button) -> void:
	var norm := make_panel_style(Color(0.042, 0.30, 0.21, 0.96), Color(0.06, 0.72, 0.50, 0.70), 3, 1)
	norm.border_width_left = 3
	norm.shadow_color = Color(0.0, 0.02, 0.04, 0.35)
	norm.shadow_size = 5
	var hov := make_panel_style(Color(0.062, 0.40, 0.29, 1.0), COL_GREEN_BRIGHT, 3, 1)
	hov.border_width_left = 3
	hov.shadow_size = 9
	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", norm)
	btn.add_theme_font_override("font", font_bold)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.custom_minimum_size.y = maxf(btn.custom_minimum_size.y, float(min_btn_h()))
	btn.focus_mode = Control.FOCUS_NONE
	attach_button_fx(btn)


func style_amber_button(btn: Button) -> void:
	var norm := make_panel_style(Color(0.34, 0.21, 0.042, 0.96), Color(0.96, 0.62, 0.04, 0.65), 3, 1)
	norm.border_width_left = 3
	norm.shadow_color = Color(0.0, 0.015, 0.035, 0.35)
	norm.shadow_size = 5
	var hov := make_panel_style(Color(0.46, 0.29, 0.065, 1.0), COL_GOLD, 3, 1)
	hov.border_width_left = 3
	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", norm)
	btn.add_theme_font_override("font", font_bold)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.custom_minimum_size.y = maxf(btn.custom_minimum_size.y, float(min_btn_h()))
	btn.focus_mode = Control.FOCUS_NONE
	attach_button_fx(btn)


## High-contrast tactile CTA button tinted with a specific accent color (club color or module color).
func style_accent_button(btn: Button, accent: Color, compact_h: int = 34) -> void:
	var bg_norm := Color(
		lerpf(0.055, accent.r * 0.36, 0.52),
		lerpf(0.110, accent.g * 0.36, 0.52),
		lerpf(0.175, accent.b * 0.36, 0.52),
		0.96
	)
	var bdr_norm := Color(accent.r, accent.g, accent.b, 0.72)
	var norm := make_panel_style(bg_norm, bdr_norm, 3, 1)
	norm.border_width_left = 3
	norm.content_margin_left = 12
	norm.content_margin_right = 12
	norm.content_margin_top = 5
	norm.content_margin_bottom = 5
	norm.shadow_color = Color(accent.r * 0.4, accent.g * 0.4, accent.b * 0.4, 0.22)
	norm.shadow_size = 5
	norm.shadow_offset = Vector2(0, 2)

	var bg_hov := Color(
		lerpf(0.085, accent.r * 0.52, 0.60),
		lerpf(0.165, accent.g * 0.52, 0.60),
		lerpf(0.245, accent.b * 0.52, 0.60),
		1.0
	)
	var bdr_hov := accent.lightened(0.28)
	var hov := make_panel_style(bg_hov, bdr_hov, 3, 1)
	hov.border_width_left = 3
	hov.border_width_top = 2
	hov.content_margin_left = 12
	hov.content_margin_right = 12
	hov.content_margin_top = 4
	hov.content_margin_bottom = 5
	hov.shadow_color = Color(accent.r, accent.g, accent.b, 0.34)
	hov.shadow_size = 9
	hov.shadow_offset = Vector2(0, 2)

	var prs := make_panel_style(bg_norm.darkened(0.22), accent.lightened(0.15), 3, 1)
	prs.border_width_left = 3
	prs.content_margin_left = 12
	prs.content_margin_right = 12
	prs.content_margin_top = 6
	prs.content_margin_bottom = 4
	prs.shadow_size = 0

	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", prs)
	btn.add_theme_stylebox_override("focus", hov)
	btn.add_theme_font_override("font", font_bold)
	btn.add_theme_font_size_override("font_size", 12)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", accent.lightened(0.35))
	btn.custom_minimum_size.y = float(maxi(compact_h, 44 if is_touch() else compact_h))
	btn.focus_mode = Control.FOCUS_NONE
	attach_button_fx(btn)


## Telemetry KPI tile with tabular mono numeral, high-contrast label, and subtle status progress bar.
func make_kpi_tile_pro(value_txt: String, caption_txt: String, accent: Color, fill_pct: float = 85.0, sub_tag: String = "") -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := make_glass_card(accent, true, false, 3, Color(0.032, 0.072, 0.118, 0.94))
	sb.border_width_top = 2
	sb.shadow_size = 0
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	card.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(vb)

	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 4)
	top_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(top_hb)

	var val := make_mono_label(value_txt, 17, accent.lightened(0.28))
	val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(val)
	if not sub_tag.is_empty():
		top_hb.add_child(make_mono_label(sub_tag, 9, Color(accent.r, accent.g, accent.b, 0.85), HORIZONTAL_ALIGNMENT_RIGHT))

	var cap := Label.new()
	cap.text = caption_txt
	cap.add_theme_font_override("font", font_bold)
	cap.add_theme_font_size_override("font_size", 10)
	cap.add_theme_color_override("font_color", Color("#c8dae8"))
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(cap)

	var bar := make_stat_bar(fill_pct, accent, 3)
	vb.add_child(bar)
	return card


func attach_corner_brackets(target: Control, accent: Color = Color(0.133, 0.827, 0.933, 0.65), arm: float = 10.0, top_spec: bool = true) -> void:
	if target == null:
		return
	var br_script: GDScript = preload("res://scripts/ui/tactical_brackets.gd")
	var br: Control = br_script.new()
	br.set("accent_color", accent)
	br.set("arm_length", arm)
	br.set("draw_top_specular", top_spec)
	if target is PanelContainer:
		var sb: StyleBox = target.get_theme_stylebox("panel")
		if sb != null:
			br.set("expand_x", maxf(0.0, sb.content_margin_left - 1.0))
			br.set("expand_y", maxf(0.0, sb.content_margin_top - 1.0))
	target.add_child(br)


func attach_button_fx(btn: Button) -> void:
	if btn == null or btn.has_meta("_fx_bound"):
		return
	btn.set_meta("_fx_bound", true)
	btn.mouse_entered.connect(func() -> void:
		if not is_instance_valid(btn) or not btn.is_inside_tree() or btn.disabled:
			return
		var tw := btn.create_tween()
		tw.tween_property(btn, "modulate", Color(1.08, 1.10, 1.12, 1.0), 0.07)
	)
	btn.mouse_exited.connect(func() -> void:
		if not is_instance_valid(btn) or not btn.is_inside_tree():
			return
		var tw := btn.create_tween()
		tw.tween_property(btn, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.10)
	)
	btn.button_down.connect(func() -> void:
		if not is_instance_valid(btn) or not btn.is_inside_tree() or btn.disabled:
			return
		btn.modulate = Color(0.88, 0.95, 1.0, 1.0)
	)
	btn.button_up.connect(func() -> void:
		if not is_instance_valid(btn) or not btn.is_inside_tree():
			return
		btn.modulate = Color(1.0, 1.0, 1.0, 1.0)
	)


func animate_entrance(node: Control, delay: float = 0.0) -> void:
	if node == null or not is_instance_valid(node) or not node.is_inside_tree():
		return
	node.modulate.a = 0.0
	var tw := node.create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.tween_property(node, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func make_header_label(text: String, size_px: int = 20, col: Color = COL_TEXT) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_override("font", font_bold)
	lbl.add_theme_font_size_override("font_size", size_px)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.03, 0.07, 0.65))
	lbl.add_theme_constant_override("shadow_offset_x", 0)
	lbl.add_theme_constant_override("shadow_offset_y", 2)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return lbl


func make_crest(primary: Color, secondary: Color, short_code: String, sz: int = 36) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(sz, sz)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = primary
	sb.border_color = secondary
	sb.set_border_width_all(maxi(2, sz / 14))
	sb.corner_radius_top_left = sz / 7
	sb.corner_radius_top_right = sz / 7
	sb.corner_radius_bottom_left = sz / 2
	sb.corner_radius_bottom_right = sz / 2
	sb.corner_detail = 2
	sb.anti_aliasing = true
	sb.shadow_color = Color(0.0, 0.015, 0.05, 0.48)
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0, 2)
	sb.content_margin_left = 2
	sb.content_margin_right = 2
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", sb)

	var lbl := Label.new()
	lbl.text = short_code.substr(0, 3).to_upper()
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", font_bold)
	lbl.add_theme_font_size_override("font_size", maxi(9, int(sz * 0.34)))
	var lum := primary.r * 0.299 + primary.g * 0.587 + primary.b * 0.114
	lbl.add_theme_color_override("font_color", Color("#060d15") if lum > 0.55 else Color.WHITE)
	lbl.add_theme_constant_override("outline_size", 2)
	lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.68))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(lbl)
	return p


func format_money(amount: float) -> String:
	var abs_v := absf(amount)
	var sign_s := "-" if amount < 0.0 else ""
	if abs_v >= 1000000.0:
		return "%s€%.2fM" % [sign_s, abs_v / 1000000.0]
	elif abs_v >= 1000.0:
		return "%s€%.0fK" % [sign_s, abs_v / 1000.0]
	return "%s€%.0f" % [sign_s, abs_v]


func _setup_toast_layer() -> void:
	_toast_layer = CanvasLayer.new()
	_toast_layer.layer = 100
	add_child(_toast_layer)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	margin.offset_left = -400
	margin.offset_right = -18
	margin.offset_top = -220
	margin.offset_bottom = -64
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_layer.add_child(margin)

	_toast_vbox = VBoxContainer.new()
	_toast_vbox.alignment = BoxContainer.ALIGNMENT_END
	_toast_vbox.add_theme_constant_override("separation", 6)
	_toast_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(_toast_vbox)


func show_toast(msg: String, kind: String = "info") -> void:
	if _toast_vbox == null or not is_inside_tree():
		return
	var accent := COL_CYAN
	if kind == "success":
		accent = COL_GREEN
	elif kind == "warn":
		accent = COL_AMBER
	elif kind == "error":
		accent = COL_RED

	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := make_glass_card(accent, false, true, 3, Color(0.024, 0.058, 0.100, 0.98))
	sb.shadow_color = Color(0.0, 0.015, 0.045, 0.55)
	sb.shadow_size = 10
	card.add_theme_stylebox_override("panel", sb)

	var lbl := Label.new()
	lbl.text = msg
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.custom_minimum_size.x = 320
	lbl.add_theme_font_override("font", font_bold)
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", COL_TEXT)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(lbl)
	card.modulate.a = 0.0
	_toast_vbox.add_child(card)

	var tw := create_tween()
	tw.tween_property(card, "modulate:a", 1.0, 0.15).set_trans(Tween.TRANS_CUBIC)
	tw.tween_interval(2.5)
	tw.tween_property(card, "modulate:a", 0.0, 0.25)
	tw.tween_callback(func() -> void:
		if is_instance_valid(card):
			card.queue_free()
	)
