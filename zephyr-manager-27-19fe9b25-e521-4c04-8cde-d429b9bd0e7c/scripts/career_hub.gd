extends Control

## ZEPHYR MANAGER 27 — AAA Career Command Hub (Native C++ Console Aesthetic)
## 7 Management Modules: Overview, 3D/2D Tactics & Drag-and-Drop Squad, 18-League Standings & Cups,
## Transfer Market & FFP, Youth Academy & Finances, Training & Medical, Manager Studio & Board.

var _active_tab: int = 0
var _content_card: PanelContainer
var _stage_scroll: ScrollContainer
var _content_vbox: VBoxContainer
var _header_club_box: HBoxContainer
var _header_club_name: Label
var _header_season_sub: Label
var _header_budget_lbl: Label
var _nav_buttons: Array = []
var _guide_modal: GuideModal
var _modal_layer: CanvasLayer
var _rebuild_queued := false

# Tactics tab state
var _selected_swap_pid: String = ""
var _tactical_pitch: TacticalPitchView
var _tactics_right_tab: int = 0 # 0=Talimatlar, 1=Duran Toplar, 2=Yedekler
var _tactics_mode_3d: bool = true

# Standings tab state
var _view_league_id: String = ""

# Transfer tab state
var _tf_search: String = ""
var _tf_pos: String = "HEPSİ"
var _tf_free_only: bool = false


func _ready() -> void:
	theme = ThemeManager.app_theme
	AudioManager.play_menu_music()
	_tactics_mode_3d = GameState.render_3d_enabled and not GameState.webgl_fallback_2d
	if not GameState.career_active:
		GameState.start_new_career("c_001", ["tr_1", "tr_2", "en_1", "es_1", "it_1", "de_1"], "Teknik Direktör", "Taktik Dehası")
	_view_league_id = str(GameState.get_player_club().get("league_id", "tr_1"))
	GameState.state_changed.connect(_on_state_changed)
	_build_shell()
	_guide_modal = GuideModal.new()
	add_child(_guide_modal)
	_switch_tab(0)


func _exit_tree() -> void:
	if GameState.state_changed.is_connected(_on_state_changed):
		GameState.state_changed.disconnect(_on_state_changed)


func _on_state_changed() -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	_refresh_header()
	_queue_tab_render()


func _queue_tab_render() -> void:
	if _rebuild_queued:
		return
	_rebuild_queued = true
	call_deferred("_flush_tab_render")


func _flush_tab_render() -> void:
	_rebuild_queued = false
	if not is_inside_tree() or is_queued_for_deletion():
		return
	_render_active_tab()


func _goto_scene(path: String) -> void:
	call_deferred("_do_goto_scene", path)


func _do_goto_scene(path: String) -> void:
	if is_inside_tree():
		get_tree().change_scene_to_file(path)


func _make_soft_card(bg: Color = Color(0.043, 0.086, 0.140, 0.78), border: Color = Color(0.45, 0.78, 0.95, 0.13), radius: int = 10, pad_x: int = 16, pad_y: int = 14) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1 if border.a > 0.01 else 0)
	sb.set_corner_radius_all(radius)
	sb.corner_detail = 4
	sb.anti_aliasing = true
	sb.shadow_color = Color(0.0, 0.012, 0.032, 0.36)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 4)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


func _style_header_btn(btn: Button, min_w: int = 0) -> void:
	var norm := StyleBoxFlat.new()
	norm.bg_color = Color(0.075, 0.130, 0.195, 0.72)
	norm.border_color = Color(0.45, 0.76, 0.92, 0.16)
	norm.set_border_width_all(1)
	norm.set_corner_radius_all(7)
	norm.corner_detail = 3
	norm.content_margin_left = 12
	norm.content_margin_right = 12
	norm.content_margin_top = 6
	norm.content_margin_bottom = 6

	var hov := norm.duplicate()
	hov.bg_color = Color(0.110, 0.195, 0.285, 0.92)
	hov.border_color = Color(0.133, 0.827, 0.933, 0.55)

	var prs := norm.duplicate()
	prs.bg_color = Color(0.055, 0.175, 0.255, 0.98)
	prs.border_color = ThemeManager.COL_CYAN

	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", prs)
	btn.add_theme_font_override("font", ThemeManager.font_bold)
	btn.add_theme_font_size_override("font_size", 12)
	btn.add_theme_color_override("font_color", Color("#e2eef8"))
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.custom_minimum_size = Vector2(min_w, 44)
	btn.focus_mode = Control.FOCUS_NONE
	ThemeManager.attach_button_fx(btn)


func _style_nav_item(btn: Button, active: bool) -> void:
	var norm := StyleBoxFlat.new()
	norm.set_border_width_all(0)
	norm.set_corner_radius_all(0)
	norm.corner_radius_top_right = 6
	norm.corner_radius_bottom_right = 6
	norm.content_margin_left = 18
	norm.content_margin_right = 14
	norm.content_margin_top = 10
	norm.content_margin_bottom = 10

	var hov := norm.duplicate()
	hov.bg_color = Color(0.133, 0.827, 0.933, 0.11)
	hov.border_width_left = 3
	hov.border_color = ThemeManager.COL_CYAN
	hov.content_margin_left = 15

	if active:
		norm.bg_color = Color(0.133, 0.827, 0.933, 0.19)
		norm.border_width_left = 4
		norm.border_color = ThemeManager.COL_CYAN
		norm.content_margin_left = 14
		hov.bg_color = Color(0.133, 0.827, 0.933, 0.24)
		hov.border_width_left = 4
		hov.content_margin_left = 14
		btn.add_theme_font_override("font", ThemeManager.font_bold)
		btn.add_theme_color_override("font_color", Color.WHITE)
		btn.add_theme_color_override("font_hover_color", Color.WHITE)
	else:
		norm.bg_color = Color(0.0, 0.0, 0.0, 0.0)
		btn.add_theme_font_override("font", ThemeManager.font_regular)
		btn.add_theme_color_override("font_color", Color("#b8ccdf"))
		btn.add_theme_color_override("font_hover_color", Color.WHITE)

	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", hov)
	btn.add_theme_font_size_override("font_size", 14)
	btn.focus_mode = Control.FOCUS_NONE


func _style_hero_cta(btn: Button) -> void:
	var norm := StyleBoxFlat.new()
	norm.bg_color = Color("#38e8ff")
	norm.border_color = Color(0.75, 0.98, 1.0, 0.65)
	norm.set_border_width_all(1)
	norm.set_corner_radius_all(10)
	norm.corner_detail = 4
	norm.shadow_color = Color(0.133, 0.827, 0.933, 0.42)
	norm.shadow_size = 16
	norm.shadow_offset = Vector2(0, 3)
	norm.content_margin_left = 20
	norm.content_margin_right = 20
	norm.content_margin_top = 12
	norm.content_margin_bottom = 12

	var hov := norm.duplicate()
	hov.bg_color = Color("#6bf0ff")
	hov.shadow_color = Color(0.22, 0.92, 1.0, 0.58)
	hov.shadow_size = 20

	var prs := norm.duplicate()
	prs.bg_color = Color("#22d3ee")
	prs.shadow_size = 6

	btn.add_theme_stylebox_override("normal", norm)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", prs)
	btn.add_theme_font_override("font", ThemeManager.font_bold)
	btn.add_theme_font_size_override("font_size", 15)
	btn.add_theme_color_override("font_color", Color("#051524"))
	btn.add_theme_color_override("font_hover_color", Color("#030e19"))
	btn.add_theme_color_override("font_pressed_color", Color("#051524"))
	btn.custom_minimum_size = Vector2(214, 52)
	btn.focus_mode = Control.FOCUS_NONE
	ThemeManager.attach_button_fx(btn)


func _build_shell() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#060e18")
	add_child(bg)

	var atmo := StadiumAtmosphere.new()
	atmo.cinematic_mode = true
	atmo.intensity = 0.72
	if ResourceLoader.exists("res://assets/bg_stadium.jpg"):
		atmo.bg_texture = load("res://assets/bg_stadium.jpg")
	add_child(atmo)

	# Soft petrol atmospheric tint so glass cards pop cleanly
	var tint := ColorRect.new()
	tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tint.color = Color(0.024, 0.055, 0.095, 0.56)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tint)

	var root_vb := VBoxContainer.new()
	root_vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_vb.add_theme_constant_override("separation", 0)
	add_child(root_vb)

	# 1. SLIM & CLEAR TOP BAR
	var hdr_card := PanelContainer.new()
	hdr_card.custom_minimum_size.y = 56
	var hdr_sb := StyleBoxFlat.new()
	hdr_sb.bg_color = Color(0.032, 0.064, 0.106, 0.90)
	hdr_sb.border_color = Color(0.45, 0.78, 0.95, 0.14)
	hdr_sb.set_border_width_all(0)
	hdr_sb.border_width_bottom = 1
	hdr_sb.content_margin_left = 18
	hdr_sb.content_margin_right = 18
	hdr_sb.content_margin_top = 6
	hdr_sb.content_margin_bottom = 6
	hdr_card.add_theme_stylebox_override("panel", hdr_sb)
	root_vb.add_child(hdr_card)

	var hdr_hb := HBoxContainer.new()
	hdr_hb.add_theme_constant_override("separation", 12)
	hdr_card.add_child(hdr_hb)

	# Brand Lockup
	var brand_hb := HBoxContainer.new()
	brand_hb.add_theme_constant_override("separation", 8)
	brand_hb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hdr_hb.add_child(brand_hb)
	if ResourceLoader.exists("res://assets/game_logo.jpg"):
		var glogo := ThemeManager.make_blended_logo("res://assets/game_logo.jpg", Vector2(32, 32), true, 0.14)
		brand_hb.add_child(glogo)
	var brand_vb := VBoxContainer.new()
	brand_vb.add_theme_constant_override("separation", -2)
	brand_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	brand_hb.add_child(brand_vb)
	var br_top := Label.new()
	br_top.text = "ZEPHYR"
	br_top.add_theme_font_override("font", ThemeManager.font_bold)
	br_top.add_theme_font_size_override("font_size", 15)
	br_top.add_theme_color_override("font_color", Color.WHITE)
	brand_vb.add_child(br_top)
	var br_sub := Label.new()
	br_sub.text = "MANAGER 27"
	br_sub.add_theme_font_override("font", ThemeManager.font_regular)
	br_sub.add_theme_font_size_override("font_size", 9)
	br_sub.add_theme_color_override("font_color", Color("#7c96b0"))
	brand_vb.add_child(br_sub)

	# Subtle vertical divider
	var vdiv := ColorRect.new()
	vdiv.custom_minimum_size = Vector2(1, 30)
	vdiv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vdiv.color = Color(0.55, 0.78, 0.92, 0.16)
	vdiv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hdr_hb.add_child(vdiv)

	# Club Crest + Name + Season/Week/Target
	_header_club_box = HBoxContainer.new()
	_header_club_box.add_theme_constant_override("separation", 8)
	_header_club_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hdr_hb.add_child(_header_club_box)

	var club_txt_vb := VBoxContainer.new()
	club_txt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	club_txt_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	club_txt_vb.add_theme_constant_override("separation", 1)
	hdr_hb.add_child(club_txt_vb)

	_header_club_name = Label.new()
	_header_club_name.add_theme_font_override("font", ThemeManager.font_bold)
	_header_club_name.add_theme_font_size_override("font_size", 16)
	_header_club_name.add_theme_color_override("font_color", Color.WHITE)
	club_txt_vb.add_child(_header_club_name)

	_header_season_sub = Label.new()
	_header_season_sub.add_theme_font_override("font", ThemeManager.font_regular)
	_header_season_sub.add_theme_font_size_override("font_size", 12)
	_header_season_sub.add_theme_color_override("font_color", Color("#94a3b8"))
	club_txt_vb.add_child(_header_season_sub)

	# Right Controls: Clean Budget Pill + Kaydet + [F] + Ana Menü (NO duplicate MAÇA GİT)
	var bud_pill := PanelContainer.new()
	bud_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bud_pill.custom_minimum_size.y = 40
	var bud_sb := StyleBoxFlat.new()
	bud_sb.bg_color = Color(0.068, 0.125, 0.188, 0.76)
	bud_sb.border_color = Color(0.45, 0.78, 0.95, 0.16)
	bud_sb.set_border_width_all(1)
	bud_sb.set_corner_radius_all(7)
	bud_sb.corner_detail = 3
	bud_sb.content_margin_left = 14
	bud_sb.content_margin_right = 14
	bud_sb.content_margin_top = 6
	bud_sb.content_margin_bottom = 6
	bud_pill.add_theme_stylebox_override("panel", bud_sb)
	hdr_hb.add_child(bud_pill)

	var bud_hb := HBoxContainer.new()
	bud_hb.add_theme_constant_override("separation", 6)
	bud_pill.add_child(bud_hb)
	var bud_cap := Label.new()
	bud_cap.text = "BÜTÇE:"
	bud_cap.add_theme_font_override("font", ThemeManager.font_regular)
	bud_cap.add_theme_font_size_override("font_size", 11)
	bud_cap.add_theme_color_override("font_color", Color("#94a3b8"))
	bud_hb.add_child(bud_cap)
	_header_budget_lbl = ThemeManager.make_mono_label("", 13, ThemeManager.COL_CYAN_BRIGHT)
	bud_hb.add_child(_header_budget_lbl)

	var b_save := Button.new()
	b_save.text = "💾  Kaydet"
	_style_header_btn(b_save, 102)
	b_save.pressed.connect(func() -> void: GameState.save_to_slot(1))
	hdr_hb.add_child(b_save)

	var b_guide := Button.new()
	b_guide.text = "[F]"
	b_guide.tooltip_text = "Oyun Kılavuzu (F)"
	_style_header_btn(b_guide, 48)
	b_guide.pressed.connect(func() -> void: _guide_modal.open_guide())
	hdr_hb.add_child(b_guide)

	var b_menu := Button.new()
	b_menu.text = "☰  Ana Menü"
	_style_header_btn(b_menu, 114)
	b_menu.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		_goto_scene("res://scenes/main_menu.tscn")
	)
	hdr_hb.add_child(b_menu)

	# 2. BODY SPLIT: Frameless Left Navigation Rail + Right Stage
	var body_hb := HBoxContainer.new()
	body_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hb.add_theme_constant_override("separation", 0)
	root_vb.add_child(body_hb)

	var nav_card := PanelContainer.new()
	nav_card.custom_minimum_size.x = 214
	nav_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var nsb := StyleBoxFlat.new()
	nsb.bg_color = Color(0.028, 0.056, 0.094, 0.86)
	nsb.border_color = Color(0.45, 0.78, 0.95, 0.12)
	nsb.set_border_width_all(0)
	nsb.border_width_right = 1
	nsb.content_margin_left = 0
	nsb.content_margin_right = 10
	nsb.content_margin_top = 18
	nsb.content_margin_bottom = 16
	nav_card.add_theme_stylebox_override("panel", nsb)
	body_hb.add_child(nav_card)

	var nav_vb := VBoxContainer.new()
	nav_vb.add_theme_constant_override("separation", 4)
	nav_card.add_child(nav_vb)

	var nav_hdr_m := MarginContainer.new()
	nav_hdr_m.add_theme_constant_override("margin_left", 18)
	nav_hdr_m.add_theme_constant_override("margin_bottom", 8)
	nav_vb.add_child(nav_hdr_m)
	var nav_hdr := Label.new()
	nav_hdr.text = "YÖNETİM"
	nav_hdr.add_theme_font_override("font", ThemeManager.font_bold)
	nav_hdr.add_theme_font_size_override("font_size", 11)
	nav_hdr.add_theme_color_override("font_color", Color("#64748b"))
	nav_hdr_m.add_child(nav_hdr)

	var tabs := [
		"🏠   Genel Bakış",
		"📋   Taktik & Kadro",
		"🏆   Puan & Kupalar",
		"💼   Transferler",
		"🏗   Altyapı & Tesis",
		"🏥   İdman & Sağlık",
		"👔   Menajer & Kurul",
	]
	for i in range(tabs.size()):
		var btn := Button.new()
		btn.text = tabs[i]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size.y = 46
		btn.focus_mode = Control.FOCUS_NONE
		_style_nav_item(btn, i == 0)
		ThemeManager.attach_button_fx(btn)
		var tab_i: int = i
		btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click")
			_switch_tab(tab_i)
		)
		nav_vb.add_child(btn)
		_nav_buttons.append(btn)

	# Right Content Stage (frameless for Tab 0, subtle translucent card for Tabs 1..6)
	_content_card = PanelContainer.new()
	_content_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hb.add_child(_content_card)

	_stage_scroll = ScrollContainer.new()
	_stage_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_stage_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_content_card.add_child(_stage_scroll)

	_content_vbox = VBoxContainer.new()
	_content_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content_vbox.add_theme_constant_override("separation", 10)
	_stage_scroll.add_child(_content_vbox)

	_refresh_header()


