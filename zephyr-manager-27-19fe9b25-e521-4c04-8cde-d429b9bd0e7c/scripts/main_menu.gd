extends Control

## ZEPHYR MANAGER 27 — AAA Cinematic Main Menu
## Frameless display navigation, live parallax night-stadium atmosphere,
## open Hero Club Showcase, procedural console UI audio, and preserved sub-screens.

const FEATURED_CLUB_IDS: Array[String] = ["c_001", "c_002", "c_003", "c_125", "c_145"]

var _atmo: StadiumAtmosphere
var _parallax_target: Vector2 = Vector2.ZERO
var _parallax_current: Vector2 = Vector2.ZERO

# Top bar controls
var _license_btn: Button
var _mute_btn: Button

# Left frameless navigation
var _nav_vbox: VBoxContainer
var _nav_entries: Dictionary = {} # key -> {btn, bar, glow, label_box, title_lbl, sub_lbl, is_primary}
var _active_nav_key: String = "home"
var _continue_slot_idx: int = -1
var _continue_subtitle: String = ""

# Right stage: Mode A (Hero Showcase) vs Mode B (Sub-screen)
var _hero_stage: Control
var _hero_content_box: VBoxContainer
var _hero_selector_row: HBoxContainer
var _featured_ids: Array[String] = []
var _featured_idx: int = 0
var _featured_pills: Array[Button] = []

var _subscreen_card: PanelContainer
var _right_pinned_top: VBoxContainer
var _right_container: VBoxContainer
var _guide_modal: GuideModal

# Setup wizard state (preserved 100%)
var _preview_world: Dictionary = {}
var _setup_selected_leagues: Array = ["tr_1", "tr_2", "en_1", "es_1", "it_1", "de_1"]
var _setup_league_id: String = "tr_1"
var _setup_club_id: String = "c_001"
var _setup_mgr_name: String = ""
var _setup_mgr_arch: String = "Taktik Dehası"
var _setup_suit_color: String = "#0e7490"
var _setup_avatar_3d: bool = true


func _ready() -> void:
	theme = ThemeManager.app_theme
	AudioManager.play_menu_music()
	_preview_world = GameState.preview_world_for_setup(272027)
	_resolve_featured_clubs()
	_build_ui()
	_guide_modal = GuideModal.new()
	add_child(_guide_modal)
	_show_home_showcase(false)
	_check_saved_career_async()


func _process(delta: float) -> void:
	var smooth := 1.0 - exp(-6.5 * delta)
	_parallax_current = _parallax_current.lerp(_parallax_target, smooth)
	if is_instance_valid(_atmo):
		_atmo.parallax_offset = _parallax_current


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var vp_sz := get_viewport_rect().size
		if vp_sz.x > 1.0 and vp_sz.y > 1.0:
			var nx := clampf((event.position.x / vp_sz.x) * 2.0 - 1.0, -1.0, 1.0)
			var ny := clampf((event.position.y / vp_sz.y) * 2.0 - 1.0, -1.0, 1.0)
			_parallax_target = Vector2(-nx * 24.0, -ny * 14.0)
	elif event is InputEventScreenDrag or event is InputEventScreenTouch:
		var vp_sz := get_viewport_rect().size
		if vp_sz.x > 1.0 and vp_sz.y > 1.0:
			var nx := clampf((event.position.x / vp_sz.x) * 2.0 - 1.0, -1.0, 1.0)
			var ny := clampf((event.position.y / vp_sz.y) * 2.0 - 1.0, -1.0, 1.0)
			_parallax_target = Vector2(-nx * 20.0, -ny * 12.0)


func _unhandled_input(event: InputEvent) -> void:
	if not is_inside_tree():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if is_instance_valid(_guide_modal) and _guide_modal.visible:
				return
			var focus_owner := get_viewport().gui_get_focus_owner()
			if focus_owner is LineEdit or focus_owner is TextEdit or focus_owner is CodeEdit:
				focus_owner.release_focus()
				get_viewport().set_input_as_handled()
				return
			if _active_nav_key != "home":
				AudioManager.play_ui_back()
				_show_home_showcase(true)
				get_viewport().set_input_as_handled()


func _resolve_featured_clubs() -> void:
	_featured_ids.clear()
	var clubs_dict: Dictionary = _preview_world.get("clubs", {})
	for cid in FEATURED_CLUB_IDS:
		if clubs_dict.has(cid):
			_featured_ids.append(cid)
	if _featured_ids.is_empty():
		for k in clubs_dict.keys():
			_featured_ids.append(str(k))
			if _featured_ids.size() >= 5:
				break
	_featured_idx = clampi(_featured_idx, 0, maxi(0, _featured_ids.size() - 1))


