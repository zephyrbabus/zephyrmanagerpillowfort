extends Control

## ZEPHYR MANAGER 27 — Precision Broadcast Boot & Splash Screen
## Seamless Studio Emblem, Corner Engine Telemetry, Sharp Accent Hairlines & Crisp Turkish Typography

var _prompt_row: HBoxContainer
var _aura_ctrl: Control
var _transitioning := false


class _LogoAmbientAura extends Control:
	var pulse: float = 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5
		if r <= 1.0:
			return
		# Subtle multi-stop radial ambient glow + ultra-thin precision reticle ring
		draw_circle(c, r * 1.00, Color(0.04, 0.28, 0.40, 0.05 + 0.02 * pulse))
		draw_circle(c, r * 0.78, Color(0.10, 0.42, 0.54, 0.06 + 0.03 * pulse))
		draw_circle(c, r * 0.56, Color(0.85, 0.68, 0.30, 0.05 + 0.03 * pulse))
		draw_circle(c, r * 0.34, Color(0.95, 0.80, 0.42, 0.06 + 0.03 * pulse))
		draw_arc(c, r * 0.86, 0.0, TAU, 64, Color(0.133, 0.827, 0.933, 0.12 + 0.06 * pulse), 1.0, true)


func _ready() -> void:
	theme = ThemeManager.app_theme
	_build_ui()