func _refresh_header() -> void:
	if _header_club_box == null or not is_inside_tree():
		return
	for c in _header_club_box.get_children():
		c.queue_free()
	var club: Dictionary = GameState.get_player_club()
	if club.is_empty():
		return
	var crest := ThemeManager.make_crest(Color("#" + str(club["primary"])), Color("#" + str(club["secondary"])), str(club["short"]), 38)
	_header_club_box.add_child(crest)
	_header_club_name.text = str(club["name"])
	_header_season_sub.text = "Sezon %d  ·  Hafta %02d/%02d  ·  Hedef: İlk %d" % [GameState.season, GameState.week, GameState.max_weeks, GameState.board_target_rank]
	_header_budget_lbl.text = ThemeManager.format_money(int(club["budget"]))


func _switch_tab(idx: int) -> void:
	_active_tab = idx
	for i in range(_nav_buttons.size()):
		var b: Button = _nav_buttons[i]
		_style_nav_item(b, i == idx)
	if _content_card != null:
		var stage_sb := StyleBoxFlat.new()
		stage_sb.set_border_width_all(0)
		stage_sb.set_corner_radius_all(0)
		if idx == 0:
			stage_sb.bg_color = Color(0.0, 0.0, 0.0, 0.0)
			stage_sb.content_margin_left = 18
			stage_sb.content_margin_right = 18
			stage_sb.content_margin_top = 12
			stage_sb.content_margin_bottom = 12
		else:
			stage_sb.bg_color = Color(0.024, 0.052, 0.086, 0.86)
			stage_sb.content_margin_left = 18
			stage_sb.content_margin_right = 18
			stage_sb.content_margin_top = 14
			stage_sb.content_margin_bottom = 14
		_content_card.add_theme_stylebox_override("panel", stage_sb)
	if _stage_scroll != null:
		_stage_scroll.scroll_vertical = 0
	_render_active_tab()


func _render_active_tab() -> void:
	if not is_inside_tree() or _content_vbox == null:
		return
	for c in _content_vbox.get_children():
		c.queue_free()
	_tactical_pitch = null
	match _active_tab:
		0: _build_overview_tab()
		1: _build_tactics_tab()
		2: _build_standings_tab()
		3: _build_transfers_tab()
		4: _build_youth_facilities_tab()
		5: _build_training_medical_tab()
		6: _build_manager_board_tab()


func _on_go_to_match() -> void:
	if not is_inside_tree():
		return
	AudioManager.play_sfx("whistle")
	if GameState.prepare_next_match():
		_goto_scene("res://scenes/match_screen.tscn")
	else:
		ThemeManager.show_toast("Bu hafta oynanacak maç bulunamadı, yeni sezon hazırlanıyor!", "info")


# ==============================================================================
# TAB 0: OVERVIEW — SINGLE-VIEWPORT COMMAND CENTER
# ==============================================================================
func _get_club_recent_form(club_id: String, max_n: int = 5) -> Array:
	var results: Array = []
	var lid: String = str(GameState.clubs.get(club_id, {}).get("league_id", ""))
	var rounds: Array = GameState.fixtures.get(lid, [])
	for r_matches in rounds:
		for m in r_matches:
			if not bool(m.get("played", false)):
				continue
			var h: String = str(m["home"])
			var a: String = str(m["away"])
			if h != club_id and a != club_id:
				continue
			var hg := int(m["hg"])
			var ag := int(m["ag"])
			var my_g := hg if h == club_id else ag
			var opp_g := ag if h == club_id else hg
			if my_g > opp_g:
				results.append("G")
			elif my_g == opp_g:
				results.append("B")
			else:
				results.append("M")
	if results.size() > max_n:
		return results.slice(results.size() - max_n)
	return results


func _make_form_strip(form_arr: Array) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 5)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var total := 5
	for i in range(total):
		if i < form_arr.size():
			var code: String = str(form_arr[i])
			var col := ThemeManager.COL_GREEN if code == "G" else (ThemeManager.COL_AMBER if code == "B" else ThemeManager.COL_RED)
			var badge := PanelContainer.new()
			badge.custom_minimum_size = Vector2(20, 20)
			badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(col.r, col.g, col.b, 0.24)
			sb.border_color = Color(col.r, col.g, col.b, 0.72)
			sb.set_border_width_all(1)
			sb.set_corner_radius_all(10)
			sb.content_margin_left = 0
			sb.content_margin_right = 0
			sb.content_margin_top = 0
			sb.content_margin_bottom = 0
			badge.add_theme_stylebox_override("panel", sb)
			var l := Label.new()
			l.text = code
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			l.add_theme_font_override("font", ThemeManager.font_bold)
			l.add_theme_font_size_override("font_size", 10)
			l.add_theme_color_override("font_color", col.lightened(0.28))
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			badge.add_child(l)
			hb.add_child(badge)
		else:
			var dot := PanelContainer.new()
			dot.custom_minimum_size = Vector2(9, 9)
			dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var dsb := StyleBoxFlat.new()
			dsb.bg_color = Color(0.55, 0.74, 0.88, 0.34) if i < 2 else Color(0.40, 0.54, 0.66, 0.22)
			dsb.set_corner_radius_all(5)
			dot.add_theme_stylebox_override("panel", dsb)
			hb.add_child(dot)
	return hb