func _build_ui() -> void:
	# 1. FULL-SCREEN LIVE PARALLAX NIGHT STADIUM ATMOSPHERE
	var base_fill := ColorRect.new()
	base_fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base_fill.color = Color("#040b14")
	base_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base_fill)

	_atmo = StadiumAtmosphere.new()
	_atmo.cinematic_mode = true
	_atmo.intensity = 1.0
	_atmo.show_tactical_grid = false
	_atmo.show_pitch_blueprint = false
	_atmo.clip_contents = true
	if ResourceLoader.exists("res://assets/bg_stadium.jpg"):
		_atmo.bg_texture = load("res://assets/bg_stadium.jpg")
	add_child(_atmo)

	# 2. SAFE VIEWPORT SHELL
	var is_t := ThemeManager.is_touch()
	var safe := MarginContainer.new()
	safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	safe.add_theme_constant_override("margin_left", 24 if is_t else 44)
	safe.add_theme_constant_override("margin_right", 24 if is_t else 44)
	safe.add_theme_constant_override("margin_top", 18 if is_t else 26)
	safe.add_theme_constant_override("margin_bottom", 14 if is_t else 20)
	add_child(safe)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 12)
	safe.add_child(root_vb)

	# 3. ULTRA-CLEAN FRAMELESS TOP BAR
	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 12)
	root_vb.add_child(top_hb)

	# Top-left: Crisp ZEPHYR MANAGER 27 brand (clickable back to home)
	var brand_btn := Button.new()
	brand_btn.flat = true
	brand_btn.focus_mode = Control.FOCUS_NONE
	brand_btn.custom_minimum_size.y = 44
	brand_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty_sb := StyleBoxEmpty.new()
	for st in ["normal", "hover", "pressed", "focus"]:
		brand_btn.add_theme_stylebox_override(st, empty_sb)
	brand_btn.pressed.connect(func() -> void:
		if _active_nav_key != "home":
			AudioManager.play_ui_back()
			_show_home_showcase(true)
	)
	top_hb.add_child(brand_btn)

	var brand_hb := HBoxContainer.new()
	brand_hb.add_theme_constant_override("separation", 10)
	brand_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brand_btn.add_child(brand_hb)

	if ResourceLoader.exists("res://assets/game_logo.jpg"):
		var ico := ThemeManager.make_blended_logo("res://assets/game_logo.jpg", Vector2(32, 32), true, 0.22)
		brand_hb.add_child(ico)

	var title_main := Label.new()
	title_main.text = "ZEPHYR MANAGER"
	title_main.add_theme_font_override("font", ThemeManager.font_bold)
	title_main.add_theme_font_size_override("font_size", 24 if not is_t else 22)
	title_main.add_theme_color_override("font_color", Color.WHITE)
	title_main.add_theme_color_override("font_shadow_color", Color(0.0, 0.03, 0.08, 0.72))
	title_main.add_theme_constant_override("shadow_offset_y", 2)
	title_main.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_main.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brand_hb.add_child(title_main)

	var title_num := Label.new()
	title_num.text = "27"
	title_num.add_theme_font_override("font", ThemeManager.font_bold)
	title_num.add_theme_font_size_override("font_size", 24 if not is_t else 22)
	title_num.add_theme_color_override("font_color", ThemeManager.COL_CYAN)
	title_num.add_theme_color_override("font_shadow_color", Color(0.0, 0.55, 0.75, 0.45))
	title_num.add_theme_constant_override("shadow_offset_y", 2)
	title_num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_num.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brand_hb.add_child(title_num)

	# Keep brand_btn width matching its HBox content
	brand_btn.custom_minimum_size.x = 290

	var top_spacer := Control.new()
	top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hb.add_child(top_spacer)

	# Top-right: Minimal License Badge + Audio Mute/Unmute Toggle
	_license_btn = Button.new()
	_license_btn.focus_mode = Control.FOCUS_NONE
	_license_btn.custom_minimum_size = Vector2(116, 44)
	_license_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_license_btn.add_theme_font_override("font", ThemeManager.font_mono)
	_license_btn.add_theme_font_size_override("font_size", 12)
	_license_btn.mouse_entered.connect(func() -> void: AudioManager.play_ui_hover())
	_license_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_confirm()
		_show_license_panel()
	)
	top_hb.add_child(_license_btn)

	_mute_btn = Button.new()
	_mute_btn.focus_mode = Control.FOCUS_NONE
	_mute_btn.custom_minimum_size = Vector2(46, 44)
	_mute_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_mute_btn.tooltip_text = "Sesi Aç / Kapat"
	_mute_btn.add_theme_font_override("font", ThemeManager.font_bold)
	_mute_btn.add_theme_font_size_override("font_size", 16)
	_mute_btn.mouse_entered.connect(func() -> void: AudioManager.play_ui_hover())
	_mute_btn.pressed.connect(func() -> void:
		AudioManager.set_muted(not AudioManager.muted)
		GameState.save_global_settings()
		_update_top_controls()
		if not AudioManager.muted:
			AudioManager.play_ui_confirm()
	)
	top_hb.add_child(_mute_btn)

	# 4. MAIN CINEMATIC BODY (Left Frameless Nav + Right Open Stage)
	var body_hb := HBoxContainer.new()
	body_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hb.add_theme_constant_override("separation", 28 if not is_t else 16)
	root_vb.add_child(body_hb)

	# Left Frameless Navigation Column
	var left_wrap := VBoxContainer.new()
	left_wrap.custom_minimum_size.x = 300 if not is_t else 255
	left_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	left_wrap.mouse_filter = Control.MOUSE_FILTER_PASS
	body_hb.add_child(left_wrap)

	_nav_vbox = VBoxContainer.new()
	_nav_vbox.add_theme_constant_override("separation", 6 if not is_t else 4)
	_nav_vbox.mouse_filter = Control.MOUSE_FILTER_PASS
	left_wrap.add_child(_nav_vbox)

	_rebuild_left_nav()

	# Right Dynamic Stage Wrapper
	var right_stack := Control.new()
	right_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_stack.mouse_filter = Control.MOUSE_FILTER_PASS
	body_hb.add_child(right_stack)

	# Mode A: Open Hero Club Showcase (no heavy rectangular boxes)
	_hero_stage = Control.new()
	_hero_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hero_stage.mouse_filter = Control.MOUSE_FILTER_PASS
	right_stack.add_child(_hero_stage)

	var hero_align := VBoxContainer.new()
	hero_align.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hero_align.alignment = BoxContainer.ALIGNMENT_CENTER
	hero_align.add_theme_constant_override("separation", 18)
	hero_align.mouse_filter = Control.MOUSE_FILTER_PASS
	_hero_stage.add_child(hero_align)

	# Right-aligned spacious Hero Club Showcase container
	var hero_pad := HBoxContainer.new()
	hero_pad.mouse_filter = Control.MOUSE_FILTER_PASS
	hero_align.add_child(hero_pad)

	var hero_left_air := Control.new()
	hero_left_air.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_left_air.size_flags_stretch_ratio = 0.25
	hero_left_air.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero_pad.add_child(hero_left_air)

	var hero_panel := PanelContainer.new()
	hero_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_panel.size_flags_stretch_ratio = 1.0
	var hero_sb := StyleBoxFlat.new()
	hero_sb.bg_color = Color(0.016, 0.040, 0.072, 0.56)
	hero_sb.border_color = Color(0.133, 0.827, 0.933, 0.28)
	hero_sb.border_width_top = 2
	hero_sb.border_width_left = 0
	hero_sb.border_width_right = 0
	hero_sb.border_width_bottom = 0
	hero_sb.corner_radius_top_left = 4
	hero_sb.corner_radius_top_right = 4
	hero_sb.corner_radius_bottom_left = 4
	hero_sb.corner_radius_bottom_right = 4
	hero_sb.content_margin_left = 28 if not is_t else 18
	hero_sb.content_margin_right = 28 if not is_t else 18
	hero_sb.content_margin_top = 24 if not is_t else 16
	hero_sb.content_margin_bottom = 22 if not is_t else 16
	hero_panel.add_theme_stylebox_override("panel", hero_sb)
	hero_pad.add_child(hero_panel)

	var hero_inner := VBoxContainer.new()
	hero_inner.add_theme_constant_override("separation", 18)
	hero_panel.add_child(hero_inner)

	_hero_content_box = VBoxContainer.new()
	_hero_content_box.add_theme_constant_override("separation", 14)
	hero_inner.add_child(_hero_content_box)

	var sel_sep := ColorRect.new()
	sel_sep.custom_minimum_size.y = 1
	sel_sep.color = Color(0.133, 0.827, 0.933, 0.16)
	sel_sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero_inner.add_child(sel_sep)

	_hero_selector_row = HBoxContainer.new()
	_hero_selector_row.add_theme_constant_override("separation", 8)
	_hero_selector_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	hero_inner.add_child(_hero_selector_row)

	# Mode B: Clean Frosted Sub-screen Stage (hidden on Home view)
	_subscreen_card = PanelContainer.new()
	_subscreen_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sub_sb := StyleBoxFlat.new()
	sub_sb.bg_color = Color(0.018, 0.044, 0.076, 0.88)
	sub_sb.border_color = Color(0.133, 0.827, 0.933, 0.30)
	sub_sb.border_width_top = 2
	sub_sb.border_width_left = 1
	sub_sb.border_width_right = 1
	sub_sb.border_width_bottom = 1
	sub_sb.set_corner_radius_all(4)
	sub_sb.content_margin_left = 18
	sub_sb.content_margin_right = 18
	sub_sb.content_margin_top = 12
	sub_sb.content_margin_bottom = 14
	sub_sb.shadow_color = Color(0.0, 0.02, 0.05, 0.55)
	sub_sb.shadow_size = 16
	_subscreen_card.add_theme_stylebox_override("panel", sub_sb)
	_subscreen_card.visible = false
	right_stack.add_child(_subscreen_card)

	var sub_outer := VBoxContainer.new()
	sub_outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_outer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sub_outer.add_theme_constant_override("separation", 8)
	_subscreen_card.add_child(sub_outer)

	# Compact top-right back bar inside sub-screens
	var back_row := HBoxContainer.new()
	back_row.alignment = BoxContainer.ALIGNMENT_END
	sub_outer.add_child(back_row)

	var back_btn := Button.new()
	back_btn.text = "← VİTRİNE DÖN  [Esc]"
	back_btn.flat = true
	back_btn.focus_mode = Control.FOCUS_NONE
	back_btn.custom_minimum_size.y = 44 if is_t else 34
	back_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	back_btn.add_theme_font_override("font", ThemeManager.font_mono)
	back_btn.add_theme_font_size_override("font_size", 11)
	back_btn.add_theme_color_override("font_color", Color("#8eb4cc"))
	back_btn.add_theme_color_override("font_hover_color", ThemeManager.COL_CYAN_BRIGHT)
	back_btn.mouse_entered.connect(func() -> void: AudioManager.play_ui_hover())
	back_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_back()
		_show_home_showcase(true)
	)
	back_row.add_child(back_btn)

	_right_pinned_top = VBoxContainer.new()
	_right_pinned_top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_pinned_top.add_theme_constant_override("separation", 8)
	_right_pinned_top.visible = false
	sub_outer.add_child(_right_pinned_top)

	var right_scroll := ScrollContainer.new()
	right_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_scroll.follow_focus = true
	right_scroll.scroll_deadzone = 16 if is_t else 6
	sub_outer.add_child(right_scroll)

	_right_container = VBoxContainer.new()
	_right_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_container.add_theme_constant_override("separation", 8)
	right_scroll.add_child(_right_container)

	# 5. SINGLE THIN BOTTOM BAR
	var foot_vb := VBoxContainer.new()
	foot_vb.add_theme_constant_override("separation", 8)
	foot_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_vb.add_child(foot_vb)

	var foot_line := ColorRect.new()
	foot_line.custom_minimum_size.y = 1
	foot_line.color = Color(0.133, 0.827, 0.933, 0.14)
	foot_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot_vb.add_child(foot_line)

	var foot_hb := HBoxContainer.new()
	foot_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot_vb.add_child(foot_hb)

	var ver_lbl := ThemeManager.make_mono_label("v27.2", 11, Color("#6e8aa3"))
	ver_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot_hb.add_child(ver_lbl)

	var hint_lbl := ThemeManager.make_mono_label("[F] Kılavuz · [Esc] Geri", 11, Color("#88a5bd"), HORIZONTAL_ALIGNMENT_RIGHT)
	foot_hb.add_child(hint_lbl)

	_update_top_controls()


func _has_continuable_career() -> bool:
	return GameState.career_active or _continue_slot_idx > 0


func _get_continue_subtitle() -> String:
	if GameState.career_active:
		var club: Dictionary = GameState.get_player_club()
		return "%s · Sezon %d, Hafta %d" % [str(club.get("name", "Aktif Kariyer")), GameState.season, GameState.week]
	return _continue_subtitle


func _check_saved_career_async() -> void:
	if GameState.career_active:
		return
	for s_idx in range(1, GameState.SAVE_SLOT_COUNT + 1):
		var summary := await GameState.get_slot_summary(s_idx)
		if not is_inside_tree():
			return
		if not summary.is_empty():
			_continue_slot_idx = s_idx
			_continue_subtitle = str(summary.get("label", "Kayıtlı Kariyer"))
			_rebuild_left_nav()
			_set_active_nav(_active_nav_key)
			return