func _build_ui() -> void:
	# Night stadium backdrop
	var bg := TextureRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if ResourceLoader.exists("res://assets/bg_stadium.jpg"):
		bg.texture = load("res://assets/bg_stadium.jpg")
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	# Deep precision slate atmospheric wash
	var overlay := ColorRect.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.016, 0.036, 0.062, 0.82)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)

	# Stadium floodlights, tactical micro-grid & corner reticles
	var atmo := StadiumAtmosphere.new()
	atmo.intensity = 0.85
	add_child(atmo)

	# Top telemetry header strip (subtle native engine boot info)
	var top_margin := MarginContainer.new()
	top_margin.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_margin.add_theme_constant_override("margin_left", 28)
	top_margin.add_theme_constant_override("margin_right", 28)
	top_margin.add_theme_constant_override("margin_top", 18)
	top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_margin)

	var top_hb := HBoxContainer.new()
	top_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_margin.add_child(top_hb)

	var tl := ThemeManager.make_mono_label("ZEPHYR MOTORU // v27.2  •  60 FPS FİZİK", 11, Color(0.45, 0.78, 0.90, 0.65))
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(tl)

	var tr := ThemeManager.make_mono_label("ÇEVRİMDIŞI VERİTABANI HAZIR  •  18 LİG / 350 KULÜP", 11, Color(0.45, 0.78, 0.90, 0.65), HORIZONTAL_ALIGNMENT_RIGHT)
	top_hb.add_child(tr)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 10)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(vb)

	# Seamless Studio Logo floating over radial ambient aura (zero boxy frame)
	if ResourceLoader.exists("res://assets/studio_logo.jpg"):
		var logo_stage := Control.new()
		logo_stage.custom_minimum_size = Vector2(290, 214)
		logo_stage.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		logo_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(logo_stage)

		_aura_ctrl = _LogoAmbientAura.new()
		_aura_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		logo_stage.add_child(_aura_ctrl)

		var logo := ThemeManager.make_blended_logo("res://assets/studio_logo.jpg", Vector2(256, 256), false, 0.28)
		logo.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		logo.offset_left = -128
		logo.offset_right = 128
		logo.offset_top = -128
		logo.offset_bottom = 128
		logo_stage.add_child(logo)
		ThemeManager.animate_entrance(logo_stage, 0.04)

	# Tracked-out studio label
	var presents := Label.new()
	presents.text = "S  U  N  A  R"
	presents.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	presents.add_theme_font_override("font", ThemeManager.font_mono)
	presents.add_theme_font_size_override("font_size", 11)
	presents.add_theme_color_override("font_color", Color(0.92, 0.78, 0.45, 0.85))
	presents.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(presents)
	ThemeManager.animate_entrance(presents, 0.12)

	# Flagship Title
	var title := Label.new()
	title.text = "ZEPHYR MANAGER 27"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", ThemeManager.font_bold)
	title.add_theme_font_size_override("font_size", 56)
	title.add_theme_color_override("font_color", Color.WHITE)
	title.add_theme_color_override("font_shadow_color", Color(0.0, 0.06, 0.14, 0.85))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 4)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(title)
	ThemeManager.animate_entrance(title, 0.18)

	# Precision dual-tone accent hairline (cyan core + subtle side wings)
	var accent_hb := HBoxContainer.new()
	accent_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	accent_hb.add_theme_constant_override("separation", 4)
	accent_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(accent_hb)

	var wing_l := ColorRect.new()
	wing_l.custom_minimum_size = Vector2(72, 1)
	wing_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	wing_l.color = Color(0.133, 0.827, 0.933, 0.28)
	wing_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	accent_hb.add_child(wing_l)

	var core_bar := ColorRect.new()
	core_bar.custom_minimum_size = Vector2(96, 2)
	core_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	core_bar.color = ThemeManager.COL_CYAN_BRIGHT
	core_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	accent_hb.add_child(core_bar)

	var wing_r := ColorRect.new()
	wing_r.custom_minimum_size = Vector2(72, 1)
	wing_r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	wing_r.color = Color(0.133, 0.827, 0.933, 0.28)
	wing_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	accent_hb.add_child(wing_r)
	ThemeManager.animate_entrance(accent_hb, 0.24)

	# Precision tabular telemetry spec line
	var feat_lbl := ThemeManager.make_mono_label(
		"18 LİG  |  350 KULÜP  |  6.300+ OYUNCU  |  60 FPS FİZİK MOTORU  |  %100 ÇEVRİMDIŞI",
		11,
		Color(0.68, 0.84, 0.94, 0.82),
		HORIZONTAL_ALIGNMENT_CENTER
	)
	vb.add_child(feat_lbl)
	ThemeManager.animate_entrance(feat_lbl, 0.30)

	var spacer := Control.new()
	spacer.custom_minimum_size.y = 24
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(spacer)

	# Sleek beveled tap-to-continue prompt
	_prompt_row = HBoxContainer.new()
	_prompt_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_prompt_row.add_theme_constant_override("separation", 12)
	_prompt_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_prompt_row)

	var line_l := ColorRect.new()
	line_l.custom_minimum_size = Vector2(40, 1)
	line_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line_l.color = Color(0.133, 0.827, 0.933, 0.45)
	line_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_row.add_child(line_l)

	var prompt_badge := PanelContainer.new()
	var psb := ThemeManager.make_pill_style(Color(0.032, 0.085, 0.138, 0.78), ThemeManager.COL_CYAN, 3)
	psb.content_margin_left = 18
	psb.content_margin_right = 18
	psb.content_margin_top = 6
	psb.content_margin_bottom = 6
	prompt_badge.add_theme_stylebox_override("panel", psb)
	prompt_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_row.add_child(prompt_badge)

	var prompt_lbl := Label.new()
	prompt_lbl.text = "DEVAM ETMEK İÇİN HERHANGİ BİR YERE DOKUNUN"
	prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_lbl.add_theme_font_override("font", ThemeManager.font_bold)
	prompt_lbl.add_theme_font_size_override("font_size", 13)
	prompt_lbl.add_theme_color_override("font_color", Color.WHITE)
	prompt_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_badge.add_child(prompt_lbl)

	var line_r := ColorRect.new()
	line_r.custom_minimum_size = Vector2(40, 1)
	line_r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line_r.color = Color(0.133, 0.827, 0.933, 0.45)
	line_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_row.add_child(line_r)
	ThemeManager.animate_entrance(_prompt_row, 0.36)

	# Fullscreen invisible tap button so both mouse and touch work reliably
	var tap_btn := Button.new()
	tap_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tap_btn.flat = true
	tap_btn.focus_mode = Control.FOCUS_NONE
	tap_btn.modulate.a = 0.0
	tap_btn.pressed.connect(_go_to_menu)
	add_child(tap_btn)


func _process(_delta: float) -> void:
	if not is_inside_tree():
		return
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.0028)
	if _prompt_row != null:
		_prompt_row.modulate.a = 0.52 + 0.48 * pulse
	if _aura_ctrl != null:
		(_aura_ctrl as _LogoAmbientAura).pulse = pulse
		_aura_ctrl.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		_go_to_menu()


func _go_to_menu() -> void:
	if _transitioning or not is_inside_tree():
		return
	_transitioning = true
	AudioManager.play_sfx("ui_click")
	AudioManager.play_menu_music()
	call_deferred("_do_scene_change")


func _do_scene_change() -> void:
	if is_inside_tree():
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