func _build_overview_tab() -> void:
	var club: Dictionary = GameState.get_player_club()
	var fx := GameState.get_next_player_fixture()

	# ------------------------------------------------------------------
	# 1. HERO "SIRADAKİ MAÇ" CARD (Center-Top)
	# ------------------------------------------------------------------
	var hero_wrap := PanelContainer.new()
	hero_wrap.custom_minimum_size.y = 142
	hero_wrap.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var hero_sb := _make_soft_card(Color(0.043, 0.090, 0.148, 0.88), Color(0.45, 0.80, 0.96, 0.20), 12, 0, 0)
	hero_sb.shadow_size = 14
	hero_wrap.add_theme_stylebox_override("panel", hero_sb)
	_content_vbox.add_child(hero_wrap)

	var hero_stack := Control.new()
	hero_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hero_stack.custom_minimum_size.y = 142
	hero_wrap.add_child(hero_stack)

	var hero_bg := _HeroBackdrop.new()
	hero_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if ResourceLoader.exists("res://assets/bg_stadium.jpg"):
		hero_bg.bg_tex = load("res://assets/bg_stadium.jpg")
	hero_stack.add_child(hero_bg)

	var hero_pad := MarginContainer.new()
	hero_pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hero_pad.add_theme_constant_override("margin_left", 22)
	hero_pad.add_theme_constant_override("margin_right", 22)
	hero_pad.add_theme_constant_override("margin_top", 12)
	hero_pad.add_theme_constant_override("margin_bottom", 12)
	hero_stack.add_child(hero_pad)

	var fx_hb := HBoxContainer.new()
	fx_hb.add_theme_constant_override("separation", 16)
	hero_pad.add_child(fx_hb)

	var fx_vb := VBoxContainer.new()
	fx_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fx_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fx_vb.add_theme_constant_override("separation", 10)
	fx_hb.add_child(fx_vb)

	if not fx.is_empty():
		var hc: Dictionary = GameState.clubs[fx["home"]]
		var ac: Dictionary = GameState.clubs[fx["away"]]

		var meta_vb := VBoxContainer.new()
		meta_vb.add_theme_constant_override("separation", 2)
		fx_vb.add_child(meta_vb)

		var k_lbl := Label.new()
		k_lbl.text = "SIRADAKİ MAÇ"
		k_lbl.add_theme_font_override("font", ThemeManager.font_bold)
		k_lbl.add_theme_font_size_override("font_size", 12)
		k_lbl.add_theme_color_override("font_color", ThemeManager.COL_CYAN)
		meta_vb.add_child(k_lbl)

		var sub_lbl := Label.new()
		sub_lbl.text = "%s  ·  HAFTA %d  ·  %s  ·  %s" % [
			str(fx["comp"]).to_upper(),
			GameState.week,
			str(hc["stadium"]).to_upper(),
			str(GameState.tactics.get("formation", "4-2-3-1"))
		]
		sub_lbl.add_theme_font_override("font", ThemeManager.font_regular)
		sub_lbl.add_theme_font_size_override("font_size", 11)
		sub_lbl.add_theme_color_override("font_color", Color("#a2b8ce"))
		meta_vb.add_child(sub_lbl)

		var vs_hb := HBoxContainer.new()
		vs_hb.add_theme_constant_override("separation", 14)
		fx_vb.add_child(vs_hb)

		# Home side
		vs_hb.add_child(ThemeManager.make_crest(Color("#" + str(hc["primary"])), Color("#" + str(hc["secondary"])), str(hc["short"]), 52))
		var h_vb := VBoxContainer.new()
		h_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h_vb.add_theme_constant_override("separation", 5)
		vs_hb.add_child(h_vb)
		var h_name := Label.new()
		h_name.text = str(hc["name"]).to_upper()
		h_name.add_theme_font_override("font", ThemeManager.font_bold)
		h_name.add_theme_font_size_override("font_size", 20)
		h_name.add_theme_color_override("font_color", Color.WHITE)
		h_vb.add_child(h_name)
		h_vb.add_child(_make_form_strip(_get_club_recent_form(str(fx["home"]))))

		# VS Pill
		var vs_pill := PanelContainer.new()
		vs_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		vs_pill.custom_minimum_size = Vector2(36, 28)
		var vs_sb := StyleBoxFlat.new()
		vs_sb.bg_color = Color(0.08, 0.15, 0.23, 0.85)
		vs_sb.border_color = Color(0.45, 0.78, 0.95, 0.22)
		vs_sb.set_border_width_all(1)
		vs_sb.set_corner_radius_all(6)
		vs_sb.content_margin_left = 6
		vs_sb.content_margin_right = 6
		vs_sb.content_margin_top = 3
		vs_sb.content_margin_bottom = 3
		vs_pill.add_theme_stylebox_override("panel", vs_sb)
		var vs_l := Label.new()
		vs_l.text = "VS"
		vs_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vs_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		vs_l.add_theme_font_override("font", ThemeManager.font_bold)
		vs_l.add_theme_font_size_override("font_size", 11)
		vs_l.add_theme_color_override("font_color", Color("#cbd5e1"))
		vs_pill.add_child(vs_l)
		vs_hb.add_child(vs_pill)

		# Away side
		vs_hb.add_child(ThemeManager.make_crest(Color("#" + str(ac["primary"])), Color("#" + str(ac["secondary"])), str(ac["short"]), 52))
		var a_vb := VBoxContainer.new()
		a_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		a_vb.add_theme_constant_override("separation", 5)
		vs_hb.add_child(a_vb)
		var a_name := Label.new()
		a_name.text = str(ac["name"]).to_upper()
		a_name.add_theme_font_override("font", ThemeManager.font_bold)
		a_name.add_theme_font_size_override("font_size", 20)
		a_name.add_theme_color_override("font_color", Color.WHITE)
		a_vb.add_child(a_name)
		a_vb.add_child(_make_form_strip(_get_club_recent_form(str(fx["away"]))))
	else:
		fx_vb.add_child(ThemeManager.make_header_label("SEZON SONU HAZIRLIĞI", 20, ThemeManager.COL_CYAN))

	var play_btn := Button.new()
	play_btn.text = "MAÇ GÜNÜNE GİT  ▸"
	play_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_style_hero_cta(play_btn)
	play_btn.pressed.connect(_on_go_to_match)
	fx_hb.add_child(play_btn)

	# ------------------------------------------------------------------
	# 2. COMPACT PRESS CONFERENCE STRIP (Only when pending)
	# ------------------------------------------------------------------
	if not GameState.pending_press_event.is_empty():
		var raw_title := str(GameState.pending_press_event.get("title", "Basın Toplantısı"))
		var clean_sub := raw_title.replace("Basın Toplantısı: ", "").strip_edges()
		var pr_strip := PanelContainer.new()
		pr_strip.custom_minimum_size.y = 48
		var pr_sb := _make_soft_card(Color(0.24, 0.165, 0.052, 0.78), Color(0.96, 0.68, 0.14, 0.44), 9, 16, 6)
		pr_sb.shadow_size = 6
		pr_strip.add_theme_stylebox_override("panel", pr_sb)
		_content_vbox.add_child(pr_strip)

		var pr_hb := HBoxContainer.new()
		pr_hb.add_theme_constant_override("separation", 10)
		pr_strip.add_child(pr_hb)

		var pr_ico := Label.new()
		pr_ico.text = "▲"
		pr_ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pr_ico.add_theme_font_override("font", ThemeManager.font_bold)
		pr_ico.add_theme_font_size_override("font_size", 14)
		pr_ico.add_theme_color_override("font_color", Color("#fbbf24"))
		pr_hb.add_child(pr_ico)

		var pr_lbl := Label.new()
		pr_lbl.text = "Basın Toplantısı Bekliyor: %s" % clean_sub
		pr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pr_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pr_lbl.add_theme_font_override("font", ThemeManager.font_bold)
		pr_lbl.add_theme_font_size_override("font_size", 13)
		pr_lbl.add_theme_color_override("font_color", Color("#fde68a"))
		pr_hb.add_child(pr_lbl)

		var ans_btn := Button.new()
		ans_btn.text = "YANITLA  →"
		ans_btn.custom_minimum_size = Vector2(118, 44 if ThemeManager.is_touch() else 34)
		ans_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ans_btn.focus_mode = Control.FOCUS_NONE
		var ans_norm := StyleBoxFlat.new()
		ans_norm.bg_color = Color("#eab308")
		ans_norm.set_corner_radius_all(7)
		ans_norm.corner_detail = 3
		ans_norm.content_margin_left = 14
		ans_norm.content_margin_right = 14
		ans_norm.content_margin_top = 5
		ans_norm.content_margin_bottom = 5
		var ans_hov := ans_norm.duplicate()
		ans_hov.bg_color = Color("#facc15")
		ans_btn.add_theme_stylebox_override("normal", ans_norm)
		ans_btn.add_theme_stylebox_override("hover", ans_hov)
		ans_btn.add_theme_stylebox_override("pressed", ans_norm)
		ans_btn.add_theme_font_override("font", ThemeManager.font_bold)
		ans_btn.add_theme_font_size_override("font_size", 12)
		ans_btn.add_theme_color_override("font_color", Color("#09131f"))
		ans_btn.add_theme_color_override("font_hover_color", Color("#050c14"))
		ThemeManager.attach_button_fx(ans_btn)
		ans_btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click")
			_open_press_modal()
		)
		pr_hb.add_child(ans_btn)

	# ------------------------------------------------------------------
	# 3. BALANCED 2-COLUMN BOTTOM AREA (Single-Viewport, No Clipping)
	# ------------------------------------------------------------------
	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 14)
	_content_vbox.add_child(split)

	# LEFT COLUMN — GELEN KUTUSU (INBOX)
	var inbox_card := PanelContainer.new()
	inbox_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inbox_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inbox_card.size_flags_stretch_ratio = 1.45
	inbox_card.add_theme_stylebox_override("panel", _make_soft_card(Color(0.045, 0.090, 0.145, 0.74), Color(0.45, 0.78, 0.95, 0.14), 11, 16, 14))
	split.add_child(inbox_card)

	var in_vb := VBoxContainer.new()
	in_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	in_vb.add_theme_constant_override("separation", 10)
	inbox_card.add_child(in_vb)

	var unread_cnt := 0
	for m in GameState.inbox:
		if not bool(m.get("read", false)):
			unread_cnt += 1

	var in_hdr := HBoxContainer.new()
	in_hdr.add_theme_constant_override("separation", 8)
	in_vb.add_child(in_hdr)
	var in_title := Label.new()
	in_title.text = "GELEN KUTUSU (%d)" % GameState.inbox.size()
	in_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	in_title.add_theme_font_override("font", ThemeManager.font_bold)
	in_title.add_theme_font_size_override("font_size", 13)
	in_title.add_theme_color_override("font_color", ThemeManager.COL_CYAN)
	in_hdr.add_child(in_title)
	if unread_cnt > 0:
		var ur_lbl := Label.new()
		ur_lbl.text = "%d okunmamış" % unread_cnt
		ur_lbl.add_theme_font_override("font", ThemeManager.font_regular)
		ur_lbl.add_theme_font_size_override("font_size", 11)
		ur_lbl.add_theme_color_override("font_color", Color("#7dd3fc"))
		in_hdr.add_child(ur_lbl)

	var in_scroll := ScrollContainer.new()
	in_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	in_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	in_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	in_vb.add_child(in_scroll)

	var in_list := VBoxContainer.new()
	in_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	in_list.add_theme_constant_override("separation", 8)
	in_scroll.add_child(in_list)

	if GameState.inbox.is_empty():
		var empty_l := Label.new()
		empty_l.text = "Gelen kutunuzda henüz mesaj yok."
		empty_l.add_theme_font_size_override("font_size", 13)
		empty_l.add_theme_color_override("font_color", ThemeManager.COL_TEXT_MUTED)
		in_list.add_child(empty_l)
	else:
		for i in range(mini(10, GameState.inbox.size())):
			var msg: Dictionary = GameState.inbox[i]
			var is_unread := not bool(msg.get("read", false))
			var cat_s := str(msg.get("category", "Genel"))

			var row_btn := Button.new()
			row_btn.custom_minimum_size.y = 64
			row_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row_btn.focus_mode = Control.FOCUS_NONE
			var r_norm := StyleBoxFlat.new()
			r_norm.bg_color = Color(0.078, 0.138, 0.208, 0.68) if is_unread else Color(0.052, 0.098, 0.155, 0.45)
			r_norm.border_color = Color(0.45, 0.78, 0.95, 0.12)
			r_norm.set_border_width_all(1)
			r_norm.set_corner_radius_all(8)
			r_norm.corner_detail = 3
			var r_hov := r_norm.duplicate()
			r_hov.bg_color = Color(0.105, 0.185, 0.275, 0.86)
			r_hov.border_color = Color(0.133, 0.827, 0.933, 0.42)
			row_btn.add_theme_stylebox_override("normal", r_norm)
			row_btn.add_theme_stylebox_override("hover", r_hov)
			row_btn.add_theme_stylebox_override("pressed", r_hov)
			var msg_ref: Dictionary = msg
			row_btn.pressed.connect(func() -> void:
				AudioManager.play_sfx("ui_click")
				msg_ref["read"] = true
				_open_inbox_modal(msg_ref)
				_queue_tab_render()
			)
			in_list.add_child(row_btn)

			var r_pad := MarginContainer.new()
			r_pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			r_pad.add_theme_constant_override("margin_left", 14)
			r_pad.add_theme_constant_override("margin_right", 14)
			r_pad.add_theme_constant_override("margin_top", 10)
			r_pad.add_theme_constant_override("margin_bottom", 10)
			r_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row_btn.add_child(r_pad)

			var r_hb := HBoxContainer.new()
			r_hb.add_theme_constant_override("separation", 12)
			r_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			r_pad.add_child(r_hb)

			# Unread cyan dot
			var dot := PanelContainer.new()
			dot.custom_minimum_size = Vector2(9, 9)
			dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var dsb := StyleBoxFlat.new()
			dsb.bg_color = ThemeManager.COL_CYAN if is_unread else Color(0.35, 0.48, 0.60, 0.25)
			dsb.set_corner_radius_all(5)
			dot.add_theme_stylebox_override("panel", dsb)
			r_hb.add_child(dot)

			# Title + 1-line body preview
			var txt_vb := VBoxContainer.new()
			txt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			txt_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			txt_vb.add_theme_constant_override("separation", 2)
			txt_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			r_hb.add_child(txt_vb)

			var mt := Label.new()
			mt.text = str(msg["title"])
			mt.add_theme_font_override("font", ThemeManager.font_bold)
			mt.add_theme_font_size_override("font_size", 14)
			mt.add_theme_color_override("font_color", Color.WHITE if is_unread else Color("#cbd5e1"))
			mt.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			mt.mouse_filter = Control.MOUSE_FILTER_IGNORE
			txt_vb.add_child(mt)

			var raw_body := str(msg["body"]).strip_edges()
			var preview_body := raw_body if raw_body.length() <= 58 else raw_body.substr(0, 58).strip_edges() + "..."
			var mb := Label.new()
			mb.text = preview_body
			mb.add_theme_font_override("font", ThemeManager.font_regular)
			mb.add_theme_font_size_override("font_size", 12)
			mb.add_theme_color_override("font_color", Color("#94a3b8"))
			mb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			txt_vb.add_child(mb)

			# Right category + week tag
			var tag_vb := VBoxContainer.new()
			tag_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			tag_vb.alignment = BoxContainer.ALIGNMENT_CENTER
			tag_vb.add_theme_constant_override("separation", 3)
			tag_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			r_hb.add_child(tag_vb)

			var cat_pill := PanelContainer.new()
			cat_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var csb := StyleBoxFlat.new()
			csb.bg_color = Color(0.14, 0.22, 0.32, 0.72)
			csb.set_corner_radius_all(4)
			csb.content_margin_left = 8
			csb.content_margin_right = 8
			csb.content_margin_top = 2
			csb.content_margin_bottom = 2
			cat_pill.add_theme_stylebox_override("panel", csb)
			var cl := Label.new()
			cl.text = cat_s.to_upper()
			cl.add_theme_font_override("font", ThemeManager.font_bold)
			cl.add_theme_font_size_override("font_size", 10)
			cl.add_theme_color_override("font_color", Color("#cbd5e1"))
			cl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cat_pill.add_child(cl)
			tag_vb.add_child(cat_pill)

			var wk_l := Label.new()
			wk_l.text = "H%02d" % int(msg.get("week", GameState.week))
			wk_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			wk_l.add_theme_font_override("font", ThemeManager.font_mono)
			wk_l.add_theme_font_size_override("font_size", 10)
			wk_l.add_theme_color_override("font_color", Color("#64748b"))
			wk_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tag_vb.add_child(wk_l)

	# RIGHT COLUMN — KULÜP NABZI & MİNİ PUAN DURUMU
	var pulse_card := PanelContainer.new()
	pulse_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pulse_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pulse_card.size_flags_stretch_ratio = 1.0
	pulse_card.custom_minimum_size.x = 340
	pulse_card.add_theme_stylebox_override("panel", _make_soft_card(Color(0.045, 0.090, 0.145, 0.74), Color(0.45, 0.78, 0.95, 0.14), 11, 16, 12))
	split.add_child(pulse_card)

	var p_vb := VBoxContainer.new()
	p_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p_vb.add_theme_constant_override("separation", 6)
	pulse_card.add_child(p_vb)

	var p_title := Label.new()
	p_title.text = "KULÜP NABZI"
	p_title.add_theme_font_override("font", ThemeManager.font_bold)
	p_title.add_theme_font_size_override("font_size", 13)
	p_title.add_theme_color_override("font_color", ThemeManager.COL_CYAN)
	p_vb.add_child(p_title)

	# Manager Avatar + Name + Squad Avg Condition/Morale
	var sq_ids: Array = club.get("squad", [])
	var avg_fit := 100.0
	var avg_mor := 78.0
	if sq_ids.size() > 0:
		var sum_f := 0.0
		var sum_m := 0.0
		var cnt := 0
		for pid in sq_ids:
			if GameState.players.has(pid):
				sum_f += float(GameState.players[pid].get("fitness", 100.0))
				sum_m += float(GameState.players[pid].get("morale", 78.0))
				cnt += 1
		if cnt > 0:
			avg_fit = sum_f / float(cnt)
			avg_mor = sum_m / float(cnt)

	var mgr_hb := HBoxContainer.new()
	mgr_hb.add_theme_constant_override("separation", 10)
	p_vb.add_child(mgr_hb)

	var av := PanelContainer.new()
	av.custom_minimum_size = Vector2(34, 34)
	av.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var av_sb := StyleBoxFlat.new()
	var suit_c := Color(str(GameState.manager.get("suit_color", "#0e7490")))
	av_sb.bg_color = Color(suit_c.r * 0.45 + 0.08, suit_c.g * 0.45 + 0.12, suit_c.b * 0.45 + 0.16, 0.95)
	av_sb.border_color = Color(0.55, 0.82, 0.96, 0.30)
	av_sb.set_border_width_all(1)
	av_sb.set_corner_radius_all(17)
	av.add_theme_stylebox_override("panel", av_sb)
	var av_l := Label.new()
	av_l.text = "👤"
	av_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	av_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	av_l.add_theme_font_size_override("font_size", 15)
	av_l.add_theme_color_override("font_color", Color("#cbd5e1"))
	av.add_child(av_l)
	mgr_hb.add_child(av)

	var mgr_txt_vb := VBoxContainer.new()
	mgr_txt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mgr_txt_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mgr_txt_vb.add_theme_constant_override("separation", 0)
	mgr_hb.add_child(mgr_txt_vb)

	var mgr_l := Label.new()
	mgr_l.text = "%s (%s)" % [str(GameState.manager["name"]), str(GameState.manager["archetype"])]
	mgr_l.add_theme_font_override("font", ThemeManager.font_bold)
	mgr_l.add_theme_font_size_override("font_size", 13)
	mgr_l.add_theme_color_override("font_color", Color.WHITE)
	mgr_txt_vb.add_child(mgr_l)

	var cond_l := Label.new()
	cond_l.text = "Kondisyon: %%%d  ·  Moral: %%%d  ·  Kadro: %d" % [int(round(avg_fit)), int(round(avg_mor)), sq_ids.size()]
	cond_l.add_theme_font_override("font", ThemeManager.font_regular)
	cond_l.add_theme_font_size_override("font_size", 11)
	cond_l.add_theme_color_override("font_color", Color("#94a3b8"))
	mgr_txt_vb.add_child(cond_l)

	# Slim Inline Confidence & Satisfaction Bars
	_add_kpi_meter(p_vb, "Yönetim Güveni:", GameState.board_confidence, ThemeManager.COL_CYAN)
	_add_kpi_meter(p_vb, "Taraftar Memnuniyeti:", GameState.fan_satisfaction, ThemeManager.COL_GREEN_BRIGHT)

	# Subtle divider
	p_vb.add_child(ThemeManager.make_accent_divider(Color(0.55, 0.78, 0.92, 0.12)))

	# Mini League Standings (5 teams around player club or top 5)
	var lid: String = str(club.get("league_id", "tr_1"))
	var st_rows: Array = GameState.standings.get(lid, [])
	var my_idx := 0
	for i in range(st_rows.size()):
		if str(st_rows[i]["club_id"]) == GameState.player_club_id:
			my_idx = i
			break

	var tbl_hdr := HBoxContainer.new()
	p_vb.add_child(tbl_hdr)
	var tbl_cap := Label.new()
	tbl_cap.text = "LİG TABLOSU"
	tbl_cap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tbl_cap.add_theme_font_override("font", ThemeManager.font_bold)
	tbl_cap.add_theme_font_size_override("font_size", 11)
	tbl_cap.add_theme_color_override("font_color", Color("#94a3b8"))
	tbl_hdr.add_child(tbl_cap)
	var rank_cap := Label.new()
	rank_cap.text = "%d. SIRA" % (my_idx + 1)
	rank_cap.add_theme_font_override("font", ThemeManager.font_mono)
	rank_cap.add_theme_font_size_override("font_size", 10)
	rank_cap.add_theme_color_override("font_color", ThemeManager.COL_CYAN)
	tbl_hdr.add_child(rank_cap)

	var start_i := 0
	if st_rows.size() > 5:
		start_i = clampi(my_idx - 2, 0, st_rows.size() - 5)
	var end_i := mini(start_i + 5, st_rows.size())

	var mini_tbl := VBoxContainer.new()
	mini_tbl.add_theme_constant_override("separation", 2)
	p_vb.add_child(mini_tbl)

	for i in range(start_i, end_i):
		var r: Dictionary = st_rows[i]
		var cid: String = str(r["club_id"])
		var is_me := (cid == GameState.player_club_id)
		var cname: String = str(GameState.clubs.get(cid, {}).get("name", cid))

		var r_panel := PanelContainer.new()
		var r_sb := StyleBoxFlat.new()
		r_sb.bg_color = Color(0.133, 0.827, 0.933, 0.12) if is_me else Color(0.0, 0.0, 0.0, 0.0)
		r_sb.set_corner_radius_all(4)
		r_sb.content_margin_left = 6
		r_sb.content_margin_right = 6
		r_sb.content_margin_top = 1
		r_sb.content_margin_bottom = 1
		r_panel.add_theme_stylebox_override("panel", r_sb)
		mini_tbl.add_child(r_panel)

		var r_hb := HBoxContainer.new()
		r_hb.add_theme_constant_override("separation", 8)
		r_panel.add_child(r_hb)

		var rk_l := Label.new()
		rk_l.text = "%d." % (i + 1)
		rk_l.custom_minimum_size.x = 22
		rk_l.add_theme_font_override("font", ThemeManager.font_mono)
		rk_l.add_theme_font_size_override("font_size", 11)
		rk_l.add_theme_color_override("font_color", ThemeManager.COL_CYAN_BRIGHT if is_me else Color("#64748b"))
		r_hb.add_child(rk_l)

		var cn_l := Label.new()
		cn_l.text = cname
		cn_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cn_l.add_theme_font_override("font", ThemeManager.font_bold if is_me else ThemeManager.font_regular)
		cn_l.add_theme_font_size_override("font_size", 12)
		cn_l.add_theme_color_override("font_color", Color.WHITE if is_me else Color("#cbd5e1"))
		r_hb.add_child(cn_l)

		var pt_l := Label.new()
		pt_l.text = "%d P" % int(r["pts"])
		pt_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		pt_l.add_theme_font_override("font", ThemeManager.font_mono)
		pt_l.add_theme_font_size_override("font_size", 11)
		pt_l.add_theme_color_override("font_color", ThemeManager.COL_CYAN_BRIGHT if is_me else Color("#94a3b8"))
		r_hb.add_child(pt_l)

	# Push Trophy Counter neatly to bottom
	var p_sp := Control.new()
	p_sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p_vb.add_child(p_sp)

	p_vb.add_child(ThemeManager.make_accent_divider(Color(0.55, 0.78, 0.92, 0.12)))

	# Compact Kupa Müzesi Counter
	var tr_cap := Label.new()
	tr_cap.text = "KUPA MÜZESİ"
	tr_cap.add_theme_font_override("font", ThemeManager.font_bold)
	tr_cap.add_theme_font_size_override("font_size", 10)
	tr_cap.add_theme_color_override("font_color", Color("#94a3b8"))
	p_vb.add_child(tr_cap)

	var tr_pill := PanelContainer.new()
	var tr_sb := StyleBoxFlat.new()
	tr_sb.bg_color = Color(0.072, 0.128, 0.195, 0.65)
	tr_sb.set_corner_radius_all(7)
	tr_sb.content_margin_left = 10
	tr_sb.content_margin_right = 10
	tr_sb.content_margin_top = 5
	tr_sb.content_margin_bottom = 5
	tr_pill.add_theme_stylebox_override("panel", tr_sb)
	p_vb.add_child(tr_pill)

	var tr_hb := HBoxContainer.new()
	tr_hb.add_theme_constant_override("separation", 8)
	tr_pill.add_child(tr_hb)

	var tr_ico := Label.new()
	tr_ico.text = "🏆"
	tr_ico.add_theme_font_size_override("font_size", 13)
	tr_ico.add_theme_color_override("font_color", ThemeManager.COL_GOLD)
	tr_hb.add_child(tr_ico)

	var tr_txt := Label.new()
	tr_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tr_txt.add_theme_font_override("font", ThemeManager.font_regular)
	tr_txt.add_theme_font_size_override("font_size", 12)
	tr_txt.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if GameState.trophy_room.is_empty():
		tr_txt.text = "0 Kupa  ·  Henüz kazanılan kupa yok."
		tr_txt.add_theme_color_override("font_color", Color("#94a3b8"))
	else:
		var last_t: Dictionary = GameState.trophy_room[GameState.trophy_room.size() - 1]
		tr_txt.text = "%d Kupa  ·  %s (S%d)" % [GameState.trophy_room.size(), str(last_t["title"]), int(last_t["season"])]
		tr_txt.add_theme_color_override("font_color", Color("#fde68a"))
	tr_hb.add_child(tr_txt)


func _add_kpi_meter(parent: VBoxContainer, label_txt: String, pct: int, col: Color) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	parent.add_child(hb)

	var l := Label.new()
	l.text = label_txt
	l.custom_minimum_size.x = 132
	l.add_theme_font_override("font", ThemeManager.font_regular)
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", Color("#94a3b8"))
	hb.add_child(l)

	var pb := ProgressBar.new()
	pb.min_value = 0.0
	pb.max_value = 100.0
	pb.value = clampf(float(pct), 0.0, 100.0)
	pb.show_percentage = false
	pb.custom_minimum_size.y = 7
	pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.11, 0.18, 0.26, 0.85)
	bg.set_corner_radius_all(4)
	var fill := StyleBoxFlat.new()
	fill.bg_color = col
	fill.set_corner_radius_all(4)
	pb.add_theme_stylebox_override("background", bg)
	pb.add_theme_stylebox_override("fill", fill)
	hb.add_child(pb)

	var v := ThemeManager.make_mono_label("%%%d" % pct, 12, col.lightened(0.12), HORIZONTAL_ALIGNMENT_RIGHT)
	v.custom_minimum_size.x = 36
	hb.add_child(v)


func _close_active_modal() -> void:
	if _modal_layer != null and is_instance_valid(_modal_layer):
		_modal_layer.queue_free()
		_modal_layer = null