func _rebuild_left_nav() -> void:
	if not is_instance_valid(_nav_vbox):
		return
	for c in _nav_vbox.get_children():
		c.queue_free()
	_nav_entries.clear()

	var has_save := _has_continuable_career()

	if has_save:
		var b_cont := _add_frameless_nav_item("continue", "DEVAM ET", _get_continue_subtitle(), true)
		b_cont.pressed.connect(func() -> void:
			AudioManager.play_ui_confirm()
			if GameState.career_active:
				_goto_scene("res://scenes/career_hub.tscn")
			elif _continue_slot_idx > 0:
				var ok := await GameState.load_from_slot(_continue_slot_idx)
				if ok and is_inside_tree():
					_goto_scene("res://scenes/career_hub.tscn")
		)

	var b_new := _add_frameless_nav_item("new", "YENİ KARİYER", "", not has_save)
	b_new.pressed.connect(func() -> void:
		AudioManager.play_ui_confirm()
		_show_new_career_wizard()
	)

	var b_load := _add_frameless_nav_item("load", "KAYIT YÜKLE", "", false)
	b_load.pressed.connect(func() -> void:
		AudioManager.play_ui_confirm()
		_show_load_slots_panel()
	)

	var b_lic := _add_frameless_nav_item("license", "LİSANS MERKEZİ", "", false)
	b_lic.pressed.connect(func() -> void:
		AudioManager.play_ui_confirm()
		_show_license_panel()
	)

	var b_set := _add_frameless_nav_item("settings", "AYARLAR", "", false)
	b_set.pressed.connect(func() -> void:
		AudioManager.play_ui_confirm()
		_show_settings_panel()
	)

	var b_guide := _add_frameless_nav_item("guide", "KILAVUZ [F]", "", false)
	b_guide.pressed.connect(func() -> void:
		AudioManager.play_ui_confirm()
		if is_instance_valid(_guide_modal):
			_guide_modal.open_guide()
	)


func _add_frameless_nav_item(key: String, title_txt: String, sub_txt: String, is_primary: bool) -> Button:
	var is_t := ThemeManager.is_touch()
	var item_h := 72 if not sub_txt.is_empty() else (58 if is_primary else (52 if is_t else 46))

	var btn := Button.new()
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(240, item_h)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty_sb := StyleBoxEmpty.new()
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		btn.add_theme_stylebox_override(st, empty_sb)
	_nav_vbox.add_child(btn)

	# Subtle translucent cyan sweep backdrop on hover/active
	var glow := ColorRect.new()
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glow.color = Color(0.133, 0.827, 0.933, 0.0)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(glow)

	# Glowing cyan left accent bar (#22d3ee)
	var bar := ColorRect.new()
	bar.anchor_top = 0.16
	bar.anchor_bottom = 0.84
	bar.offset_left = 0.0
	bar.offset_right = 4.0 if is_primary else 0.0
	bar.color = ThemeManager.COL_CYAN
	bar.modulate.a = 0.95 if is_primary else 0.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(bar)

	# Sliding typography container
	var label_box := VBoxContainer.new()
	label_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label_box.offset_left = 14.0 if is_primary else 6.0
	label_box.offset_right = -4.0
	label_box.alignment = BoxContainer.ALIGNMENT_CENTER
	label_box.add_theme_constant_override("separation", 2)
	label_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(label_box)

	var font_sz := 32 if (is_primary and not sub_txt.is_empty()) else (28 if is_primary else 22)
	if is_t:
		font_sz = maxi(20, font_sz - 2)

	var title_lbl := Label.new()
	title_lbl.text = title_txt
	title_lbl.add_theme_font_override("font", ThemeManager.font_bold)
	title_lbl.add_theme_font_size_override("font_size", font_sz)
	title_lbl.add_theme_color_override("font_color", Color.WHITE if is_primary else Color("#a8c0d4"))
	title_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.03, 0.08, 0.78))
	title_lbl.add_theme_constant_override("shadow_offset_y", 2)
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label_box.add_child(title_lbl)

	var sub_lbl: Label = null
	if not sub_txt.is_empty():
		sub_lbl = Label.new()
		sub_lbl.text = sub_txt
		sub_lbl.add_theme_font_override("font", ThemeManager.font_regular)
		sub_lbl.add_theme_font_size_override("font_size", 13)
		sub_lbl.add_theme_color_override("font_color", ThemeManager.COL_CYAN_BRIGHT)
		sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label_box.add_child(sub_lbl)

	var entry := {
		"btn": btn,
		"bar": bar,
		"glow": glow,
		"label_box": label_box,
		"title_lbl": title_lbl,
		"sub_lbl": sub_lbl,
		"is_primary": is_primary,
	}
	_nav_entries[key] = entry

	btn.mouse_entered.connect(func() -> void:
		AudioManager.play_ui_hover()
		_animate_nav_entry(key, true)
	)
	btn.mouse_exited.connect(func() -> void:
		_animate_nav_entry(key, _active_nav_key == key)
	)

	return btn


func _animate_nav_entry(key: String, highlighted: bool) -> void:
	if not _nav_entries.has(key):
		return
	var entry: Dictionary = _nav_entries[key]
	var btn: Button = entry["btn"]
	if not is_instance_valid(btn) or not btn.is_inside_tree():
		return
	var bar: ColorRect = entry["bar"]
	var glow: ColorRect = entry["glow"]
	var label_box: VBoxContainer = entry["label_box"]
	var title_lbl: Label = entry["title_lbl"]
	var is_primary: bool = bool(entry["is_primary"])
	var is_active := (_active_nav_key == key)

	var target_bar_w := 4.0 if (highlighted or is_active or is_primary) else 0.0
	var target_bar_a := 1.0 if (highlighted or is_active) else (0.75 if is_primary else 0.0)
	var target_shift := 18.0 if (highlighted or is_active) else (12.0 if is_primary else 4.0)
	var target_glow_a := 0.11 if (highlighted or is_active) else 0.0
	var target_col := ThemeManager.COL_CYAN_BRIGHT if is_active else (Color.WHITE if (highlighted or is_primary) else Color("#9cb6cc"))

	title_lbl.add_theme_color_override("font_color", target_col)

	var tw := btn.create_tween().set_parallel(true)
	tw.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(bar, "offset_right", target_bar_w, 0.18)
	tw.tween_property(bar, "modulate:a", target_bar_a, 0.18)
	tw.tween_property(label_box, "offset_left", target_shift, 0.20)
	tw.tween_property(glow, "color:a", target_glow_a, 0.18)


func _set_active_nav(key: String) -> void:
	_active_nav_key = key
	for k in _nav_entries.keys():
		_animate_nav_entry(str(k), str(k) == key)


func _update_top_controls() -> void:
	var is_full := GameState.license_mode == "ZEPHYR-FULL"
	if is_instance_valid(_license_btn):
		_license_btn.text = "ZEPHYR-FULL" if is_full else "No Data"
		var accent := ThemeManager.COL_GREEN_BRIGHT if is_full else ThemeManager.COL_CYAN
		var bg_norm := Color(0.04, 0.24, 0.18, 0.45) if is_full else Color(0.03, 0.14, 0.22, 0.48)
		var sb := StyleBoxFlat.new()
		sb.bg_color = bg_norm
		sb.border_color = Color(accent.r, accent.g, accent.b, 0.55)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(3)
		sb.content_margin_left = 12
		sb.content_margin_right = 12
		sb.content_margin_top = 6
		sb.content_margin_bottom = 6
		var sb_hov := sb.duplicate()
		sb_hov.bg_color = bg_norm.lightened(0.14)
		sb_hov.border_color = accent
		_license_btn.add_theme_stylebox_override("normal", sb)
		_license_btn.add_theme_stylebox_override("hover", sb_hov)
		_license_btn.add_theme_stylebox_override("pressed", sb_hov)
		_license_btn.add_theme_color_override("font_color", accent.lightened(0.22))
		_license_btn.add_theme_color_override("font_hover_color", Color.WHITE)

	if is_instance_valid(_mute_btn):
		_mute_btn.text = "🔇" if AudioManager.muted else "🔊"
		var m_accent := Color("#7f97ad") if AudioManager.muted else ThemeManager.COL_CYAN
		var msb := StyleBoxFlat.new()
		msb.bg_color = Color(0.03, 0.08, 0.14, 0.50)
		msb.border_color = Color(m_accent.r, m_accent.g, m_accent.b, 0.40)
		msb.set_border_width_all(1)
		msb.set_corner_radius_all(3)
		var msb_hov := msb.duplicate()
		msb_hov.bg_color = Color(0.06, 0.16, 0.24, 0.72)
		msb_hov.border_color = ThemeManager.COL_CYAN_BRIGHT
		_mute_btn.add_theme_stylebox_override("normal", msb)
		_mute_btn.add_theme_stylebox_override("hover", msb_hov)
		_mute_btn.add_theme_stylebox_override("pressed", msb_hov)
		_mute_btn.add_theme_color_override("font_color", Color("#94a3b8") if AudioManager.muted else Color.WHITE)


func _goto_scene(path: String) -> void:
	call_deferred("_do_goto_scene", path)


func _do_goto_scene(path: String) -> void:
	if is_inside_tree():
		get_tree().change_scene_to_file(path)


func _clear_right() -> void:
	if is_instance_valid(_right_pinned_top):
		for c in _right_pinned_top.get_children():
			c.queue_free()
		_right_pinned_top.visible = false
	if is_instance_valid(_right_container):
		for c in _right_container.get_children():
			c.queue_free()