func _clean_press_quote(raw_label: String) -> String:
	var s := raw_label.strip_edges()
	var rb := s.find("]")
	if rb >= 0:
		s = s.substr(rb + 1).strip_edges()
	var lp := s.rfind("(")
	if lp > 0 and s.ends_with(")"):
		s = s.substr(0, lp).strip_edges()
	return s


func _make_impact_pill(label_txt: String, positive: bool) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col := ThemeManager.COL_GREEN_BRIGHT if positive else ThemeManager.COL_RED
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(col.r, col.g, col.b, 0.16)
	sb.border_color = Color(col.r, col.g, col.b, 0.35)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(5)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", sb)
	var l := Label.new()
	l.text = ("%s %s" % ["↑" if positive else "↓", label_txt])
	l.add_theme_font_override("font", ThemeManager.font_bold)
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", col.lightened(0.20))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	return p


func _open_press_modal() -> void:
	if GameState.pending_press_event.is_empty():
		return
	_close_active_modal()
	_modal_layer = CanvasLayer.new()
	_modal_layer.layer = 45
	add_child(_modal_layer)

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.012, 0.025, 0.048, 0.80)
	_modal_layer.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_layer.add_child(center)

	var card := PanelContainer.new()
	card.theme = ThemeManager.app_theme
	card.custom_minimum_size = Vector2(660, 0)
	var csb := _make_soft_card(Color(0.045, 0.088, 0.145, 0.98), Color(0.96, 0.68, 0.14, 0.42), 14, 24, 20)
	csb.border_width_top = 3
	csb.shadow_size = 24
	card.add_theme_stylebox_override("panel", csb)
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)

	# Modal Header
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	vb.add_child(hdr)

	var hdr_vb := VBoxContainer.new()
	hdr_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_vb.add_theme_constant_override("separation", 2)
	hdr.add_child(hdr_vb)

	var badge_l := Label.new()
	badge_l.text = "BASIN TOPLANTISI"
	badge_l.add_theme_font_override("font", ThemeManager.font_bold)
	badge_l.add_theme_font_size_override("font_size", 11)
	badge_l.add_theme_color_override("font_color", Color("#fbbf24"))
	hdr_vb.add_child(badge_l)

	var raw_title := str(GameState.pending_press_event.get("title", "Basın Toplantısı"))
	var t_lbl := Label.new()
	t_lbl.text = raw_title.replace("Basın Toplantısı: ", "").strip_edges()
	t_lbl.add_theme_font_override("font", ThemeManager.font_bold)
	t_lbl.add_theme_font_size_override("font_size", 19)
	t_lbl.add_theme_color_override("font_color", Color.WHITE)
	hdr_vb.add_child(t_lbl)

	var close_b := Button.new()
	close_b.text = "✕"
	_style_header_btn(close_b, 44)
	close_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		_close_active_modal()
	)
	hdr.add_child(close_b)

	vb.add_child(ThemeManager.make_accent_divider(Color(0.55, 0.78, 0.92, 0.14)))

	var q_lbl := Label.new()
	q_lbl.text = "\"%s\"" % str(GameState.pending_press_event.get("question", ""))
	q_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	q_lbl.add_theme_font_override("font", ThemeManager.font_regular)
	q_lbl.add_theme_font_size_override("font_size", 15)
	q_lbl.add_theme_color_override("font_color", Color("#e2eef8"))
	vb.add_child(q_lbl)

	# 3 Clean Iconed Option Cards
	var opts: Array = GameState.pending_press_event.get("options", [])
	var meta_map := {
		"DİPLOMATİK": {"title": "Diplomatik", "icon": "🤝", "col": ThemeManager.COL_CYAN},
		"AGRESİF": {"title": "Agresif", "icon": "🔥", "col": ThemeManager.COL_AMBER},
		"REDDET": {"title": "Reddet", "icon": "✕", "col": ThemeManager.COL_RED},
	}

	for i in range(opts.size()):
		var opt: Dictionary = opts[i]
		var tone_key := str(opt.get("tone", "DİPLOMATİK")).to_upper()
		var m_info: Dictionary = meta_map.get(tone_key, {"title": tone_key.capitalize(), "icon": "🎙", "col": ThemeManager.COL_CYAN})
		var accent: Color = m_info["col"]

		var ob := Button.new()
		ob.custom_minimum_size.y = 86
		ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ob.focus_mode = Control.FOCUS_NONE
		var ob_norm := StyleBoxFlat.new()
		ob_norm.bg_color = Color(0.072, 0.128, 0.195, 0.76)
		ob_norm.border_color = Color(accent.r, accent.g, accent.b, 0.28)
		ob_norm.set_border_width_all(1)
		ob_norm.border_width_left = 3
		ob_norm.set_corner_radius_all(9)
		ob_norm.corner_detail = 3
		var ob_hov := ob_norm.duplicate()
		ob_hov.bg_color = Color(0.105, 0.185, 0.275, 0.96)
		ob_hov.border_color = Color(accent.r, accent.g, accent.b, 0.78)
		ob.add_theme_stylebox_override("normal", ob_norm)
		ob.add_theme_stylebox_override("hover", ob_hov)
		ob.add_theme_stylebox_override("pressed", ob_hov)
		var opt_i: int = i
		ob.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click")
			_close_active_modal()
			GameState.answer_press_conference(opt_i)
		)
		vb.add_child(ob)

		var op_pad := MarginContainer.new()
		op_pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		op_pad.add_theme_constant_override("margin_left", 14)
		op_pad.add_theme_constant_override("margin_right", 14)
		op_pad.add_theme_constant_override("margin_top", 10)
		op_pad.add_theme_constant_override("margin_bottom", 10)
		op_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ob.add_child(op_pad)

		var op_hb := HBoxContainer.new()
		op_hb.add_theme_constant_override("separation", 14)
		op_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		op_pad.add_child(op_hb)

		var ico_p := PanelContainer.new()
		ico_p.custom_minimum_size = Vector2(42, 42)
		ico_p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ico_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var isb := StyleBoxFlat.new()
		isb.bg_color = Color(accent.r, accent.g, accent.b, 0.18)
		isb.set_corner_radius_all(9)
		ico_p.add_theme_stylebox_override("panel", isb)
		var il := Label.new()
		il.text = str(m_info["icon"])
		il.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		il.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		il.add_theme_font_size_override("font_size", 18)
		il.add_theme_color_override("font_color", accent.lightened(0.25))
		il.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ico_p.add_child(il)
		op_hb.add_child(ico_p)

		var op_vb := VBoxContainer.new()
		op_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		op_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		op_vb.add_theme_constant_override("separation", 4)
		op_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		op_hb.add_child(op_vb)

		var top_row := HBoxContainer.new()
		top_row.add_theme_constant_override("separation", 8)
		top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		op_vb.add_child(top_row)

		var tone_l := Label.new()
		tone_l.text = str(m_info["title"])
		tone_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tone_l.add_theme_font_override("font", ThemeManager.font_bold)
		tone_l.add_theme_font_size_override("font_size", 14)
		tone_l.add_theme_color_override("font_color", accent.lightened(0.22))
		tone_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_row.add_child(tone_l)

		# Subtle Impact Tags
		var m_val := int(opt.get("morale", 0))
		var b_val := int(opt.get("board", 0))
		var f_val := int(opt.get("fans", 0))
		if m_val != 0:
			top_row.add_child(_make_impact_pill("Moral", m_val > 0))
		if b_val != 0:
			top_row.add_child(_make_impact_pill("Yönetim", b_val > 0))
		if f_val != 0:
			top_row.add_child(_make_impact_pill("Taraftar", f_val > 0))

		var quote_l := Label.new()
		quote_l.text = _clean_press_quote(str(opt.get("label", "")))
		quote_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		quote_l.add_theme_font_override("font", ThemeManager.font_regular)
		quote_l.add_theme_font_size_override("font_size", 13)
		quote_l.add_theme_color_override("font_color", Color("#cbd5e1"))
		quote_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		op_vb.add_child(quote_l)


func _open_inbox_modal(msg: Dictionary) -> void:
	_close_active_modal()
	_modal_layer = CanvasLayer.new()
	_modal_layer.layer = 45
	add_child(_modal_layer)

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.012, 0.025, 0.048, 0.78)
	_modal_layer.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_layer.add_child(center)

	var card := PanelContainer.new()
	card.theme = ThemeManager.app_theme
	card.custom_minimum_size = Vector2(560, 0)
	var csb := _make_soft_card(Color(0.045, 0.088, 0.145, 0.98), Color(0.133, 0.827, 0.933, 0.36), 14, 24, 20)
	csb.border_width_top = 3
	csb.shadow_size = 24
	card.add_theme_stylebox_override("panel", csb)
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	vb.add_child(hdr)

	var hdr_vb := VBoxContainer.new()
	hdr_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_vb.add_theme_constant_override("separation", 2)
	hdr.add_child(hdr_vb)

	var meta_l := Label.new()
	meta_l.text = "%s  ·  SEZON %d  ·  HAFTA %02d" % [
		str(msg.get("category", "GENEL")).to_upper(),
		int(msg.get("season", GameState.season)),
		int(msg.get("week", GameState.week))
	]
	meta_l.add_theme_font_override("font", ThemeManager.font_mono)
	meta_l.add_theme_font_size_override("font_size", 10)
	meta_l.add_theme_color_override("font_color", ThemeManager.COL_CYAN)
	hdr_vb.add_child(meta_l)

	var t_lbl := Label.new()
	t_lbl.text = str(msg.get("title", "Mesaj"))
	t_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t_lbl.add_theme_font_override("font", ThemeManager.font_bold)
	t_lbl.add_theme_font_size_override("font_size", 18)
	t_lbl.add_theme_color_override("font_color", Color.WHITE)
	hdr_vb.add_child(t_lbl)

	var close_b := Button.new()
	close_b.text = "✕"
	_style_header_btn(close_b, 44)
	close_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		_close_active_modal()
	)
	hdr.add_child(close_b)

	vb.add_child(ThemeManager.make_accent_divider(Color(0.55, 0.78, 0.92, 0.14)))

	var body_l := Label.new()
	body_l.text = str(msg.get("body", ""))
	body_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_l.add_theme_font_override("font", ThemeManager.font_regular)
	body_l.add_theme_font_size_override("font_size", 14)
	body_l.add_theme_color_override("font_color", Color("#d8e6f3"))
	vb.add_child(body_l)

	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_END
	vb.add_child(foot)
	var ok_b := Button.new()
	ok_b.text = "KAPAT"
	_style_header_btn(ok_b, 108)
	ok_b.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		_close_active_modal()
	)
	foot.add_child(ok_b)


func _unhandled_input(event: InputEvent) -> void:
	if _modal_layer != null and is_instance_valid(_modal_layer):
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			_close_active_modal()
			get_viewport().set_input_as_handled()


# ==============================================================================
# TAB 1: EA FC / FM 27 TACTICAL PITCH (3D/2D), TABBED TACTICS & SQUAD
# ==============================================================================
func _style_tactics_pill_btn(btn: Button, glowing_cyan: bool = false) -> void:
	var norm := StyleBoxFlat.new()
	norm.set_corner_radius_all(9)
	norm.corner_detail = 4
	norm.anti_aliasing = true
	norm.content_margin_left = 14
	norm.content_margin_right = 14
	norm.content_margin_top = 6
	norm.content_margin_bottom = 6
	if glowing_cyan:
		norm.bg_color = Color("#18c6e0")
		norm.border_color = Color("#7ff7ff")
		norm.set_border_width_all(1)
		norm.shadow_color = Color(0.133, 0.85, 0.96, 0.44)
		norm.shadow_size = 14
		norm.shadow_offset = Vector2(0, 2)
		var hov := norm.duplicate()
		hov.bg_color = Color("#36e0f8")
		hov.shadow_size = 18
		var prs := norm.duplicate()
		prs.bg_color = Color("#0ea5c0")
		prs.shadow_size = 5
		btn.add_theme_stylebox_override("normal", norm)
		btn.add_theme_stylebox_override("hover", hov)
		btn.add_theme_stylebox_override("pressed", prs)
		btn.add_theme_color_override("font_color", Color("#03131e"))
		btn.add_theme_color_override("font_hover_color", Color("#020d15"))
		btn.add_theme_color_override("font_pressed_color", Color("#03131e"))
	else:
		norm.bg_color = Color(0.068, 0.118, 0.180, 0.88)
		norm.border_color = Color(0.45, 0.76, 0.92, 0.22)
		norm.set_border_width_all(1)
		norm.shadow_color = Color(0.0, 0.015, 0.035, 0.28)
		norm.shadow_size = 6
		norm.shadow_offset = Vector2(0, 2)
		var hov := norm.duplicate()
		hov.bg_color = Color(0.105, 0.182, 0.268, 0.96)
		hov.border_color = Color(0.22, 0.85, 0.96, 0.58)
		var prs := norm.duplicate()
		prs.bg_color = Color(0.055, 0.145, 0.225, 1.0)
		prs.border_color = ThemeManager.COL_CYAN
		btn.add_theme_stylebox_override("normal", norm)
		btn.add_theme_stylebox_override("hover", hov)
		btn.add_theme_stylebox_override("pressed", prs)
		btn.add_theme_color_override("font_color", Color("#edf5fc"))
		btn.add_theme_color_override("font_hover_color", Color.WHITE)
		btn.add_theme_color_override("font_pressed_color", ThemeManager.COL_CYAN_BRIGHT)
	btn.add_theme_font_override("font", ThemeManager.font_bold)
	btn.add_theme_font_size_override("font_size", 12)
	btn.custom_minimum_size.y = 44
	btn.focus_mode = Control.FOCUS_NONE
	ThemeManager.attach_button_fx(btn)


func _style_tactics_option(opt: OptionButton, min_h: int = 44) -> void:
	var norm := StyleBoxFlat.new()
	norm.bg_color = Color(0.058, 0.104, 0.162, 0.90)
	norm.border_color = Color(0.45, 0.76, 0.92, 0.20)
	norm.set_border_width_all(1)
	norm.set_corner_radius_all(8)
	norm.corner_detail = 3
	norm.content_margin_left = 12
	norm.content_margin_right = 10
	norm.content_margin_top = 4
	norm.content_margin_bottom = 4
	var hov := norm.duplicate()
	hov.bg_color = Color(0.092, 0.162, 0.242, 0.96)
	hov.border_color = Color(0.22, 0.85, 0.96, 0.52)
	opt.add_theme_stylebox_override("normal", norm)
	opt.add_theme_stylebox_override("hover", hov)
	opt.add_theme_stylebox_override("pressed", hov)
	opt.add_theme_font_override("font", ThemeManager.font_bold)
	opt.add_theme_font_size_override("font_size", 12)
	opt.add_theme_color_override("font_color", Color("#eef6fc"))
	opt.add_theme_color_override("font_hover_color", Color.WHITE)
	opt.custom_minimum_size.y = float(min_h)
	opt.focus_mode = Control.FOCUS_NONE


func _style_mode_segment_btn(btn: Button, active: bool) -> void:
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(6)
	sb.corner_detail = 3
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	if active:
		sb.bg_color = Color(0.11, 0.26, 0.36, 0.98)
		sb.border_color = Color(0.22, 0.86, 0.96, 0.65)
		sb.set_border_width_all(1)
		btn.add_theme_color_override("font_color", Color.WHITE)
		btn.add_theme_color_override("font_hover_color", Color.WHITE)
	else:
		sb.bg_color = Color(0.0, 0.0, 0.0, 0.0)
		sb.set_border_width_all(0)
		btn.add_theme_color_override("font_color", Color("#7f97af"))
		btn.add_theme_color_override("font_hover_color", Color("#d8e6f3"))
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)
	btn.add_theme_font_override("font", ThemeManager.font_bold)
	btn.add_theme_font_size_override("font_size", 12)
	btn.custom_minimum_size = Vector2(46, 36)
	btn.focus_mode = Control.FOCUS_NONE


func _style_right_panel_tab(btn: Button, active: bool) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.17, 0.25, 0.34) if active else Color(0.0, 0.0, 0.0, 0.0)
	sb.set_border_width_all(0)
	sb.set_corner_radius_all(0)
	if active:
		sb.border_width_bottom = 2
		sb.border_color = ThemeManager.COL_CYAN_BRIGHT
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	var hov := sb.duplicate()
	if not active:
		hov.bg_color = Color(0.10, 0.18, 0.26, 0.24)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", sb)
	btn.add_theme_font_override("font", ThemeManager.font_bold if active else ThemeManager.font_regular)
	btn.add_theme_font_size_override("font_size", 12)
	btn.add_theme_color_override("font_color", Color.WHITE if active else Color("#8ba2b9"))
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size.y = 44
	btn.focus_mode = Control.FOCUS_NONE


func _calc_team_strength_and_chemistry() -> Dictionary:
	var form_name: String = str(GameState.tactics.get("formation", "4-2-3-1"))
	var slots: Array = DataGenerator.FORMATIONS.get(form_name, DataGenerator.FORMATIONS["4-2-3-1"])
	var ovr_sum := 0.0
	var fit_sum := 0.0
	var count := 0
	for i in range(mini(11, mini(slots.size(), GameState.starting_11.size()))):
		var pid: String = str(GameState.starting_11[i])
		if not GameState.players.has(pid):
			continue
		var p: Dictionary = GameState.players[pid]
		var role: String = str(slots[i]["role"])
		var fit := DataGenerator.get_position_fit(p, role)
		ovr_sum += float(p.get("ovr", 70))
		fit_sum += 100.0 if fit == 2 else (72.0 if fit == 1 else 32.0)
		count += 1
	if count == 0:
		return {"ovr": 0, "chem": 0}
	return {
		"ovr": int(round(ovr_sum / float(count))),
		"chem": clampi(int(round(fit_sum / float(count))), 0, 100),
	}


func _build_tactics_tab() -> void:
	# ------------------------------------------------------------------
	# 1. SINGLE-ROW TOP BAR: Formation | Best 11 | Best Tactic ⭐ | Short Hint | [3D | 2D]
	# ------------------------------------------------------------------
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	bar.custom_minimum_size.y = 44
	_content_vbox.add_child(bar)

	var form_opt := OptionButton.new()
	form_opt.custom_minimum_size = Vector2(106, 44)
	_style_tactics_option(form_opt, 44)
	var form_keys := DataGenerator.FORMATIONS.keys()
	var cur_form: String = str(GameState.tactics["formation"])
	for i in range(form_keys.size()):
		form_opt.add_item(str(form_keys[i]), i)
		if str(form_keys[i]) == cur_form:
			form_opt.selected = i
	form_opt.item_selected.connect(func(idx: int) -> void:
		AudioManager.play_sfx("ui_click")
		GameState.tactics["formation"] = str(form_keys[idx])
		_refresh_header()
		_queue_tab_render()
	)
	bar.add_child(form_opt)

	var b_best11 := Button.new()
	b_best11.text = "Mevcut Dizilişte En İyi 11"
	_style_tactics_pill_btn(b_best11, false)
	b_best11.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		GameState.auto_pick_best_11_current_formation(true)
	)
	bar.add_child(b_best11)

	var b_best_tac := Button.new()
	b_best_tac.text = "En İyi Taktik & 11 ⭐"
	_style_tactics_pill_btn(b_best_tac, true)
	b_best_tac.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		GameState.auto_pick_best_tactic_and_11(true)
	)
	bar.add_child(b_best_tac)

	# Short, aligned, single-line helper label (never wraps or overflows)
	var hint := Label.new()
	if _selected_swap_pid.is_empty():
		hint.text = "Sürükle-Bırak veya Dokun-Değiştir"
	else:
		var sel_surname := str(GameState.players.get(_selected_swap_pid, {}).get("name", "")).split(" ")[-1]
		hint.text = "Seçili: %s — Değiştirmek için dokun" % sel_surname
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.autowrap_mode = TextServer.AUTOWRAP_OFF
	hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hint.add_theme_font_override("font", ThemeManager.font_bold if not _selected_swap_pid.is_empty() else ThemeManager.font_regular)
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", ThemeManager.COL_AMBER if not _selected_swap_pid.is_empty() else Color("#8ba2b9"))
	bar.add_child(hint)

	# Unified modern [ 3D | 2D ] segmented switch
	var mode_pill := PanelContainer.new()
	mode_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mode_pill.custom_minimum_size = Vector2(104, 44)
	var mp_sb := StyleBoxFlat.new()
	mp_sb.bg_color = Color(0.042, 0.078, 0.125, 0.94)
	mp_sb.border_color = Color(0.45, 0.76, 0.92, 0.24)
	mp_sb.set_border_width_all(1)
	mp_sb.set_corner_radius_all(9)
	mp_sb.corner_detail = 4
	mp_sb.content_margin_left = 3
	mp_sb.content_margin_right = 3
	mp_sb.content_margin_top = 3
	mp_sb.content_margin_bottom = 3
	mode_pill.add_theme_stylebox_override("panel", mp_sb)
	bar.add_child(mode_pill)

	var mode_hb := HBoxContainer.new()
	mode_hb.add_theme_constant_override("separation", 2)
	mode_pill.add_child(mode_hb)

	var btn_3d := Button.new()
	btn_3d.text = "3D"
	_style_mode_segment_btn(btn_3d, _tactics_mode_3d)
	mode_hb.add_child(btn_3d)

	var btn_2d := Button.new()
	btn_2d.text = "2D"
	_style_mode_segment_btn(btn_2d, not _tactics_mode_3d)
	mode_hb.add_child(btn_2d)

	btn_3d.pressed.connect(func() -> void:
		if _tactics_mode_3d:
			return
		AudioManager.play_sfx("ui_click")
		_tactics_mode_3d = true
		_style_mode_segment_btn(btn_3d, true)
		_style_mode_segment_btn(btn_2d, false)
		if _tactical_pitch != null:
			_tactical_pitch.set_mode_3d(true)
	)
	btn_2d.pressed.connect(func() -> void:
		if not _tactics_mode_3d:
			return
		AudioManager.play_sfx("ui_click")
		_tactics_mode_3d = false
		_style_mode_segment_btn(btn_3d, false)
		_style_mode_segment_btn(btn_2d, true)
		if _tactical_pitch != null:
			_tactical_pitch.set_mode_3d(false)
	)

	# ------------------------------------------------------------------
	# 2. MAIN SPLIT: Left 3D/2D Pitch + Right Frosted-Glass Tabbed Panel
	# ------------------------------------------------------------------
	var main_split := HBoxContainer.new()
	main_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_split.add_theme_constant_override("separation", 12)
	_content_vbox.add_child(main_split)

	# Left Pitch Frame
	var pitch_wrap := PanelContainer.new()
	pitch_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pitch_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pitch_wrap.custom_minimum_size = Vector2(520, 480)
	pitch_wrap.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var pw_sb := StyleBoxFlat.new()
	pw_sb.bg_color = Color("#061320")
	pw_sb.border_color = Color(0.25, 0.78, 0.65, 0.34)
	pw_sb.set_border_width_all(1)
	pw_sb.set_corner_radius_all(12)
	pw_sb.corner_detail = 5
	pw_sb.anti_aliasing = true
	pw_sb.content_margin_left = 0
	pw_sb.content_margin_right = 0
	pw_sb.content_margin_top = 0
	pw_sb.content_margin_bottom = 0
	pitch_wrap.add_theme_stylebox_override("panel", pw_sb)
	main_split.add_child(pitch_wrap)

	_tactical_pitch = TacticalPitchView.new()
	_tactical_pitch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tactical_pitch.mode_3d = _tactics_mode_3d
	_tactical_pitch.selected_player_id = _selected_swap_pid
	_tactical_pitch.slot_clicked.connect(func(_si: int, pid: String) -> void:
		_handle_squad_tap(pid)
	)
	_tactical_pitch.players_swapped.connect(func(pid_a: String, pid_b: String) -> void:
		_selected_swap_pid = ""
		GameState.swap_squad_players(pid_a, pid_b)
		ThemeManager.show_toast("Oyuncular sürükle-bırak ile değiştirildi!", "success")
	)
	pitch_wrap.add_child(_tactical_pitch)
	_tactical_pitch.call_deferred("refresh_pitch")

	# Right Frosted-Glass Panel (3 Tabs + Unclipped Scroll Body + Fixed Footer Summary)
	var right_card := PanelContainer.new()
	right_card.custom_minimum_size = Vector2(348, 480)
	right_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var rc_sb := _make_soft_card(Color(0.036, 0.072, 0.118, 0.88), Color(0.45, 0.78, 0.95, 0.22), 12, 0, 0)
	rc_sb.shadow_size = 14
	right_card.add_theme_stylebox_override("panel", rc_sb)
	main_split.add_child(right_card)

	var r_root := VBoxContainer.new()
	r_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_root.add_theme_constant_override("separation", 0)
	right_card.add_child(r_root)

	# 3-Tab Header Strip: Talimatlar | Duran Toplar | Yedekler
	var tab_hb := HBoxContainer.new()
	tab_hb.add_theme_constant_override("separation", 0)
	r_root.add_child(tab_hb)

	var right_tab_titles := ["Talimatlar", "Duran Toplar", "Yedekler"]
	for ti in range(right_tab_titles.size()):
		var t_btn := Button.new()
		t_btn.text = right_tab_titles[ti]
		_style_right_panel_tab(t_btn, _tactics_right_tab == ti)
		var tab_idx: int = ti
		t_btn.pressed.connect(func() -> void:
			if _tactics_right_tab == tab_idx:
				return
			AudioManager.play_sfx("ui_click")
			_tactics_right_tab = tab_idx
			_queue_tab_render()
		)
		tab_hb.add_child(t_btn)

	r_root.add_child(ThemeManager.make_accent_divider(Color(0.45, 0.78, 0.95, 0.16)))

	# Middle Scrollable Content Area (zero clipping on any viewport)
	var body_scroll := ScrollContainer.new()
	body_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	r_root.add_child(body_scroll)

	var body_pad := MarginContainer.new()
	body_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_pad.add_theme_constant_override("margin_left", 14)
	body_pad.add_theme_constant_override("margin_right", 14)
	body_pad.add_theme_constant_override("margin_top", 12)
	body_pad.add_theme_constant_override("margin_bottom", 10)
	body_scroll.add_child(body_pad)

	var body_vb := VBoxContainer.new()
	body_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_vb.add_theme_constant_override("separation", 8)
	body_pad.add_child(body_vb)

	match _tactics_right_tab:
		0: _build_tactics_instructions_body(body_vb, cur_form)
		1: _build_tactics_set_pieces_body(body_vb)
		2: _build_tactics_bench_body(body_vb)

	# Pinned Bottom Summary Bar: "Takım Gücü: XX · Uyum: %XX"
	r_root.add_child(ThemeManager.make_accent_divider(Color(0.45, 0.78, 0.95, 0.16)))
	var foot_pad := MarginContainer.new()
	foot_pad.add_theme_constant_override("margin_left", 12)
	foot_pad.add_theme_constant_override("margin_right", 12)
	foot_pad.add_theme_constant_override("margin_top", 8)
	foot_pad.add_theme_constant_override("margin_bottom", 8)
	r_root.add_child(foot_pad)

	var stats := _calc_team_strength_and_chemistry()
	var ovr_val: int = int(stats["ovr"])
	var chem_val: int = int(stats["chem"])
	var chem_col := ThemeManager.COL_GREEN_BRIGHT if chem_val >= 85 else (ThemeManager.COL_AMBER if chem_val >= 65 else ThemeManager.COL_RED)

	var foot_pill := PanelContainer.new()
	var fp_sb := StyleBoxFlat.new()
	fp_sb.bg_color = Color(0.055, 0.115, 0.178, 0.85)
	fp_sb.border_color = Color(0.133, 0.827, 0.933, 0.28)
	fp_sb.set_border_width_all(1)
	fp_sb.set_corner_radius_all(8)
	fp_sb.content_margin_left = 12
	fp_sb.content_margin_right = 12
	fp_sb.content_margin_top = 7
	fp_sb.content_margin_bottom = 7
	foot_pill.add_theme_stylebox_override("panel", fp_sb)
	foot_pad.add_child(foot_pill)

	var foot_hb := HBoxContainer.new()
	foot_hb.add_theme_constant_override("separation", 8)
	foot_pill.add_child(foot_hb)

	var sum_lbl := RichTextLabel.new()
	sum_lbl.bbcode_enabled = true
	sum_lbl.fit_content = true
	sum_lbl.scroll_active = false
	sum_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	sum_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sum_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sum_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sum_lbl.add_theme_font_override("normal_font", ThemeManager.font_regular)
	sum_lbl.add_theme_font_override("bold_font", ThemeManager.font_bold)
	sum_lbl.add_theme_font_size_override("normal_font_size", 12)
	sum_lbl.add_theme_font_size_override("bold_font_size", 13)
	sum_lbl.text = "[color=#cbd5e1]Takım Gücü:[/color] [b][color=#38e8ff]%d[/color][/b]  [color=#64748b]·[/color]  [color=#cbd5e1]Uyum:[/color] [b][color=#%s]%%%d[/color][/b]" % [ovr_val, chem_col.to_html(false), chem_val]
	foot_hb.add_child(sum_lbl)

	var chem_bar := ProgressBar.new()
	chem_bar.min_value = 0.0
	chem_bar.max_value = 100.0
	chem_bar.value = float(chem_val)
	chem_bar.show_percentage = false
	chem_bar.custom_minimum_size = Vector2(58, 6)
	chem_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chem_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cb_bg := StyleBoxFlat.new()
	cb_bg.bg_color = Color(0.08, 0.14, 0.21, 0.90)
	cb_bg.set_corner_radius_all(3)
	var cb_fill := StyleBoxFlat.new()
	cb_fill.bg_color = chem_col
	cb_fill.set_corner_radius_all(3)
	chem_bar.add_theme_stylebox_override("background", cb_bg)
	chem_bar.add_theme_stylebox_override("fill", cb_fill)
	foot_hb.add_child(chem_bar)


func _build_tactics_instructions_body(parent: VBoxContainer, cur_form: String) -> void:
	var hdr_hb := HBoxContainer.new()
	hdr_hb.add_theme_constant_override("separation", 8)
	parent.add_child(hdr_hb)
	var h_lbl := Label.new()
	h_lbl.text = "DERİN TAKTİK & TALİMATLAR"
	h_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h_lbl.add_theme_font_override("font", ThemeManager.font_bold)
	h_lbl.add_theme_font_size_override("font_size", 12)
	h_lbl.add_theme_color_override("font_color", Color.WHITE)
	hdr_hb.add_child(h_lbl)
	hdr_hb.add_child(ThemeManager.make_pill_badge(cur_form, ThemeManager.COL_CYAN, 0.18, 11, true))

	_add_tactic_option(parent, "Mentalite:", "mentality", GameState.MENTALITIES)
	_add_tactic_option(parent, "Pas Stili:", "passing", GameState.PASS_STYLES)
	_add_tactic_slider(parent, "Tempo:", "tempo", GameState.TEMPOS)
	_add_tactic_slider(parent, "Genişlik:", "width", GameState.WIDTHS)
	_add_tactic_option(parent, "Pres:", "pressing", GameState.PRESS_LEVELS)
	_add_tactic_option(parent, "Savunma Çizgisi:", "def_line", GameState.DEF_LINES)

	parent.add_child(ThemeManager.make_accent_divider(Color(0.45, 0.78, 0.95, 0.12)))

	var tog_hb := HBoxContainer.new()
	tog_hb.add_theme_constant_override("separation", 8)
	parent.add_child(tog_hb)
	_add_tactic_toggle(tog_hb, "Ofsayt Tuzağı", "offside_trap")
	_add_tactic_toggle(tog_hb, "Kontratak", "counter_attack")
	_add_tactic_toggle(parent, "Zaman Geçirme", "time_wasting")


func _build_tactics_set_pieces_body(parent: VBoxContainer) -> void:
	var h_lbl := Label.new()
	h_lbl.text = "DURAN TOP GÖREVLİLERİ"
	h_lbl.add_theme_font_override("font", ThemeManager.font_bold)
	h_lbl.add_theme_font_size_override("font_size", 12)
	h_lbl.add_theme_color_override("font_color", Color.WHITE)
	parent.add_child(h_lbl)

	_add_set_piece_selector(parent, "Kaptan:", "captain_id", "ovr")
	_add_set_piece_selector(parent, "Penaltı:", "penalty_id", "sho")
	_add_set_piece_selector(parent, "Frikik:", "freekick_id", "sho")
	_add_set_piece_selector(parent, "Sol Korner:", "corner_left_id", "pas", "corner_id")
	_add_set_piece_selector(parent, "Sağ Korner:", "corner_right_id", "pas", "corner_id")

	var tip_card := PanelContainer.new()
	tip_card.add_theme_stylebox_override("panel", _make_soft_card(Color(0.055, 0.110, 0.170, 0.65), Color(0.133, 0.827, 0.933, 0.18), 8, 12, 10))
	parent.add_child(tip_card)
	var tip_l := Label.new()
	tip_l.text = "İpucu: Duran top görevlileri İlk 11 içindeki oyunculardan seçilir. En İyi 11 seçildiğinde otomatik güncellenir."
	tip_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip_l.add_theme_font_override("font", ThemeManager.font_regular)
	tip_l.add_theme_font_size_override("font_size", 11)
	tip_l.add_theme_color_override("font_color", Color("#94a3b8"))
	tip_card.add_child(tip_l)