func _open_subscreen_stage() -> void:
	if is_instance_valid(_hero_stage):
		_hero_stage.visible = false
	if is_instance_valid(_subscreen_card):
		_subscreen_card.visible = true
		_subscreen_card.modulate.a = 0.0
		var tw := _subscreen_card.create_tween()
		tw.tween_property(_subscreen_card, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


func _show_home_showcase(animate: bool = true) -> void:
	_set_active_nav("home")
	_clear_right()
	if is_instance_valid(_subscreen_card):
		_subscreen_card.visible = false
	if is_instance_valid(_hero_stage):
		_hero_stage.visible = true
		if animate:
			_hero_stage.modulate.a = 0.0
			var tw := _hero_stage.create_tween()
			tw.tween_property(_hero_stage, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_build_hero_club_showcase(animate)


func _find_league_name(league_id: String) -> String:
	var leagues_arr: Array = _preview_world.get("leagues", [])
	for lg in leagues_arr:
		if str(lg.get("id", "")) == league_id:
			return str(lg.get("name", ""))
	return ""


func _build_hero_club_showcase(animate: bool = true) -> void:
	if not is_instance_valid(_hero_content_box) or not is_instance_valid(_hero_selector_row):
		return
	for c in _hero_content_box.get_children():
		c.queue_free()
	for c in _hero_selector_row.get_children():
		c.queue_free()
	_featured_pills.clear()

	if _featured_ids.is_empty():
		return

	var clubs_dict: Dictionary = _preview_world.get("clubs", {})
	var cid: String = _featured_ids[_featured_idx]
	if not clubs_dict.has(cid):
		return
	var club: Dictionary = clubs_dict[cid]
	var primary_col := Color("#" + str(club.get("primary", "22d3ee")))
	var secondary_col := Color("#" + str(club.get("secondary", "ffffff")))
	var accent_col := primary_col.lightened(0.28)
	if accent_col.get_luminance() < 0.36:
		accent_col = ThemeManager.COL_CYAN_BRIGHT

	var league_name := _find_league_name(str(club.get("league_id", "")))
	var eyebrow_txt := "ÖNE ÇIKAN KULÜP" if league_name.is_empty() else ("ÖNE ÇIKAN KULÜP  ·  %s" % league_name.to_upper())
	var eyebrow := ThemeManager.make_mono_label(eyebrow_txt, 11, ThemeManager.COL_CYAN_BRIGHT)
	_hero_content_box.add_child(eyebrow)

	# Crest + Club Name & Stadium
	var head_hb := HBoxContainer.new()
	head_hb.add_theme_constant_override("separation", 20)
	_hero_content_box.add_child(head_hb)

	var crest := ThemeManager.make_crest(primary_col, secondary_col, str(club.get("short", "ZPH")), 86)
	head_hb.add_child(crest)

	var info_vb := VBoxContainer.new()
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	info_vb.add_theme_constant_override("separation", 4)
	head_hb.add_child(info_vb)

	var club_name := Label.new()
	club_name.text = str(club.get("name", "Kulüp"))
	club_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	club_name.add_theme_font_override("font", ThemeManager.font_bold)
	club_name.add_theme_font_size_override("font_size", 32 if not ThemeManager.is_touch() else 26)
	club_name.add_theme_color_override("font_color", Color.WHITE)
	club_name.add_theme_color_override("font_shadow_color", Color(0.0, 0.03, 0.08, 0.80))
	club_name.add_theme_constant_override("shadow_offset_y", 2)
	info_vb.add_child(club_name)

	var stadium_lbl := Label.new()
	stadium_lbl.text = "%s  ·  %d Kapasite" % [str(club.get("stadium", "Stadyum")), int(club.get("capacity", 30000))]
	stadium_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stadium_lbl.add_theme_font_override("font", ThemeManager.font_regular)
	stadium_lbl.add_theme_font_size_override("font_size", 14)
	stadium_lbl.add_theme_color_override("font_color", Color("#b4cde0"))
	info_vb.add_child(stadium_lbl)

	# Sleek Power & Budget Stat Bars
	var stats_vb := VBoxContainer.new()
	stats_vb.add_theme_constant_override("separation", 10)
	_hero_content_box.add_child(stats_vb)

	var rep_val := int(club.get("rep", 75))
	var budget_val := int(club.get("budget", 10000000))
	var budget_pct := clampf((float(budget_val) / 85000000.0) * 100.0, 14.0, 100.0)

	_add_hero_metric_bar(stats_vb, "KULÜP GÜCÜ", "%d / 100" % rep_val, float(rep_val), accent_col)
	_add_hero_metric_bar(stats_vb, "TRANSFER BÜTÇESİ", ThemeManager.format_money(budget_val), budget_pct, ThemeManager.COL_GREEN_BRIGHT)

	# Prominent Primary CTA: BU KULÜPLE BAŞLA
	var cta_row := HBoxContainer.new()
	cta_row.add_theme_constant_override("separation", 12)
	_hero_content_box.add_child(cta_row)

	var start_club_btn := Button.new()
	start_club_btn.text = "BU KULÜPLE BAŞLA"
	start_club_btn.custom_minimum_size = Vector2(248, 48)
	start_club_btn.focus_mode = Control.FOCUS_NONE
	start_club_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_style_hero_cta_button(start_club_btn)
	var target_cid: String = cid
	var target_lid: String = str(club.get("league_id", "tr_1"))
	start_club_btn.mouse_entered.connect(func() -> void: AudioManager.play_ui_hover())
	start_club_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_confirm()
		_setup_league_id = target_lid
		_setup_club_id = target_cid
		call_deferred("_show_new_career_wizard")
	)
	cta_row.add_child(start_club_btn)

	# Slim Club Selector Pills underneath (44px touch target height)
	for i in range(_featured_ids.size()):
		var f_cid: String = _featured_ids[i]
		if not clubs_dict.has(f_cid):
			continue
		var fc: Dictionary = clubs_dict[f_cid]
		var is_sel := (i == _featured_idx)

		var pill := Button.new()
		pill.text = str(fc.get("short", "KLP")).to_upper()
		pill.custom_minimum_size = Vector2(64, 44)
		pill.focus_mode = Control.FOCUS_NONE
		pill.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		pill.add_theme_font_override("font", ThemeManager.font_mono)
		pill.add_theme_font_size_override("font_size", 12)

		var psb := StyleBoxFlat.new()
		psb.bg_color = Color(0.133, 0.827, 0.933, 0.16) if is_sel else Color(0.04, 0.09, 0.15, 0.36)
		psb.border_color = ThemeManager.COL_CYAN_BRIGHT if is_sel else Color(0.45, 0.65, 0.80, 0.20)
		psb.border_width_bottom = 3 if is_sel else 1
		psb.border_width_top = 0
		psb.border_width_left = 0
		psb.border_width_right = 0
		psb.set_corner_radius_all(2)
		var psb_hov := psb.duplicate()
		psb_hov.bg_color = Color(0.133, 0.827, 0.933, 0.24)
		psb_hov.border_color = ThemeManager.COL_CYAN
		pill.add_theme_stylebox_override("normal", psb)
		pill.add_theme_stylebox_override("hover", psb_hov)
		pill.add_theme_stylebox_override("pressed", psb_hov)
		pill.add_theme_color_override("font_color", Color.WHITE if is_sel else Color("#8fa9bf"))
		pill.add_theme_color_override("font_hover_color", Color.WHITE)

		var pick_i := i
		pill.mouse_entered.connect(func() -> void: AudioManager.play_ui_hover())
		pill.pressed.connect(func() -> void:
			if _featured_idx != pick_i:
				AudioManager.play_ui_confirm()
				_featured_idx = pick_i
				_build_hero_club_showcase(true)
		)
		_hero_selector_row.add_child(pill)
		_featured_pills.append(pill)

	if animate:
		_hero_content_box.modulate.a = 0.0
		var tw := _hero_content_box.create_tween()
		tw.tween_property(_hero_content_box, "modulate:a", 1.0, 0.20).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


func _add_hero_metric_bar(parent: VBoxContainer, label_txt: String, val_txt: String, pct: float, fill_col: Color) -> void:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	parent.add_child(vb)

	var hb := HBoxContainer.new()
	vb.add_child(hb)

	var l := ThemeManager.make_mono_label(label_txt, 11, Color("#98b4cb"))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(l)

	var v := ThemeManager.make_mono_label(val_txt, 13, fill_col.lightened(0.24), HORIZONTAL_ALIGNMENT_RIGHT)
	hb.add_child(v)

	var bar := ThemeManager.make_stat_bar(pct, fill_col, 5)
	vb.add_child(bar)


func _style_hero_cta_button(btn: Button) -> void:
	var norm := StyleBoxFlat.new()
	norm.bg_color = Color(0.08, 0.56, 0.68, 0.96)
	norm.border_color = ThemeManager.COL_CYAN_BRIGHT
	norm.border_width_top = 1
	norm.border_width_left = 3
	norm.border_width_right = 1
	norm.border_width_bottom = 1
	norm.set_corner_radius_all(3)
	norm.content_margin_left = 22
	norm.content_margin_right = 22
	norm.content_margin_top = 10
	norm.content_margin_bottom = 10
	norm.shadow_color = Color(0.133, 0.827, 0.933, 0.28)
	norm.shadow_size = 12
	norm.shadow_offset = Vector2(0, 3)

	var hov := norm.duplicate()
	hov.bg_color = Color(0.133, 0.72, 0.85, 1.0)
	hov.shadow_color = Color(0.133, 0.88, 1.0, 0.45)
	hov.shadow_size = 16

	var prs := norm.duplicate()
	prs.bg_color = Color(0.05, 0.42, 0.54, 1.0)
	prs.shadow_size = 2

	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", prs)
	btn.add_theme_font_override("font", ThemeManager.font_bold)
	btn.add_theme_font_size_override("font_size", 15)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color("#d8faff"))


# ==============================================================================
# PRESERVED SUB-SCREENS (100% existing logic intact)
# ==============================================================================

func _show_new_career_wizard() -> void:
	_set_active_nav("new")
	_preview_world = GameState.preview_world_for_setup(272027)
	_clear_right()
	_open_subscreen_stage()
	_right_container.add_child(ThemeManager.make_section_header("YENİ KARİYER KURULUMU & 3D/2D MENAJER STÜDYOSU", "SEZON 1", ThemeManager.COL_CYAN_BRIGHT))

	# 1. Manager Studio Section
	var mgr_box := PanelContainer.new()
	mgr_box.add_theme_stylebox_override("panel", ThemeManager.make_glass_card(ThemeManager.COL_CYAN, false, true, 4, Color(0.026, 0.062, 0.104, 0.96)))
	_right_container.add_child(mgr_box)
	var m_vb := VBoxContainer.new()
	m_vb.add_theme_constant_override("separation", 8)
	mgr_box.add_child(m_vb)
	m_vb.add_child(ThemeManager.make_header_label("1. MENAJER STÜDYOSU (DÖNDÜRÜLEBİLİR 3D / 2D PORTRE)", 14, ThemeManager.COL_CYAN))

	var m_row := HBoxContainer.new()
	m_row.add_theme_constant_override("separation", 14)
	m_vb.add_child(m_row)

	var studio_preview := ManagerStudioPreview.new()
	studio_preview.mode_3d = _setup_avatar_3d
	studio_preview.suit_color = Color(_setup_suit_color)
	m_row.add_child(studio_preview)

	var m_inputs := VBoxContainer.new()
	m_inputs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_inputs.add_theme_constant_override("separation", 8)
	m_row.add_child(m_inputs)

	var name_hb := HBoxContainer.new()
	name_hb.add_theme_constant_override("separation", 8)
	m_inputs.add_child(name_hb)

	var name_ed := LineEdit.new()
	name_ed.text = _setup_mgr_name
	name_ed.placeholder_text = "Örnek: Arda Turan"
	name_ed.max_length = 32
	name_ed.clear_button_enabled = true
	name_ed.custom_minimum_size.y = 44
	name_ed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeManager.configure_text_input(name_ed)
	name_ed.text_changed.connect(func(t: String) -> void: _setup_mgr_name = t)
	name_ed.text_submitted.connect(func(t: String) -> void:
		_setup_mgr_name = t
		if is_instance_valid(name_ed):
			name_ed.release_focus()
	)
	name_ed.focus_exited.connect(func() -> void:
		if is_instance_valid(name_ed):
			_setup_mgr_name = name_ed.text
	)
	name_hb.add_child(name_ed)

	var kb_btn := Button.new()
	kb_btn.text = "⌨"
	kb_btn.tooltip_text = "Ekran Klavyesi (Türkçe / Latin)"
	kb_btn.custom_minimum_size = Vector2(44, 44)
	kb_btn.focus_mode = Control.FOCUS_NONE
	kb_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	kb_btn.add_theme_font_size_override("font_size", 18)
	ThemeManager.style_pill_button(kb_btn, false, ThemeManager.COL_CYAN)
	name_hb.add_child(kb_btn)

	var arch_opt := OptionButton.new()
	arch_opt.custom_minimum_size = Vector2(210, 44)
	for i in range(GameState.ARCHETYPES.size()):
		arch_opt.add_item(GameState.ARCHETYPES[i], i)
		if GameState.ARCHETYPES[i] == _setup_mgr_arch:
			arch_opt.selected = i
	name_hb.add_child(arch_opt)

	var arch_desc := Label.new()
	arch_desc.text = str(GameState.ARCHETYPE_DESC.get(_setup_mgr_arch, ""))
	arch_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	arch_desc.add_theme_font_size_override("font_size", 13)
	arch_desc.add_theme_color_override("font_color", ThemeManager.COL_GREEN_BRIGHT)
	m_inputs.add_child(arch_desc)

	arch_opt.item_selected.connect(func(idx: int) -> void:
		_setup_mgr_arch = GameState.ARCHETYPES[idx]
		arch_desc.text = str(GameState.ARCHETYPE_DESC.get(_setup_mgr_arch, ""))
	)

	var studio_btns := HBoxContainer.new()
	studio_btns.add_theme_constant_override("separation", 8)
	m_inputs.add_child(studio_btns)

	var av_mode_btn := Button.new()
	av_mode_btn.text = "Görünüm: 3D" if _setup_avatar_3d else "Görünüm: 2D"
	av_mode_btn.custom_minimum_size.y = 44
	av_mode_btn.focus_mode = Control.FOCUS_NONE
	ThemeManager.attach_button_fx(av_mode_btn)
	av_mode_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_confirm()
		_setup_avatar_3d = not _setup_avatar_3d
		av_mode_btn.text = "Görünüm: 3D" if _setup_avatar_3d else "Görünüm: 2D"
		studio_preview.set_mode_3d(_setup_avatar_3d)
	)
	studio_btns.add_child(av_mode_btn)

	var suit_lbl := Label.new()
	suit_lbl.text = "Takım Elbise:"
	suit_lbl.add_theme_font_override("font", ThemeManager.font_bold)
	suit_lbl.add_theme_font_size_override("font_size", 13)
	studio_btns.add_child(suit_lbl)

	var suit_btn := ColorPickerButton.new()
	suit_btn.color = Color(_setup_suit_color)
	suit_btn.edit_alpha = false
	suit_btn.custom_minimum_size = Vector2(54, 44)
	suit_btn.focus_mode = Control.FOCUS_NONE
	suit_btn.color_changed.connect(func(c: Color) -> void:
		_setup_suit_color = "#" + c.to_html(false)
		studio_preview.set_suit_color(c)
	)
	studio_btns.add_child(suit_btn)

	var photo_btn := Button.new()
	photo_btn.text = "📷 Fotoğraf / Kamera"
	photo_btn.custom_minimum_size.y = 44
	photo_btn.focus_mode = Control.FOCUS_NONE
	ThemeManager.attach_button_fx(photo_btn)
	photo_btn.pressed.connect(func() -> void: _open_manager_photo_picker(studio_preview))
	studio_btns.add_child(photo_btn)

	# Collapsible Turkish/Latin On-Screen Keyboard (fallback for mobile/web browsers where OS keyboard may not open)
	var kb_panel := _build_manager_name_keyboard(name_ed, kb_btn)
	kb_panel.visible = false
	m_vb.add_child(kb_panel)

	kb_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_confirm()
		kb_panel.visible = not kb_panel.visible
		ThemeManager.style_pill_button(kb_btn, kb_panel.visible, ThemeManager.COL_CYAN)
		if kb_panel.visible and is_instance_valid(name_ed):
			name_ed.grab_focus()
			name_ed.caret_column = name_ed.text.length()
	)

	# 2. League & Club Picker
	var pick_box := PanelContainer.new()
	pick_box.add_theme_stylebox_override("panel", ThemeManager.make_glass_card(ThemeManager.COL_GREEN, false, true, 4, Color(0.026, 0.062, 0.104, 0.96)))
	_right_container.add_child(pick_box)
	var p_vb := VBoxContainer.new()
	p_vb.add_theme_constant_override("separation", 8)
	pick_box.add_child(p_vb)
	p_vb.add_child(ThemeManager.make_header_label("2. LİG VE KULÜP SEÇİMİ (18 LİG AKTİF)", 14, ThemeManager.COL_GREEN_BRIGHT))

	var lg_row := HBoxContainer.new()
	lg_row.add_theme_constant_override("separation", 10)
	p_vb.add_child(lg_row)

	var lg_opt := OptionButton.new()
	lg_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lg_opt.custom_minimum_size.y = 44
	var leagues_arr: Array = _preview_world["leagues"]
	var sel_lg_idx := 0
	for i in range(leagues_arr.size()):
		var lg: Dictionary = leagues_arr[i]
		lg_opt.add_item("%s (%d Kulüp)" % [lg["name"], lg["club_ids"].size()], i)
		if str(lg["id"]) == _setup_league_id:
			sel_lg_idx = i
	lg_opt.selected = sel_lg_idx
	lg_row.add_child(lg_opt)

	var club_opt := OptionButton.new()
	club_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	club_opt.custom_minimum_size.y = 44
	lg_row.add_child(club_opt)

	var club_info_lbl := ThemeManager.make_mono_label("", 11, ThemeManager.COL_CYAN)
	club_info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p_vb.add_child(club_info_lbl)

	var populate_clubs := func(lg_i: int) -> void:
		club_opt.clear()
		var lg: Dictionary = leagues_arr[lg_i]
		_setup_league_id = str(lg["id"])
		var cids: Array = lg["club_ids"]
		var chosen_i := 0
		for j in range(cids.size()):
			var cid: String = str(cids[j])
			var c: Dictionary = _preview_world["clubs"][cid]
			club_opt.add_item("%s  (Güç: %d | Bütçe: %s)" % [c["name"], int(c["rep"]), ThemeManager.format_money(int(c["budget"]))], j)
			if cid == _setup_club_id:
				chosen_i = j
		club_opt.selected = chosen_i
		_setup_club_id = str(cids[chosen_i])
		var sc: Dictionary = _preview_world["clubs"][_setup_club_id]
		club_info_lbl.text = "STADYUM: %s (%d KAPASİTE)  •  KADEME %d  •  KADRO: %d OYUNCU (%%100 KONDİSYON)" % [sc["stadium"], int(sc["capacity"]), int(sc["tier"]), sc["squad"].size()]

	populate_clubs.call(sel_lg_idx)
	lg_opt.item_selected.connect(func(idx: int) -> void:
		_setup_club_id = ""
		populate_clubs.call(idx)
	)
	club_opt.item_selected.connect(func(idx: int) -> void:
		var lg: Dictionary = leagues_arr[lg_opt.selected]
		_setup_club_id = str(lg["club_ids"][idx])
		var sc: Dictionary = _preview_world["clubs"][_setup_club_id]
		club_info_lbl.text = "STADYUM: %s (%d KAPASİTE)  •  KADEME %d  •  KADRO: %d OYUNCU (%%100 KONDİSYON)" % [sc["stadium"], int(sc["capacity"]), int(sc["tier"]), sc["squad"].size()]
	)

	# 3. Start Button
	var start_btn := Button.new()
	start_btn.text = "▶  KARİYERİ BAŞLAT (SEZON 1 • HAFTA 1)"
	start_btn.custom_minimum_size.y = 50
	ThemeManager.style_primary_button(start_btn)
	start_btn.pressed.connect(func() -> void:
		var raw_name: String = name_ed.text if is_instance_valid(name_ed) else _setup_mgr_name
		_setup_mgr_name = raw_name
		var clean_name := raw_name.strip_edges()
		if clean_name.is_empty():
			AudioManager.play_ui_back()
			ThemeManager.show_toast("Lütfen bir menajer adı girin", "warn")
			if is_instance_valid(name_ed):
				name_ed.grab_focus()
				if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
					DisplayServer.virtual_keyboard_show(name_ed.text, Rect2(), DisplayServer.KEYBOARD_TYPE_DEFAULT)
			return
		AudioManager.play_sfx("whistle")
		GameState.start_new_career(_setup_club_id, _setup_selected_leagues, clean_name, _setup_mgr_arch, 272027, _setup_suit_color)
		_goto_scene("res://scenes/career_hub.tscn")
	)
	_right_container.add_child(start_btn)
	ThemeManager.animate_entrance(mgr_box, 0.02)
	ThemeManager.animate_entrance(pick_box, 0.06)

	if not ThemeManager.is_touch():
		name_ed.call_deferred("grab_focus")