func _build_tactics_bench_body(parent: VBoxContainer) -> void:
	_build_bench_section(parent, "YEDEKLER", "%d/9" % GameState.subs.size(), GameState.subs, ThemeManager.COL_CYAN)
	parent.add_child(ThemeManager.make_accent_divider(Color(0.45, 0.78, 0.95, 0.14)))
	_build_bench_section(parent, "KADRO DIŞI", "%d" % GameState.reserves.size(), GameState.reserves, Color("#94a3b8"))


func _build_bench_section(parent: VBoxContainer, title: String, tag: String, pids: Array, accent: Color) -> void:
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 6)
	parent.add_child(hdr)
	var t_lbl := Label.new()
	t_lbl.text = title
	t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_lbl.add_theme_font_override("font", ThemeManager.font_bold)
	t_lbl.add_theme_font_size_override("font_size", 12)
	t_lbl.add_theme_color_override("font_color", accent)
	hdr.add_child(t_lbl)
	hdr.add_child(ThemeManager.make_pill_badge(tag, accent, 0.16, 10, true))

	if pids.is_empty():
		var empty_l := Label.new()
		empty_l.text = "Bu listede oyuncu yok."
		empty_l.add_theme_font_size_override("font_size", 11)
		empty_l.add_theme_color_override("font_color", ThemeManager.COL_TEXT_DIM)
		parent.add_child(empty_l)
		return

	for i in range(pids.size()):
		var pid: String = str(pids[i])
		if not GameState.players.has(pid):
			continue
		var p: Dictionary = GameState.players[pid]
		var pos_txt := str(p.get("pos", "CM"))
		var full_name := str(p.get("name", ""))
		var surname := full_name.split(" ")[-1]
		var ovr := int(p.get("ovr", 70))
		var cond := int(round(float(p.get("fitness", 100.0))))
		var inj_w := int(p.get("injured_weeks", 0))
		var is_sel := (pid == _selected_swap_pid)

		var btn := _DraggableSquadBtn.new()
		btn.player_id = pid
		btn.player_label = "%s %s" % [pos_txt, surname]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size.y = 46
		btn.focus_mode = Control.FOCUS_NONE

		var row_bg := Color(0.065, 0.24, 0.34, 0.96) if is_sel else (Color(0.052, 0.098, 0.156, 0.72) if i % 2 == 0 else Color(0.064, 0.118, 0.184, 0.72))
		var row_bdr := ThemeManager.COL_CYAN_BRIGHT if is_sel else Color(0.45, 0.76, 0.92, 0.14)
		var r_norm := StyleBoxFlat.new()
		r_norm.bg_color = row_bg
		r_norm.border_color = row_bdr
		r_norm.set_border_width_all(1 if not is_sel else 2)
		r_norm.set_corner_radius_all(8)
		r_norm.corner_detail = 3
		var r_hov := r_norm.duplicate()
		r_hov.bg_color = Color(0.095, 0.175, 0.265, 0.94)
		r_hov.border_color = Color(0.22, 0.85, 0.96, 0.58)
		btn.add_theme_stylebox_override("normal", r_norm)
		btn.add_theme_stylebox_override("hover", r_hov)
		btn.add_theme_stylebox_override("pressed", r_hov)

		btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click")
			_handle_squad_tap(pid)
		)
		btn.dropped_on_player.connect(func(from_pid: String, to_pid: String) -> void:
			AudioManager.play_sfx("ui_click")
			_selected_swap_pid = ""
			GameState.swap_squad_players(from_pid, to_pid)
			ThemeManager.show_toast("Oyuncular sürükle-bırak ile değiştirildi!", "success")
		)
		parent.add_child(btn)

		var pad := MarginContainer.new()
		pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pad.add_theme_constant_override("margin_left", 9)
		pad.add_theme_constant_override("margin_right", 9)
		pad.add_theme_constant_override("margin_top", 5)
		pad.add_theme_constant_override("margin_bottom", 5)
		pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(pad)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pad.add_child(hb)

		# Position badge
		var pos_col := ThemeManager.COL_AMBER if pos_txt == "GK" else (ThemeManager.COL_CYAN if pos_txt in ["CB", "LB", "RB", "LWB", "RWB"] else (ThemeManager.COL_GREEN_BRIGHT if pos_txt in ["CDM", "CM", "CAM", "LM", "RM"] else Color("#f472b6")))
		var pos_pill := PanelContainer.new()
		pos_pill.custom_minimum_size = Vector2(36, 24)
		pos_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pos_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var psb := StyleBoxFlat.new()
		psb.bg_color = Color(pos_col.r, pos_col.g, pos_col.b, 0.20)
		psb.border_color = Color(pos_col.r, pos_col.g, pos_col.b, 0.55)
		psb.set_border_width_all(1)
		psb.set_corner_radius_all(5)
		pos_pill.add_theme_stylebox_override("panel", psb)
		var pos_l := Label.new()
		pos_l.text = pos_txt
		pos_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pos_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		pos_l.add_theme_font_override("font", ThemeManager.font_bold)
		pos_l.add_theme_font_size_override("font_size", 10)
		pos_l.add_theme_color_override("font_color", pos_col.lightened(0.25))
		pos_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pos_pill.add_child(pos_l)
		hb.add_child(pos_pill)

		# Player Name + Condition mini-bar
		var mid_vb := VBoxContainer.new()
		mid_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mid_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mid_vb.add_theme_constant_override("separation", 3)
		mid_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(mid_vb)

		var name_l := Label.new()
		name_l.text = full_name + (" 🏥%dhf" % inj_w if inj_w > 0 else "")
		name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_l.add_theme_font_override("font", ThemeManager.font_bold)
		name_l.add_theme_font_size_override("font_size", 12)
		name_l.add_theme_color_override("font_color", Color.WHITE if inj_w == 0 else Color("#fca5a5"))
		name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mid_vb.add_child(name_l)

		var fit_col := ThemeManager.COL_GREEN_BRIGHT if cond >= 80 else (ThemeManager.COL_AMBER if cond >= 62 else ThemeManager.COL_RED)
		var fit_bar := ThemeManager.make_stat_bar(float(cond), fit_col, 4)
		mid_vb.add_child(fit_bar)

		# OVR + Condition %
		var right_vb := VBoxContainer.new()
		right_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		right_vb.add_theme_constant_override("separation", 0)
		right_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(right_vb)

		var ovr_l := ThemeManager.make_mono_label(str(ovr), 13, ThemeManager.COL_GOLD if ovr >= 82 else ThemeManager.COL_CYAN_BRIGHT, HORIZONTAL_ALIGNMENT_RIGHT)
		right_vb.add_child(ovr_l)
		var cond_l := ThemeManager.make_mono_label("%%%d" % cond, 9, fit_col, HORIZONTAL_ALIGNMENT_RIGHT)
		right_vb.add_child(cond_l)


func _add_tactic_option(parent: Control, lbl_text: String, key: String, items: Array) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	parent.add_child(hb)
	var l := Label.new()
	l.text = lbl_text
	l.custom_minimum_size.x = 114
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.add_theme_font_override("font", ThemeManager.font_regular)
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", Color("#9bb2c9"))
	hb.add_child(l)
	var opt := OptionButton.new()
	opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_tactics_option(opt, 40)
	for i in range(items.size()):
		opt.add_item(str(items[i]), i)
	opt.selected = clampi(int(GameState.tactics.get(key, 0)), 0, items.size() - 1)
	opt.item_selected.connect(func(idx: int) -> void:
		AudioManager.play_sfx("ui_click")
		GameState.tactics[key] = idx
	)
	hb.add_child(opt)


func _add_tactic_slider(parent: Control, lbl_text: String, key: String, items: Array) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	parent.add_child(hb)

	var l := Label.new()
	l.text = lbl_text
	l.custom_minimum_size.x = 114
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.add_theme_font_override("font", ThemeManager.font_regular)
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", Color("#9bb2c9"))
	hb.add_child(l)

	var cur_val := clampi(int(GameState.tactics.get(key, 1)), 0, items.size() - 1)
	var pill := PanelContainer.new()
	pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pill.custom_minimum_size.y = 40
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.045, 0.085, 0.138, 0.90)
	psb.border_color = Color(0.45, 0.76, 0.92, 0.18)
	psb.set_border_width_all(1)
	psb.set_corner_radius_all(8)
	psb.content_margin_left = 3
	psb.content_margin_right = 3
	psb.content_margin_top = 3
	psb.content_margin_bottom = 3
	pill.add_theme_stylebox_override("panel", psb)
	hb.add_child(pill)

	var seg_hb := HBoxContainer.new()
	seg_hb.add_theme_constant_override("separation", 2)
	pill.add_child(seg_hb)

	var seg_btns: Array = []
	for i in range(items.size()):
		var sb_btn := Button.new()
		sb_btn.text = str(items[i])
		sb_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb_btn.custom_minimum_size.y = 32
		sb_btn.focus_mode = Control.FOCUS_NONE
		_style_tactic_step_btn(sb_btn, i == cur_val)
		var step_i: int = i
		sb_btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click")
			GameState.tactics[key] = step_i
			for j in range(seg_btns.size()):
				_style_tactic_step_btn(seg_btns[j], j == step_i)
		)
		seg_hb.add_child(sb_btn)
		seg_btns.append(sb_btn)


func _style_tactic_step_btn(btn: Button, active: bool) -> void:
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	if active:
		sb.bg_color = Color(0.11, 0.34, 0.45, 0.96)
		sb.border_color = Color(0.22, 0.86, 0.96, 0.65)
		sb.set_border_width_all(1)
		btn.add_theme_color_override("font_color", Color.WHITE)
		btn.add_theme_color_override("font_hover_color", Color.WHITE)
	else:
		sb.bg_color = Color(0.0, 0.0, 0.0, 0.0)
		sb.set_border_width_all(0)
		btn.add_theme_color_override("font_color", Color("#7f97af"))
		btn.add_theme_color_override("font_hover_color", Color("#dce9f5"))
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)
	btn.add_theme_font_override("font", ThemeManager.font_bold if active else ThemeManager.font_regular)
	btn.add_theme_font_size_override("font_size", 11)


func _add_set_piece_selector(parent: Control, lbl_text: String, key: String, stat_key: String = "ovr", sync_fallback_key: String = "") -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	parent.add_child(hb)
	var l := Label.new()
	l.text = lbl_text
	l.custom_minimum_size.x = 88
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.add_theme_font_override("font", ThemeManager.font_bold)
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", ThemeManager.COL_CYAN)
	hb.add_child(l)
	var opt := OptionButton.new()
	opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_tactics_option(opt, 44)
	var cur_pid := str(GameState.tactics.get(key, ""))
	if cur_pid.is_empty() and not sync_fallback_key.is_empty():
		cur_pid = str(GameState.tactics.get(sync_fallback_key, ""))
	var sel_i := 0
	var ids: Array = []
	for i in range(GameState.starting_11.size()):
		var pid: String = str(GameState.starting_11[i])
		if not GameState.players.has(pid):
			continue
		var p: Dictionary = GameState.players[pid]
		var stat_v := int(p.get(stat_key, p.get("ovr", 70)))
		var stat_tag := "ŞUT" if stat_key == "sho" else ("PAS" if stat_key == "pas" else "OVR")
		opt.add_item("%s (%s) · %s %d" % [str(p["name"]).split(" ")[-1], str(p["pos"]), stat_tag, stat_v], ids.size())
		if pid == cur_pid:
			sel_i = ids.size()
		ids.append(pid)
	if ids.size() > 0:
		opt.selected = sel_i
	opt.item_selected.connect(func(idx: int) -> void:
		if idx >= 0 and idx < ids.size():
			AudioManager.play_sfx("ui_click")
			var chosen := str(ids[idx])
			GameState.tactics[key] = chosen
			if not sync_fallback_key.is_empty():
				GameState.tactics[sync_fallback_key] = chosen
	)
	hb.add_child(opt)


func _add_tactic_toggle(parent: Control, lbl_text: String, key: String) -> void:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size.y = 44
	var is_on := bool(GameState.tactics.get(key, false))
	_apply_toggle_card_style(card, is_on)
	parent.add_child(card)

	var cb := CheckButton.new()
	cb.text = lbl_text
	cb.button_pressed = is_on
	cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cb.focus_mode = Control.FOCUS_NONE
	cb.flat = true
	cb.add_theme_font_override("font", ThemeManager.font_bold)
	cb.add_theme_font_size_override("font_size", 11)
	cb.add_theme_color_override("font_color", Color.WHITE if is_on else Color("#9bb2c9"))
	cb.add_theme_color_override("font_pressed_color", Color.WHITE)
	cb.add_theme_color_override("font_hover_color", Color.WHITE)
	cb.toggled.connect(func(v: bool) -> void:
		AudioManager.play_sfx("ui_click")
		GameState.tactics[key] = v
		_apply_toggle_card_style(card, v)
		cb.add_theme_color_override("font_color", Color.WHITE if v else Color("#9bb2c9"))
	)
	card.add_child(cb)


func _apply_toggle_card_style(card: PanelContainer, active: bool) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.068, 0.165, 0.240, 0.88) if active else Color(0.048, 0.088, 0.140, 0.82)
	sb.border_color = Color(0.22, 0.86, 0.96, 0.52) if active else Color(0.45, 0.76, 0.92, 0.16)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 10
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	card.add_theme_stylebox_override("panel", sb)


func _handle_squad_tap(pid: String) -> void:
	if _selected_swap_pid.is_empty():
		_selected_swap_pid = pid
		_queue_tab_render()
	elif _selected_swap_pid == pid:
		_selected_swap_pid = ""
		_queue_tab_render()
	else:
		var a := _selected_swap_pid
		_selected_swap_pid = ""
		GameState.swap_squad_players(a, pid)
		ThemeManager.show_toast("Oyuncular yer değiştirildi!", "success")