func _tr_upper(ch: String) -> String:
	match ch:
		"i":
			return "İ"
		"ı":
			return "I"
		"ç":
			return "Ç"
		"ğ":
			return "Ğ"
		"ö":
			return "Ö"
		"ş":
			return "Ş"
		"ü":
			return "Ü"
		_:
			return ch.to_upper()


func _build_manager_name_keyboard(name_ed: LineEdit, toggle_btn: Button) -> PanelContainer:
	var panel := PanelContainer.new()
	var sb := ThemeManager.make_glass_card(ThemeManager.COL_CYAN, true, false, 3, Color(0.016, 0.038, 0.068, 0.98))
	sb.shadow_size = 0
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	panel.add_child(vb)

	var rows := [
		["q", "w", "e", "r", "t", "y", "u", "ı", "o", "p", "ğ", "ü"],
		["a", "s", "d", "f", "g", "h", "j", "k", "l", "ş", "i"],
		["z", "x", "c", "v", "b", "n", "m", "ö", "ç"],
	]
	var state := {"shift": true}
	var letter_btns: Array[Dictionary] = []
	var shift_btn: Button = null

	var refresh_caps := func() -> void:
		var up: bool = bool(state["shift"])
		for item in letter_btns:
			var b: Button = item["btn"]
			var low: String = str(item["low"])
			if is_instance_valid(b):
				b.text = _tr_upper(low) if up else low
		if is_instance_valid(shift_btn):
			ThemeManager.style_pill_button(shift_btn, up, ThemeManager.COL_CYAN_BRIGHT)

	var key_h := 44 if ThemeManager.is_touch() else 34

	for r_idx in range(rows.size()):
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 4)
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_child(hb)

		if r_idx == 2:
			shift_btn = Button.new()
			shift_btn.text = "⇧"
			shift_btn.custom_minimum_size = Vector2(48, key_h)
			shift_btn.focus_mode = Control.FOCUS_NONE
			shift_btn.add_theme_font_size_override("font_size", 14)
			shift_btn.pressed.connect(func() -> void:
				AudioManager.play_ui_hover()
				state["shift"] = not bool(state["shift"])
				refresh_caps.call()
			)
			hb.add_child(shift_btn)

		var row_keys: Array = rows[r_idx]
		for k in row_keys:
			var low_ch: String = str(k)
			var kbtn := Button.new()
			kbtn.text = _tr_upper(low_ch)
			kbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			kbtn.custom_minimum_size = Vector2(30, key_h)
			kbtn.focus_mode = Control.FOCUS_NONE
			kbtn.add_theme_font_size_override("font_size", 14)
			ThemeManager.style_pill_button(kbtn, false, ThemeManager.COL_CYAN)
			kbtn.pressed.connect(func() -> void:
				if not is_instance_valid(name_ed):
					return
				AudioManager.play_ui_hover()
				if name_ed.max_length > 0 and name_ed.text.length() >= name_ed.max_length:
					return
				var out_ch := _tr_upper(low_ch) if bool(state["shift"]) else low_ch
				var pos := clampi(name_ed.caret_column, 0, name_ed.text.length())
				name_ed.text = name_ed.text.substr(0, pos) + out_ch + name_ed.text.substr(pos)
				name_ed.caret_column = pos + out_ch.length()
				_setup_mgr_name = name_ed.text
				name_ed.text_changed.emit(name_ed.text)
				if bool(state["shift"]):
					state["shift"] = false
					refresh_caps.call()
			)
			hb.add_child(kbtn)
			letter_btns.append({"btn": kbtn, "low": low_ch})

		if r_idx == 2:
			var bk_btn := Button.new()
			bk_btn.text = "⌫"
			bk_btn.custom_minimum_size = Vector2(54, key_h)
			bk_btn.focus_mode = Control.FOCUS_NONE
			bk_btn.add_theme_font_size_override("font_size", 14)
			ThemeManager.style_pill_button(bk_btn, false, ThemeManager.COL_AMBER)
			bk_btn.pressed.connect(func() -> void:
				if not is_instance_valid(name_ed):
					return
				AudioManager.play_ui_hover()
				var pos := clampi(name_ed.caret_column, 0, name_ed.text.length())
				if pos > 0:
					name_ed.text = name_ed.text.substr(0, pos - 1) + name_ed.text.substr(pos)
					name_ed.caret_column = pos - 1
					_setup_mgr_name = name_ed.text
					name_ed.text_changed.emit(name_ed.text)
					if name_ed.text.is_empty() or name_ed.text.ends_with(" "):
						state["shift"] = true
						refresh_caps.call()
			)
			hb.add_child(bk_btn)

	# Bottom action row: Clear, Space, Done
	var bot_hb := HBoxContainer.new()
	bot_hb.add_theme_constant_override("separation", 6)
	vb.add_child(bot_hb)

	var clr_btn := Button.new()
	clr_btn.text = "Temizle"
	clr_btn.custom_minimum_size = Vector2(92, key_h)
	clr_btn.focus_mode = Control.FOCUS_NONE
	clr_btn.add_theme_font_size_override("font_size", 12)
	ThemeManager.style_pill_button(clr_btn, false, ThemeManager.COL_RED)
	clr_btn.pressed.connect(func() -> void:
		if not is_instance_valid(name_ed):
			return
		AudioManager.play_ui_back()
		name_ed.text = ""
		name_ed.caret_column = 0
		_setup_mgr_name = ""
		name_ed.text_changed.emit("")
		state["shift"] = true
		refresh_caps.call()
	)
	bot_hb.add_child(clr_btn)

	var sp_btn := Button.new()
	sp_btn.text = "BOŞLUK"
	sp_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp_btn.custom_minimum_size.y = key_h
	sp_btn.focus_mode = Control.FOCUS_NONE
	sp_btn.add_theme_font_size_override("font_size", 12)
	ThemeManager.style_pill_button(sp_btn, false, ThemeManager.COL_CYAN)
	sp_btn.pressed.connect(func() -> void:
		if not is_instance_valid(name_ed):
			return
		AudioManager.play_ui_hover()
		if name_ed.max_length > 0 and name_ed.text.length() >= name_ed.max_length:
			return
		var pos := clampi(name_ed.caret_column, 0, name_ed.text.length())
		name_ed.text = name_ed.text.substr(0, pos) + " " + name_ed.text.substr(pos)
		name_ed.caret_column = pos + 1
		_setup_mgr_name = name_ed.text
		name_ed.text_changed.emit(name_ed.text)
		state["shift"] = true
		refresh_caps.call()
	)
	bot_hb.add_child(sp_btn)

	var done_btn := Button.new()
	done_btn.text = "TAMAM ✓"
	done_btn.custom_minimum_size = Vector2(104, key_h)
	done_btn.focus_mode = Control.FOCUS_NONE
	done_btn.add_theme_font_size_override("font_size", 12)
	ThemeManager.style_pill_button(done_btn, true, ThemeManager.COL_GREEN)
	done_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_confirm()
		panel.visible = false
		if is_instance_valid(toggle_btn):
			ThemeManager.style_pill_button(toggle_btn, false, ThemeManager.COL_CYAN)
		if is_instance_valid(name_ed):
			_setup_mgr_name = name_ed.text
	)
	bot_hb.add_child(done_btn)

	refresh_caps.call()
	return panel