# ==============================================================================
# TAB 2: STANDINGS (ALL 18 LEAGUES — PRECISION TABULAR TABLE) & CUPS
# ==============================================================================
func _build_standings_tab() -> void:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)
	_content_vbox.add_child(bar)
	var lg_sel_lbl := ThemeManager.make_header_label("LİG SEÇ (18 LİG):", 14, ThemeManager.COL_CYAN)
	lg_sel_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	bar.add_child(lg_sel_lbl)

	var lg_opt := OptionButton.new()
	lg_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sel_i := 0
	for i in range(GameState.leagues.size()):
		var lg: Dictionary = GameState.leagues[i]
		lg_opt.add_item("%02d. %s (%s)" % [i + 1, str(lg["name"]), str(lg["country"])], i)
		if str(lg["id"]) == _view_league_id:
			sel_i = i
	lg_opt.selected = sel_i
	lg_opt.item_selected.connect(func(idx: int) -> void:
		_view_league_id = str(GameState.leagues[idx]["id"])
		_queue_tab_render()
	)
	bar.add_child(lg_opt)

	# Precision Table Header Strip
	var rows: Array = GameState.standings.get(_view_league_id, [])
	var tbl := VBoxContainer.new()
	tbl.add_theme_constant_override("separation", 2)
	_content_vbox.add_child(tbl)

	var hdr_panel := PanelContainer.new()
	var hsb := ThemeManager.make_panel_style(ThemeManager.COL_BG_CARD, Color(0.133, 0.827, 0.933, 0.42), 2, 1)
	hsb.border_width_bottom = 2
	hsb.shadow_size = 0
	hsb.content_margin_left = 10
	hsb.content_margin_right = 10
	hsb.content_margin_top = 6
	hsb.content_margin_bottom = 6
	hdr_panel.add_theme_stylebox_override("panel", hsb)
	tbl.add_child(hdr_panel)

	var hdr_hb := HBoxContainer.new()
	hdr_hb.add_theme_constant_override("separation", 6)
	hdr_panel.add_child(hdr_hb)
	_add_tbl_cell(hdr_hb, "#", 34, HORIZONTAL_ALIGNMENT_CENTER, ThemeManager.COL_CYAN_BRIGHT, true, true)
	var club_hdr := _add_tbl_cell(hdr_hb, "KULÜP", 220, HORIZONTAL_ALIGNMENT_LEFT, ThemeManager.COL_CYAN_BRIGHT, true, false)
	club_hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for col_name in ["O", "G", "B", "M", "AV", "PUAN"]:
		_add_tbl_cell(hdr_hb, col_name, 48 if col_name != "PUAN" else 56, HORIZONTAL_ALIGNMENT_CENTER, ThemeManager.COL_CYAN_BRIGHT, true, true)

	for i in range(rows.size()):
		var r: Dictionary = rows[i]
		var cid: String = str(r["club_id"])
		var cdict: Dictionary = GameState.clubs.get(cid, {})
		var cname: String = str(cdict.get("name", cid))
		var is_me := (cid == GameState.player_club_id)
		var gd := int(r["gf"]) - int(r["ga"])
		var zone_col := ThemeManager.COL_CYAN_BRIGHT if is_me else (ThemeManager.COL_GREEN if i < 2 else (ThemeManager.COL_RED if i >= rows.size() - 3 else Color(0.22, 0.36, 0.48, 0.25)))

		var line := PanelContainer.new()
		var bg := Color(0.055, 0.19, 0.28, 0.96) if is_me else (ThemeManager.COL_ROW_EVEN if i % 2 == 0 else ThemeManager.COL_ROW_ODD)
		var lsb := ThemeManager.make_glass_card(zone_col, false, true, 2, bg)
		lsb.shadow_size = 0
		lsb.content_margin_top = 5
		lsb.content_margin_bottom = 5
		lsb.content_margin_left = 10
		lsb.content_margin_right = 10
		line.add_theme_stylebox_override("panel", lsb)

		var rhb := HBoxContainer.new()
		rhb.add_theme_constant_override("separation", 6)
		line.add_child(rhb)

		_add_tbl_cell(rhb, "%02d" % (i + 1), 34, HORIZONTAL_ALIGNMENT_CENTER, zone_col.lightened(0.22) if (is_me or i < 2 or i >= rows.size() - 3) else ThemeManager.COL_TEXT_MUTED, true, true)
		if not cdict.is_empty():
			rhb.add_child(ThemeManager.make_crest(Color("#" + str(cdict.get("primary", "22d3ee"))), Color("#" + str(cdict.get("secondary", "ffffff"))), str(cdict.get("short", "CLB")), 22))
		var cn_lbl := _add_tbl_cell(rhb, cname, 190, HORIZONTAL_ALIGNMENT_LEFT, Color.WHITE if is_me else ThemeManager.COL_TEXT, is_me, false)
		cn_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL

		_add_tbl_cell(rhb, str(int(r["p"])), 48, HORIZONTAL_ALIGNMENT_CENTER, ThemeManager.COL_TEXT_MUTED, false, true)
		_add_tbl_cell(rhb, str(int(r["w"])), 48, HORIZONTAL_ALIGNMENT_CENTER, ThemeManager.COL_GREEN_BRIGHT, false, true)
		_add_tbl_cell(rhb, str(int(r["d"])), 48, HORIZONTAL_ALIGNMENT_CENTER, ThemeManager.COL_TEXT_MUTED, false, true)
		_add_tbl_cell(rhb, str(int(r["l"])), 48, HORIZONTAL_ALIGNMENT_CENTER, ThemeManager.COL_RED, false, true)
		_add_tbl_cell(rhb, "%+d" % gd, 48, HORIZONTAL_ALIGNMENT_CENTER, ThemeManager.COL_GREEN_BRIGHT if gd > 0 else (ThemeManager.COL_RED if gd < 0 else ThemeManager.COL_TEXT_MUTED), false, true)
		_add_tbl_cell(rhb, str(int(r["pts"])), 56, HORIZONTAL_ALIGNMENT_CENTER, ThemeManager.COL_CYAN_BRIGHT if is_me else Color.WHITE, true, true)

		tbl.add_child(line)

	# Cup Brackets Summary
	_content_vbox.add_child(ThemeManager.make_section_header("ULUSAL KUPA & AVRUPA KUPASI", "ELEME TURLARI", ThemeManager.COL_GOLD))
	var cup_idx := 0
	for arr in [GameState.cup_rounds, GameState.euro_rounds]:
		for rd in arr:
			var cc := PanelContainer.new()
			var bg := ThemeManager.COL_ROW_EVEN if cup_idx % 2 == 0 else ThemeManager.COL_ROW_ODD
			var csb := ThemeManager.make_glass_card(ThemeManager.COL_GOLD, false, true, 3, bg)
			csb.shadow_size = 0
			csb.content_margin_top = 6
			csb.content_margin_bottom = 6
			cc.add_theme_stylebox_override("panel", csb)

			var r_lbl := Label.new()
			var txt := "%s (Hafta %d): " % [str(rd["name"]), int(rd["week"])]
			var parts: Array = []
			for m in rd["matches"]:
				var hn: String = str(GameState.clubs.get(m["home"], {}).get("short", "?"))
				var an: String = str(GameState.clubs.get(m["away"], {}).get("short", "?"))
				if bool(m["played"]):
					parts.append("%s %d-%d %s %s" % [hn, int(m["hg"]), int(m["ag"]), an, str(m.get("pen", ""))])
				else:
					parts.append("%s vs %s" % [hn, an])
			r_lbl.text = txt + "  |  ".join(parts)
			r_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			r_lbl.add_theme_font_override("font", ThemeManager.font_mono)
			r_lbl.add_theme_font_size_override("font_size", 11)
			r_lbl.add_theme_color_override("font_color", ThemeManager.COL_TEXT)
			cc.add_child(r_lbl)
			_content_vbox.add_child(cc)
			cup_idx += 1


func _add_tbl_cell(parent: HBoxContainer, txt: String, min_w: int, align: HorizontalAlignment, col: Color, is_bold: bool, use_mono: bool = false) -> Label:
	var l := Label.new()
	l.text = txt
	l.custom_minimum_size.x = min_w
	l.horizontal_alignment = align
	l.add_theme_font_override("font", ThemeManager.font_mono if use_mono else (ThemeManager.font_bold if is_bold else ThemeManager.font_regular))
	l.add_theme_font_size_override("font_size", 12 if use_mono else 13)
	l.add_theme_color_override("font_color", col)
	parent.add_child(l)
	return l


# ==============================================================================
# TAB 3: TRANSFER MARKET (OWN PLAYERS NEVER LISTED), FFP, SHORTLIST & SCOUT
# ==============================================================================
func _build_transfers_tab() -> void:
	var arch_tag := "KURT PAZARLIK -%7" if str(GameState.manager["archetype"]) == "Kurt Pazarlık" else "FFP / PSR"
	_content_vbox.add_child(ThemeManager.make_section_header("TRANSFER MARKETİ & FFP/PSR", arch_tag, ThemeManager.COL_CYAN_BRIGHT))

	var ffp_hb := HBoxContainer.new()
	ffp_hb.add_theme_constant_override("separation", 8)
	_content_vbox.add_child(ffp_hb)
	ffp_hb.add_child(ThemeManager.make_kpi_tile(ThemeManager.format_money(int(GameState.get_player_club()["budget"])), "TRANSFER BÜTÇESİ", ThemeManager.COL_GREEN))
	ffp_hb.add_child(ThemeManager.make_kpi_tile(ThemeManager.format_money(int(GameState.finances["transfer_net"])), "NET HARCAMA", ThemeManager.COL_CYAN))
	ffp_hb.add_child(ThemeManager.make_kpi_tile(ThemeManager.format_money(int(GameState.finances["ffp_limit"])), "FFP LİMİTİ", ThemeManager.COL_AMBER))
	ffp_hb.add_child(ThemeManager.make_kpi_tile(str(GameState.shortlist.size()), "TAKİP LİSTESİ", ThemeManager.COL_GOLD))

	# Filter Bar
	var fbar := HBoxContainer.new()
	fbar.add_theme_constant_override("separation", 8)
	_content_vbox.add_child(fbar)

	var s_ed := LineEdit.new()
	s_ed.text = _tf_search
	s_ed.placeholder_text = "Oyuncu veya kulüp ara..."
	s_ed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s_ed.custom_minimum_size.y = 42
	ThemeManager.configure_text_input(s_ed)
	s_ed.text_submitted.connect(func(t: String) -> void: _tf_search = t; _queue_tab_render())
	fbar.add_child(s_ed)

	var pos_opt := OptionButton.new()
	var pos_list := ["HEPSİ", "GK", "CB", "LB", "RB", "CDM", "CM", "CAM", "LW", "RW", "ST"]
	for i in range(pos_list.size()):
		pos_opt.add_item(pos_list[i], i)
		if pos_list[i] == _tf_pos:
			pos_opt.selected = i
	pos_opt.item_selected.connect(func(idx: int) -> void: _tf_pos = pos_list[idx]; _queue_tab_render())
	fbar.add_child(pos_opt)

	var free_cb := CheckButton.new()
	free_cb.text = "Serbest (€0)"
	free_cb.button_pressed = _tf_free_only
	free_cb.focus_mode = Control.FOCUS_NONE
	free_cb.toggled.connect(func(v: bool) -> void: _tf_free_only = v; _queue_tab_render())
	fbar.add_child(free_cb)

	var search_btn := Button.new()
	search_btn.text = "ARA"
	search_btn.custom_minimum_size = Vector2(82, 42)
	ThemeManager.style_primary_button(search_btn)
	search_btn.pressed.connect(func() -> void: _tf_search = s_ed.text; _queue_tab_render())
	fbar.add_child(search_btn)

	# Market List
	var market := GameState.get_transfer_market_players(_tf_search, _tf_pos, _tf_free_only, 25)
	var m_idx := 0
	for p in market:
		var pid: String = str(p["id"])
		var cname: String = str(GameState.clubs.get(p["club_id"], {}).get("name", "-"))
		var ask: int = int(p["ask_price"])
		var discount := 0.93 if str(GameState.manager["archetype"]) == "Kurt Pazarlık" else 1.0
		var buy_cost := 0 if bool(p["is_free"]) else int(float(ask) * 1.08 * discount)
		var loan_cost := int(float(ask) * 0.20 * discount)

		var card := PanelContainer.new()
		var bg := ThemeManager.COL_ROW_EVEN if m_idx % 2 == 0 else ThemeManager.COL_ROW_ODD
		var csb := ThemeManager.make_glass_card(ThemeManager.COL_GREEN if bool(p["is_free"]) else ThemeManager.COL_BORDER, false, true, 3, bg)
		csb.shadow_size = 0
		csb.content_margin_top = 6
		csb.content_margin_bottom = 6
		card.add_theme_stylebox_override("panel", csb)
		_content_vbox.add_child(card)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		card.add_child(hb)

		hb.add_child(ThemeManager.make_pill_badge(str(p["pos"]), ThemeManager.COL_CYAN, 0.16, 10, true))
		hb.add_child(ThemeManager.make_pill_badge("OVR %d" % int(p["ovr"]), ThemeManager.COL_GOLD if int(p["ovr"]) >= 80 else ThemeManager.COL_CYAN_BRIGHT, 0.18, 10, true))

		var info := Label.new()
		info.text = "%s (%d yaş) • POT %d • %s" % [str(p["name"]), int(p["age"]), int(p["pot"]), cname]
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_theme_font_size_override("font_size", 13)
		hb.add_child(info)

		var price_lbl := ThemeManager.make_mono_label(
			"SERBEST" if bool(p["is_free"]) else ThemeManager.format_money(buy_cost),
			12,
			ThemeManager.COL_GREEN_BRIGHT if bool(p["is_free"]) else Color.WHITE,
			HORIZONTAL_ALIGNMENT_RIGHT
		)
		price_lbl.custom_minimum_size.x = 84
		hb.add_child(price_lbl)

		var b_star := Button.new()
		b_star.text = "★" if GameState.shortlist.has(pid) else "☆"
		b_star.custom_minimum_size = Vector2(36, 36)
		b_star.focus_mode = Control.FOCUS_NONE
		b_star.pressed.connect(func() -> void: GameState.toggle_shortlist(pid))
		hb.add_child(b_star)

		var b_scout := Button.new()
		b_scout.text = "🔭"
		b_scout.custom_minimum_size = Vector2(36, 36)
		b_scout.focus_mode = Control.FOCUS_NONE
		b_scout.pressed.connect(func() -> void:
			var rep := GameState.generate_scout_report(pid)
			ThemeManager.show_toast(rep, "info")
		)
		hb.add_child(b_scout)

		var b_loan := Button.new()
		b_loan.text = "Kirala"
		b_loan.custom_minimum_size = Vector2(68, 36)
		b_loan.focus_mode = Control.FOCUS_NONE
		b_loan.pressed.connect(func() -> void:
			var r := GameState.negotiate_transfer(pid, loan_cost, true)
			ThemeManager.show_toast(str(r["msg"]), "success" if bool(r["ok"]) else "warn")
		)
		hb.add_child(b_loan)

		var b_buy := Button.new()
		b_buy.text = "Al"
		b_buy.custom_minimum_size = Vector2(62, 36)
		ThemeManager.style_primary_button(b_buy)
		b_buy.pressed.connect(func() -> void:
			var r := GameState.negotiate_transfer(pid, buy_cost, false)
			ThemeManager.show_toast(str(r["msg"]), "success" if bool(r["ok"]) else "warn")
		)
		hb.add_child(b_buy)
		m_idx += 1


# ==============================================================================
# TAB 4: YOUTH ACADEMY (WONDERKIDS), FACILITIES & FINANCES
# ==============================================================================
func _build_youth_facilities_tab() -> void:
	var club: Dictionary = GameState.get_player_club()
	var fac: Dictionary = club["facilities"]

	_content_vbox.add_child(ThemeManager.make_section_header("TESİS YÜKSELTMELERİ & FİNANS TABLOSU", "SEVİYE 1-5", ThemeManager.COL_CYAN_BRIGHT))
	var fac_hb := HBoxContainer.new()
	fac_hb.add_theme_constant_override("separation", 10)
	_content_vbox.add_child(fac_hb)

	var fac_defs := [
		["stadium", "🏟 Stadyum", "Bilet gelirini ve kapasiteyi (+4.500) artırır."],
		["training", "🏋 Antrenman Tesisi", "17-21 yaş oyuncu gelişim hızını artırır."],
		["youth", "🌱 Altyapı Akademisi", "Sezonluk regen wonderkid potansiyelini artırır."],
	]
	for fd in fac_defs:
		var fk: String = fd[0]
		var lvl: int = int(fac.get(fk, 1))
		var cost: int = lvl * 1800000
		var c := PanelContainer.new()
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.add_theme_stylebox_override("panel", ThemeManager.make_glass_card(ThemeManager.COL_CYAN, true, false, 4, Color(0.024, 0.051, 0.082, 0.96)))
		fac_hb.add_child(c)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 6)
		c.add_child(vb)
		var fh := HBoxContainer.new()
		vb.add_child(fh)
		var fl := ThemeManager.make_header_label(fd[1], 14, Color.WHITE)
		fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fh.add_child(fl)
		fh.add_child(ThemeManager.make_pill_badge("SV.%d/5" % lvl, ThemeManager.COL_CYAN_BRIGHT, 0.16, 10, true))
		vb.add_child(ThemeManager.make_stat_bar(float(lvl) * 20.0, ThemeManager.COL_CYAN_BRIGHT, 6))
		var dl := Label.new()
		dl.text = fd[2]
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.add_theme_font_size_override("font_size", 12)
		dl.add_theme_color_override("font_color", ThemeManager.COL_TEXT_MUTED)
		vb.add_child(dl)
		var up_btn := Button.new()
		up_btn.text = "Yükselt (%s)" % ThemeManager.format_money(cost) if lvl < 5 else "MAKSİMUM"
		up_btn.disabled = (lvl >= 5)
		ThemeManager.style_primary_button(up_btn)
		up_btn.pressed.connect(func() -> void: GameState.upgrade_facility(fk))
		vb.add_child(up_btn)

	# Structured Weekly Finance Ledger
	var inc := int(GameState.finances["sponsor_weekly"]) + int(GameState.finances["ticket_weekly"]) + int(GameState.finances["merch_weekly"])
	var exp := int(GameState.finances["wage_weekly"])
	var net := inc - exp
	_content_vbox.add_child(ThemeManager.make_section_header("HAFTALIK FİNANS BİLANÇOSU", "EURO (€)", ThemeManager.COL_GREEN if net >= 0 else ThemeManager.COL_RED))
	var fin_hb := HBoxContainer.new()
	fin_hb.add_theme_constant_override("separation", 8)
	_content_vbox.add_child(fin_hb)
	fin_hb.add_child(ThemeManager.make_kpi_tile("+" + ThemeManager.format_money(int(GameState.finances["sponsor_weekly"])), "SPONSORLUK", ThemeManager.COL_CYAN))
	fin_hb.add_child(ThemeManager.make_kpi_tile("+" + ThemeManager.format_money(int(GameState.finances["ticket_weekly"])), "BİLET GELİRİ", ThemeManager.COL_CYAN))
	fin_hb.add_child(ThemeManager.make_kpi_tile("+" + ThemeManager.format_money(int(GameState.finances["merch_weekly"])), "FORMA / ÜRÜN", ThemeManager.COL_CYAN))
	fin_hb.add_child(ThemeManager.make_kpi_tile("-" + ThemeManager.format_money(exp), "MAAŞ GİDERİ", ThemeManager.COL_AMBER))
	fin_hb.add_child(ThemeManager.make_kpi_tile(ThemeManager.format_money(net), "HAFTALIK NET", ThemeManager.COL_GREEN if net >= 0 else ThemeManager.COL_RED))

	# Youth Academy Prospects
	_content_vbox.add_child(ThemeManager.make_section_header("ALTYAPI AKADEMİSİ — REGEN WONDERKIDS", "%d ADAY" % GameState.youth_academy.size(), ThemeManager.COL_GOLD))
	if GameState.youth_academy.is_empty():
		var el := Label.new()
		el.text = "Tüm altyapı adayları A Takıma yükseltildi. Yeni sezon başında yeni regen yetenekler katılacak!"
		el.add_theme_color_override("font_color", ThemeManager.COL_TEXT_MUTED)
		_content_vbox.add_child(el)
	else:
		for i in range(GameState.youth_academy.size()):
			var yp: Dictionary = GameState.youth_academy[i]
			var yc := PanelContainer.new()
			var bg := ThemeManager.COL_ROW_EVEN if i % 2 == 0 else ThemeManager.COL_ROW_ODD
			var ysb := ThemeManager.make_glass_card(ThemeManager.COL_GOLD, false, true, 3, bg)
			ysb.shadow_size = 0
			ysb.content_margin_top = 6
			ysb.content_margin_bottom = 6
			yc.add_theme_stylebox_override("panel", ysb)
			_content_vbox.add_child(yc)
			var yhb := HBoxContainer.new()
			yhb.add_theme_constant_override("separation", 10)
			yc.add_child(yhb)
			yhb.add_child(ThemeManager.make_pill_badge(str(yp["pos"]), ThemeManager.COL_CYAN, 0.16, 10, true))
			yhb.add_child(ThemeManager.make_pill_badge("POT %d ⭐" % int(yp["pot"]), ThemeManager.COL_GOLD, 0.18, 10, true))
			var yl := Label.new()
			yl.text = "%s (%d yaş) • OVR %d  |  %s" % [
				str(yp["name"]), int(yp["age"]), int(yp["ovr"]), ThemeManager.format_money(int(yp["value"]))
			]
			yl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			yl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			yhb.add_child(yl)
			var prom := Button.new()
			prom.text = "A Takıma Yükselt"
			ThemeManager.style_success_button(prom)
			var yi: int = i
			prom.pressed.connect(func() -> void: GameState.promote_youth_player(yi))
			yhb.add_child(prom)