func _open_manager_photo_picker(studio_preview: ManagerStudioPreview = null) -> void:
	AudioManager.play_ui_confirm()
	if not OS.has_feature("web") and is_inside_tree():
		var fd := FileDialog.new()
		fd.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		fd.access = FileDialog.ACCESS_FILESYSTEM
		fd.filters = PackedStringArray(["*.png, *.jpg, *.jpeg ; Menajer Portre Fotoğrafı"])
		fd.title = "Menajer Fotoğrafı Seç"
		fd.size = Vector2i(620, 420)
		fd.file_selected.connect(func(path: String) -> void:
			GameState.manager["photo_tag"] = path.get_file()
			GameState.manager["photo_path"] = path
			if is_instance_valid(studio_preview):
				var img := Image.load_from_file(path)
				if img != null and not img.is_empty():
					studio_preview.set_photo_texture(ImageTexture.create_from_image(img))
					studio_preview.set_mode_3d(false)
			ThemeManager.show_toast("Menajer portresi yüklendi: %s" % path.get_file(), "success")
			fd.queue_free()
		)
		fd.canceled.connect(fd.queue_free)
		add_child(fd)
		fd.popup_centered()
	else:
		var presets := ["Klasik Stüdyo Portresi", "Saha Kenarı Sportif", "Basın Toplantısı Takım Elbise", "Gece Maçı Ceket"]
		var cur := str(GameState.manager.get("photo_tag", presets[0]))
		var next_i := (presets.find(cur) + 1) % presets.size()
		GameState.manager["photo_tag"] = presets[next_i]
		ThemeManager.show_toast("Stüdyo Portre Modu: %s" % presets[next_i], "info")


func _show_load_slots_panel() -> void:
	_set_active_nav("load")
	_clear_right()
	_open_subscreen_stage()
	_right_container.add_child(ThemeManager.make_section_header("KARİYER YÜKLE — 5 KAYIT YUVASI", "YEREL DEPOLAMA", ThemeManager.COL_CYAN_BRIGHT))

	for s_idx in range(1, GameState.SAVE_SLOT_COUNT + 1):
		var row_card := PanelContainer.new()
		var bg := ThemeManager.COL_ROW_EVEN if s_idx % 2 == 0 else ThemeManager.COL_ROW_ODD
		row_card.add_theme_stylebox_override("panel", ThemeManager.make_glass_card(ThemeManager.COL_BORDER, false, true, 3, bg))
		_right_container.add_child(row_card)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		row_card.add_child(hb)

		var badge := ThemeManager.make_pill_badge("YUVA 0%d" % s_idx, ThemeManager.COL_CYAN, 0.16, 11, true)
		hb.add_child(badge)

		var lbl := Label.new()
		lbl.text = "Kontrol ediliyor..."
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_override("font", ThemeManager.font_bold)
		hb.add_child(lbl)

		var load_btn := Button.new()
		load_btn.text = "YÜKLE"
		load_btn.custom_minimum_size = Vector2(110, 44)
		load_btn.disabled = true
		load_btn.focus_mode = Control.FOCUS_NONE
		hb.add_child(load_btn)

		ThemeManager.animate_entrance(row_card, s_idx * 0.03)
		_hydrate_slot_row(s_idx, lbl, load_btn)


func _hydrate_slot_row(s_idx: int, lbl: Label, load_btn: Button) -> void:
	var summary := await GameState.get_slot_summary(s_idx)
	if not is_inside_tree() or not is_instance_valid(lbl) or not is_instance_valid(load_btn):
		return
	if summary.is_empty():
		lbl.text = "— Boş Kayıt Yuvası —"
		lbl.add_theme_color_override("font_color", ThemeManager.COL_TEXT_DIM)
		load_btn.disabled = true
	else:
		lbl.text = "%s  (Lisans: %s)" % [str(summary.get("label", "Kariyer")), str(summary.get("license_mode", "NO_DATA"))]
		lbl.add_theme_color_override("font_color", ThemeManager.COL_TEXT)
		load_btn.disabled = false
		ThemeManager.style_primary_button(load_btn)
		load_btn.pressed.connect(func() -> void:
			AudioManager.play_ui_confirm()
			var ok := await GameState.load_from_slot(s_idx)
			if ok and is_inside_tree():
				_goto_scene("res://scenes/career_hub.tscn")
		)


func _show_license_panel() -> void:
	_set_active_nav("license")
	_clear_right()
	_open_subscreen_stage()

	_right_pinned_top.visible = true
	var is_full := GameState.license_mode == "ZEPHYR-FULL"

	var lic_card := PanelContainer.new()
	var lic_sb := ThemeManager.make_hero_card(ThemeManager.COL_GREEN if is_full else ThemeManager.COL_CYAN, 4)
	lic_sb.content_margin_left = 16
	lic_sb.content_margin_right = 16
	lic_sb.content_margin_top = 12
	lic_sb.content_margin_bottom = 12
	lic_card.add_theme_stylebox_override("panel", lic_sb)
	_right_pinned_top.add_child(lic_card)

	var lic_vb := VBoxContainer.new()
	lic_vb.add_theme_constant_override("separation", 9)
	lic_card.add_child(lic_vb)

	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 10)
	lic_vb.add_child(hdr_row)
	var hdr_lbl := ThemeManager.make_header_label("LİSANS MERKEZİ — 18 OYNANABİLİR LİG", 18, Color.WHITE)
	hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_row.add_child(hdr_lbl)
	hdr_row.add_child(ThemeManager.make_pill_badge(
		"AKTİF: ZEPHYR-FULL ✓" if is_full else "AKTİF: No Data",
		ThemeManager.COL_GREEN if is_full else ThemeManager.COL_CYAN,
		0.16, 11, true
	))

	var info := Label.new()
	info.text = "Aşağıdaki kutuya 'ZEPHYR-FULL' lisans kodunu yazarak 18 lig, 350 kulüp, stadyumlar ve 6.300+ gerçekçi piyasa değerli oyuncu veritabanını aktifleştirebilirsiniz."
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_theme_font_size_override("font_size", 13)
	info.add_theme_color_override("font_color", ThemeManager.COL_TEXT_MUTED)
	lic_vb.add_child(info)

	var code_hb := HBoxContainer.new()
	code_hb.add_theme_constant_override("separation", 10)
	lic_vb.add_child(code_hb)

	var code_ed := LineEdit.new()
	code_ed.placeholder_text = "Lisans kodunu buraya yazın... (örn: ZEPHYR-FULL)"
	code_ed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code_ed.custom_minimum_size.y = 44
	code_ed.add_theme_font_override("font", ThemeManager.font_mono)
	code_ed.add_theme_font_size_override("font_size", 14)
	ThemeManager.configure_text_input(code_ed)
	code_hb.add_child(code_ed)

	var status_lbl := Label.new()
	status_lbl.text = "İpucu: Kodu yazıp Enter tuşuna basın veya 'LİSANSI AKTİFLEŞTİR' butonuna dokunun."
	status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_lbl.add_theme_font_size_override("font_size", 12)
	status_lbl.add_theme_color_override("font_color", ThemeManager.COL_TEXT_DIM)

	var apply_license := func() -> void:
		if GameState.set_license_code(code_ed.text):
			_preview_world.clear()
			_setup_league_id = "tr_1"
			_setup_club_id = "c_001"
			_preview_world = GameState.preview_world_for_setup(272027)
			_resolve_featured_clubs()
			_rebuild_left_nav()
			_update_top_controls()
			call_deferred("_show_license_panel")
		else:
			status_lbl.text = "✗ Geçersiz kod! Tam veritabanı için 'ZEPHYR-FULL', kurgusal mod için 'No Data' yazın."
			status_lbl.add_theme_color_override("font_color", ThemeManager.COL_RED)
			code_ed.grab_focus()

	code_ed.text_changed.connect(func(t: String) -> void:
		var clean := t.strip_edges().to_upper()
		if clean == "ZEPHYR-FULL":
			status_lbl.text = "✓ Geçerli tam lisans kodu — Aktifleştirmek için Enter'a basın veya butona dokunun."
			status_lbl.add_theme_color_override("font_color", ThemeManager.COL_GREEN_BRIGHT)
		elif clean == "NO DATA" or clean == "NO_DATA":
			status_lbl.text = "ℹ Kurgusal veritabanı modu (No Data) — Onaylamak için Enter'a basın."
			status_lbl.add_theme_color_override("font_color", ThemeManager.COL_CYAN)
		elif clean.is_empty():
			status_lbl.text = "İpucu: Kodu yazıp Enter tuşuna basın veya 'LİSANSI AKTİFLEŞTİR' butonuna dokunun."
			status_lbl.add_theme_color_override("font_color", ThemeManager.COL_TEXT_DIM)
		else:
			status_lbl.text = "Yazılıyor: %s  (Geçerli kod: ZEPHYR-FULL)" % t.strip_edges()
			status_lbl.add_theme_color_override("font_color", ThemeManager.COL_TEXT_MUTED)
	)
	code_ed.text_submitted.connect(func(_t: String) -> void: apply_license.call())

	var apply_btn := Button.new()
	apply_btn.text = "LİSANSI AKTİFLEŞTİR"
	apply_btn.custom_minimum_size = Vector2(186, 44)
	ThemeManager.style_primary_button(apply_btn)
	apply_btn.pressed.connect(apply_license)
	code_hb.add_child(apply_btn)

	var helper_hb := HBoxContainer.new()
	helper_hb.add_theme_constant_override("separation", 8)
	lic_vb.add_child(helper_hb)

	status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	helper_hb.add_child(status_lbl)

	var quick_full := Button.new()
	quick_full.text = "ZEPHYR-FULL Doldur"
	quick_full.custom_minimum_size.y = 44 if ThemeManager.is_touch() else 34
	quick_full.add_theme_font_size_override("font_size", 11)
	ThemeManager.style_pill_button(quick_full, false, ThemeManager.COL_GREEN)
	quick_full.pressed.connect(func() -> void:
		AudioManager.play_ui_confirm()
		code_ed.text = "ZEPHYR-FULL"
		code_ed.caret_column = code_ed.text.length()
		code_ed.text_changed.emit(code_ed.text)
		code_ed.grab_focus()
	)
	helper_hb.add_child(quick_full)

	var quick_nodata := Button.new()
	quick_nodata.text = "No Data"
	quick_nodata.custom_minimum_size.y = 44 if ThemeManager.is_touch() else 34
	quick_nodata.add_theme_font_size_override("font_size", 11)
	ThemeManager.style_pill_button(quick_nodata, false, ThemeManager.COL_CYAN)
	quick_nodata.pressed.connect(func() -> void:
		AudioManager.play_ui_confirm()
		code_ed.text = "No Data"
		code_ed.caret_column = code_ed.text.length()
		code_ed.text_changed.emit(code_ed.text)
		code_ed.grab_focus()
	)
	helper_hb.add_child(quick_nodata)

	if not ThemeManager.is_touch():
		code_ed.call_deferred("grab_focus")

	_right_container.add_child(ThemeManager.make_section_header("DAHİL EDİLEN 18 OYNANABİLİR LİG", "350 KULÜP", ThemeManager.COL_GREEN if is_full else ThemeManager.COL_CYAN))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	_right_container.add_child(grid)

	var active_league_defs := DataGenerator.get_league_defs(GameState.license_mode)
	for i in range(active_league_defs.size()):
		var ld: Dictionary = active_league_defs[i]
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var accent := ThemeManager.COL_GREEN if is_full else ThemeManager.COL_BORDER
		var bg := ThemeManager.COL_ROW_EVEN if (i / 2) % 2 == 0 else ThemeManager.COL_ROW_ODD
		var csb := ThemeManager.make_glass_card(accent, false, true, 3, bg)
		csb.shadow_size = 0
		csb.content_margin_top = 7
		csb.content_margin_bottom = 7
		card.add_theme_stylebox_override("panel", csb)

		var lhb := HBoxContainer.new()
		lhb.add_theme_constant_override("separation", 8)
		card.add_child(lhb)
		lhb.add_child(ThemeManager.make_mono_label("%02d" % (i + 1), 12, accent.lightened(0.25)))
		var lbl := Label.new()
		var lname: String = str(ld["name"])
		lbl.text = "%s (%s • %d Kulüp • K%d)" % [lname, str(ld["country"]), int(ld["clubs"]), int(ld["tier"])]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 12)
		lhb.add_child(lbl)
		grid.add_child(card)