# ==============================================================================
# TAB 5: TRAINING (6 DAYS + SUNDAY REST) & MEDICAL CENTER
# ==============================================================================
func _build_training_medical_tab() -> void:
	_content_vbox.add_child(ThemeManager.make_section_header("HAFTALIK ANTRENMAN PROGRAMI", "6 GÜN + PAZAR", ThemeManager.COL_CYAN_BRIGHT))

	var int_hb := HBoxContainer.new()
	int_hb.add_theme_constant_override("separation", 8)
	_content_vbox.add_child(int_hb)
	var ints := ["Hafif (Yüksek Dinlenme)", "Dengeli (Önerilen)", "Yoğun (Hızlı Gelişim / +Risk)"]
	for i in range(ints.size()):
		var b := Button.new()
		b.text = ints[i]
		b.focus_mode = Control.FOCUS_NONE
		ThemeManager.style_pill_button(b, GameState.training_intensity == i)
		var ii: int = i
		b.pressed.connect(func() -> void: GameState.training_intensity = ii; _queue_tab_render())
		int_hb.add_child(b)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_content_vbox.add_child(grid)
	for td in GameState.TRAINING_DAYS:
		var c := PanelContainer.new()
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var is_sun := str(td["day"]) == "Pazar"
		c.add_theme_stylebox_override("panel", ThemeManager.make_glass_card(ThemeManager.COL_GREEN if is_sun else ThemeManager.COL_BORDER, true, false, 3, Color(0.026, 0.088, 0.072, 0.94) if is_sun else Color(0.024, 0.051, 0.082, 0.95)))
		var vb := VBoxContainer.new()
		c.add_child(vb)
		vb.add_child(ThemeManager.make_header_label(str(td["day"]).to_upper(), 13, ThemeManager.COL_GREEN_BRIGHT if is_sun else ThemeManager.COL_CYAN))
		var fl := Label.new()
		fl.text = str(td["focus"])
		fl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fl.add_theme_font_size_override("font_size", 12)
		fl.add_theme_color_override("font_color", ThemeManager.COL_TEXT_MUTED)
		vb.add_child(fl)
		grid.add_child(c)

	# Medical Center
	_content_vbox.add_child(ThemeManager.make_section_header("SAĞLIK MERKEZİ & REHABİLİTASYON", GameState.rehab_mode, ThemeManager.COL_AMBER))
	var reh_hb := HBoxContainer.new()
	reh_hb.add_theme_constant_override("separation", 10)
	_content_vbox.add_child(reh_hb)

	var b_safe := Button.new()
	b_safe.text = "Güvenli Rehabilitasyon (%0 Nüksetme)"
	b_safe.focus_mode = Control.FOCUS_NONE
	if GameState.rehab_mode == "SAFE":
		ThemeManager.style_success_button(b_safe)
	b_safe.pressed.connect(func() -> void: GameState.rehab_mode = "SAFE"; _queue_tab_render())
	reh_hb.add_child(b_safe)

	var b_heavy := Button.new()
	b_heavy.text = "Riskli Ağır Antrenman (%35 Hızlı • ~%18 Nüksetme)"
	b_heavy.focus_mode = Control.FOCUS_NONE
	if GameState.rehab_mode == "HEAVY":
		ThemeManager.style_danger_button(b_heavy)
	b_heavy.pressed.connect(func() -> void: GameState.rehab_mode = "HEAVY"; _queue_tab_render())
	reh_hb.add_child(b_heavy)

	var injured_list: Array = []
	for pid in GameState.get_player_club().get("squad", []):
		if GameState.players.has(pid) and int(GameState.players[pid]["injured_weeks"]) > 0:
			injured_list.append(GameState.players[pid])

	if injured_list.is_empty():
		var phys_card := PanelContainer.new()
		phys_card.add_theme_stylebox_override("panel", ThemeManager.make_glass_card(ThemeManager.COL_GREEN, false, true, 3, Color(0.025, 0.10, 0.08, 0.95)))
		var pl := Label.new()
		pl.text = "✅  Kadroda sakat oyuncu yok! Önleyici Fizyoterapi Aktif — Mevcut Sakatlık Riski: %s" % ("DÜŞÜK (%8)" if GameState.training_intensity < 2 else "ORTA (%18)")
		pl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pl.add_theme_font_override("font", ThemeManager.font_bold)
		phys_card.add_child(pl)
		_content_vbox.add_child(phys_card)
	else:
		for ip in injured_list:
			var ic := PanelContainer.new()
			ic.add_theme_stylebox_override("panel", ThemeManager.make_glass_card(ThemeManager.COL_RED, false, true, 3, Color(0.14, 0.04, 0.06, 0.95)))
			var il := Label.new()
			il.text = "🏥 %s (%s) — %s • Tahmini Dönüş: %d Hafta" % [str(ip["name"]), str(ip["pos"]), str(ip["injury_type"]), int(ip["injured_weeks"])]
			ic.add_child(il)
			_content_vbox.add_child(ic)


# ==============================================================================
# TAB 6: MANAGER STUDIO, BOARD CONFIDENCE & JOB OFFERS
# ==============================================================================
func _build_manager_board_tab() -> void:
	_content_vbox.add_child(ThemeManager.make_section_header("3D/2D MENAJER STÜDYOSU & YÖNETİM KURULU", str(GameState.manager["archetype"]).to_upper(), ThemeManager.COL_CYAN_BRIGHT))

	var mcard := PanelContainer.new()
	mcard.add_theme_stylebox_override("panel", ThemeManager.make_glass_card(ThemeManager.COL_CYAN, true, false, 4, Color(0.024, 0.051, 0.082, 0.96)))
	_content_vbox.add_child(mcard)
	var mhb := HBoxContainer.new()
	mhb.add_theme_constant_override("separation", 14)
	mcard.add_child(mhb)

	var studio_prev := ManagerStudioPreview.new()
	studio_prev.mode_3d = bool(GameState.manager.get("avatar_mode_3d", true))
	studio_prev.suit_color = Color(str(GameState.manager.get("suit_color", "#0e7490")))
	mhb.add_child(studio_prev)

	var mvb := VBoxContainer.new()
	mvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mvb.add_theme_constant_override("separation", 8)
	mhb.add_child(mvb)
	mvb.add_child(ThemeManager.make_header_label("%s — %s" % [str(GameState.manager["name"]), str(GameState.manager["archetype"])], 19, Color.WHITE))
	var ad := Label.new()
	ad.text = str(GameState.ARCHETYPE_DESC.get(GameState.manager["archetype"], ""))
	ad.add_theme_color_override("font_color", ThemeManager.COL_GREEN_BRIGHT)
	ad.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mvb.add_child(ad)

	var b_lbl := ThemeManager.make_mono_label(
		"YÖNETİM: %%%d  |  TARAFTAR: %%%d  |  HEDEF: İLK %d  |  PORTRE: %s" % [
			GameState.board_confidence, GameState.fan_satisfaction, GameState.board_target_rank,
			str(GameState.manager.get("photo_tag", "Varsayılan"))
		],
		11,
		ThemeManager.COL_CYAN
	)
	b_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mvb.add_child(b_lbl)

	var st_btns := HBoxContainer.new()
	st_btns.add_theme_constant_override("separation", 8)
	mvb.add_child(st_btns)

	var b_mode := Button.new()
	b_mode.text = "Görünüm: 3D" if studio_prev.mode_3d else "Görünüm: 2D"
	b_mode.custom_minimum_size.y = 40
	b_mode.focus_mode = Control.FOCUS_NONE
	b_mode.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		var next_3d := not studio_prev.mode_3d
		GameState.manager["avatar_mode_3d"] = next_3d
		studio_prev.set_mode_3d(next_3d)
		b_mode.text = "Görünüm: 3D" if studio_prev.mode_3d else "Görünüm: 2D"
	)
	st_btns.add_child(b_mode)

	var suit_lbl := Label.new()
	suit_lbl.text = "Takım Elbise:"
	suit_lbl.add_theme_font_override("font", ThemeManager.font_bold)
	suit_lbl.add_theme_font_size_override("font_size", 13)
	st_btns.add_child(suit_lbl)

	var suit_picker := ColorPickerButton.new()
	suit_picker.color = Color(str(GameState.manager.get("suit_color", "#0e7490")))
	suit_picker.edit_alpha = false
	suit_picker.custom_minimum_size = Vector2(54, 40)
	suit_picker.focus_mode = Control.FOCUS_NONE
	suit_picker.color_changed.connect(func(c: Color) -> void:
		GameState.manager["suit_color"] = "#" + c.to_html(false)
		studio_prev.set_suit_color(c)
	)
	st_btns.add_child(suit_picker)

	var b_photo := Button.new()
	b_photo.text = "📷 Fotoğraf Yükle / Kamera"
	b_photo.custom_minimum_size.y = 40
	b_photo.focus_mode = Control.FOCUS_NONE
	b_photo.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		if not OS.has_feature("web") and is_inside_tree():
			var fd := FileDialog.new()
			fd.file_mode = FileDialog.FILE_MODE_OPEN_FILE
			fd.access = FileDialog.ACCESS_FILESYSTEM
			fd.filters = PackedStringArray(["*.png, *.jpg, *.jpeg ; Menajer Fotoğrafı"])
			fd.size = Vector2i(620, 420)
			fd.file_selected.connect(func(path: String) -> void:
				GameState.manager["photo_tag"] = path.get_file()
				GameState.manager["photo_path"] = path
				var img := Image.load_from_file(path)
				if img != null and not img.is_empty():
					studio_prev.set_photo_texture(ImageTexture.create_from_image(img))
					studio_prev.set_mode_3d(false)
				ThemeManager.show_toast("Menajer fotoğrafı güncellendi: %s" % path.get_file(), "success")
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
			b_lbl.text = "YÖNETİM: %%%d  |  TARAFTAR: %%%d  |  HEDEF: İLK %d  |  PORTRE: %s" % [
				GameState.board_confidence, GameState.fan_satisfaction, GameState.board_target_rank, presets[next_i]
			]
			ThemeManager.show_toast("Menajer Stüdyo Portresi: %s" % presets[next_i], "info")
	)
	st_btns.add_child(b_photo)

	# 5 Save Slots Quick Bar
	_content_vbox.add_child(ThemeManager.make_section_header("5 KAYIT YUVASI", "ÇEVRİMDIŞI DEPOLAMA", ThemeManager.COL_CYAN))
	var save_hb := HBoxContainer.new()
	save_hb.add_theme_constant_override("separation", 8)
	_content_vbox.add_child(save_hb)
	for s_i in range(1, GameState.SAVE_SLOT_COUNT + 1):
		var sb := Button.new()
		sb.text = "💾 Yuva 0%d" % s_i
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.custom_minimum_size.y = 42
		sb.focus_mode = Control.FOCUS_NONE
		ThemeManager.attach_button_fx(sb)
		var slot_num: int = s_i
		sb.pressed.connect(func() -> void: GameState.save_to_slot(slot_num))
		save_hb.add_child(sb)

	if GameState.fired:
		_content_vbox.add_child(ThemeManager.make_section_header("YENİ KULÜP TEKLİFLERİ", "İŞ TEKLİFİ", ThemeManager.COL_AMBER))
		for cid in GameState.job_offers:
			var oc: Dictionary = GameState.clubs[cid]
			var jb := Button.new()
			jb.text = "%s Teklifini Kabul Et (Bütçe: %s)" % [str(oc["name"]), ThemeManager.format_money(int(oc["budget"]))]
			ThemeManager.style_primary_button(jb)
			var target_cid: String = cid
			jb.pressed.connect(func() -> void: GameState.accept_job_offer(target_cid))
			_content_vbox.add_child(jb)


class _DraggableSquadBtn extends Button:
	signal dropped_on_player(from_pid: String, to_pid: String)
	var player_id: String = ""
	var player_label: String = ""

	func _get_drag_data(_at_position: Vector2) -> Variant:
		if player_id.is_empty():
			return null
		var prev := PanelContainer.new()
		prev.add_theme_stylebox_override("panel", ThemeManager.make_panel_style(Color(0.04, 0.24, 0.34, 0.98), ThemeManager.COL_CYAN_BRIGHT, 3, 2))
		var lbl := Label.new()
		lbl.text = "⇄ " + player_label
		lbl.add_theme_font_override("font", ThemeManager.font_bold)
		lbl.add_theme_font_size_override("font_size", 13)
		prev.add_child(lbl)
		set_drag_preview(prev)
		return {"type": "squad_player", "pid": player_id}

	func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
		return data is Dictionary and str(data.get("type", "")) == "squad_player" and str(data.get("pid", "")) != player_id

	func _drop_data(_at_position: Vector2, data: Variant) -> void:
		if data is Dictionary and data.has("pid"):
			dropped_on_player.emit(str(data["pid"]), player_id)


class _HeroBackdrop extends Control:
	var bg_tex: Texture2D = null

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 1.0 or h <= 1.0:
			return

		# Night stadium photo cropped toward the lit pitch & stands on the right
		if bg_tex != null:
			var ts := bg_tex.get_size()
			if ts.x > 0.0 and ts.y > 0.0:
				var sc := maxf(w / ts.x, h / ts.y) * 1.12
				var dw := ts.x * sc
				var dh := ts.y * sc
				var dx := (w - dw) * 0.5 + w * 0.08
				var dy := (h - dh) * 0.58
				draw_texture_rect(bg_tex, Rect2(dx, dy, dw, dh), false, Color(0.86, 0.94, 1.0, 0.72))

		# Smooth left-to-right dark petrol-slate gradient so club names & form stay razor sharp
		var c_left := Color(0.038, 0.082, 0.138, 0.94)
		var c_mid := Color(0.038, 0.082, 0.138, 0.76)
		var c_right := Color(0.030, 0.072, 0.118, 0.34)
		draw_polygon(
			PackedVector2Array([Vector2(0, 0), Vector2(w * 0.48, 0), Vector2(w * 0.48, h), Vector2(0, h)]),
			PackedColorArray([c_left, c_mid, c_mid, c_left])
		)
		draw_polygon(
			PackedVector2Array([Vector2(w * 0.48, 0), Vector2(w, 0), Vector2(w, h), Vector2(w * 0.48, h)]),
			PackedColorArray([c_mid, c_right, c_right, c_mid])
		)

		# Subtle emerald pitch bounce light at bottom-right & cyan top hairline sheen
		var pitch_glow := Color(0.10, 0.58, 0.34, 0.16)
		var glow_clear := Color(0.10, 0.58, 0.34, 0.0)
		draw_polygon(
			PackedVector2Array([Vector2(w * 0.55, h * 0.50), Vector2(w, h * 0.50), Vector2(w, h), Vector2(w * 0.55, h)]),
			PackedColorArray([glow_clear, glow_clear, pitch_glow, glow_clear])
		)
		draw_line(Vector2(0.0, 1.0), Vector2(w, 1.0), Color(0.45, 0.88, 1.0, 0.22), 1.0)