func _show_settings_panel() -> void:
	_set_active_nav("settings")
	_clear_right()
	_open_subscreen_stage()
	_right_container.add_child(ThemeManager.make_section_header("AYARLAR, YEDEKLEME & HARİCİ KADRO PAKETİ", "SİSTEM", ThemeManager.COL_CYAN_BRIGHT))

	var toggles_hb := HBoxContainer.new()
	toggles_hb.add_theme_constant_override("separation", 10)
	_right_container.add_child(toggles_hb)

	var btn_3d := Button.new()
	btn_3d.text = "Grafik Modu: 3D (Açık)" if GameState.render_3d_enabled else "Grafik Modu: 2D Mod (Güvenli)"
	btn_3d.custom_minimum_size.y = 44
	btn_3d.focus_mode = Control.FOCUS_NONE
	ThemeManager.style_pill_button(btn_3d, GameState.render_3d_enabled, ThemeManager.COL_CYAN_BRIGHT)
	btn_3d.pressed.connect(func() -> void:
		AudioManager.play_ui_confirm()
		GameState.render_3d_enabled = not GameState.render_3d_enabled
		GameState.save_global_settings()
		_update_top_controls()
		call_deferred("_show_settings_panel")
	)
	toggles_hb.add_child(btn_3d)

	var btn_mute := Button.new()
	btn_mute.text = "Ses: KAPALI 🔇" if AudioManager.muted else "Ses: AÇIK 🔊"
	btn_mute.custom_minimum_size.y = 44
	btn_mute.focus_mode = Control.FOCUS_NONE
	ThemeManager.style_pill_button(btn_mute, not AudioManager.muted, ThemeManager.COL_GREEN)
	btn_mute.pressed.connect(func() -> void:
		AudioManager.set_muted(not AudioManager.muted)
		GameState.save_global_settings()
		_update_top_controls()
		call_deferred("_show_settings_panel")
	)
	toggles_hb.add_child(btn_mute)

	# Save Export / Import (JSON & ZM27:...)
	_right_container.add_child(ThemeManager.make_section_header("KAYIT DIŞA / İÇE AKTAR (JSON VEYA ZM27:...)", "YEDEKLEME", ThemeManager.COL_CYAN))
	var io_text := TextEdit.new()
	io_text.custom_minimum_size.y = 96
	io_text.placeholder_text = "ZM27:... kodunu veya JSON yedeğini buraya yapıştırın..."
	_right_container.add_child(io_text)

	var io_btns := HBoxContainer.new()
	io_btns.add_theme_constant_override("separation", 8)
	_right_container.add_child(io_btns)

	var b_exp_zm := Button.new()
	b_exp_zm.text = "ZM27: Kodu Oluştur"
	b_exp_zm.custom_minimum_size.y = 44
	b_exp_zm.focus_mode = Control.FOCUS_NONE
	ThemeManager.attach_button_fx(b_exp_zm)
	b_exp_zm.pressed.connect(func() -> void:
		AudioManager.play_ui_confirm()
		io_text.text = GameState.export_save_zm27_code()
		ThemeManager.show_toast("ZM27: metin yedek kodu oluşturuldu!", "info")
	)
	io_btns.add_child(b_exp_zm)

	var b_exp_json := Button.new()
	b_exp_json.text = "JSON Dışa Aktar"
	b_exp_json.custom_minimum_size.y = 44
	b_exp_json.focus_mode = Control.FOCUS_NONE
	ThemeManager.attach_button_fx(b_exp_json)
	b_exp_json.pressed.connect(func() -> void:
		AudioManager.play_ui_confirm()
		io_text.text = GameState.export_save_json()
		ThemeManager.show_toast("JSON kaydı oluşturuldu!", "info")
	)
	io_btns.add_child(b_exp_json)

	var b_imp := Button.new()
	b_imp.text = "Kayıt İçe Aktar & Yükle"
	b_imp.custom_minimum_size.y = 44
	ThemeManager.style_primary_button(b_imp)
	b_imp.pressed.connect(func() -> void:
		AudioManager.play_ui_confirm()
		if GameState.import_save_string(io_text.text):
			_goto_scene("res://scenes/career_hub.tscn")
	)
	io_btns.add_child(b_imp)

	# External JSON Squad Pack Import
	_right_container.add_child(ThemeManager.make_section_header("HARİCİ JSON KADRO PAKETİ YÜKLE", "MODDING", ThemeManager.COL_AMBER))
	var pack_ed := TextEdit.new()
	pack_ed.custom_minimum_size.y = 78
	pack_ed.placeholder_text = "{\"clubs\": {\"c_001\": {\"name\": \"Özel Kulüp SK\"}}, \"players\": {\"p_00001\": {\"name\": \"Özel Yıldız\", \"ovr\": 86}}}"
	_right_container.add_child(pack_ed)

	var b_pack := Button.new()
	b_pack.text = "JSON KADRO PAKETİNİ UYGULA"
	b_pack.custom_minimum_size.y = 44
	b_pack.focus_mode = Control.FOCUS_NONE
	ThemeManager.attach_button_fx(b_pack)
	b_pack.pressed.connect(func() -> void:
		AudioManager.play_ui_confirm()
		GameState.import_external_squad_pack(pack_ed.text)
	)
	_right_container.add_child(b_pack)
