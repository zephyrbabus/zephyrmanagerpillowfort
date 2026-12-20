extends Control

## ZEPHYR MANAGER 27 — TV-Grade Broadcast Live 3D/2D Match Engine Screen
## Native C++ Console Broadcast HUD: Team-Colored Scorebug, Tabular Clock & Telemetry,
## 1x/2x/4x Speed Pills, Highlights/Full Match, 4 3D Cameras (hidden in 2D), Smart Subs & Dressing Room Talks.

var engine: MatchEngine
var renderer: MatchPitchRenderer
var speed_mult: float = 1.0
var highlights_only: bool = false
var _last_phase: String = ""
var _active_side_tab: int = 0

var _score_pill_lbl: Label
var _home_short_lbl: Label
var _away_short_lbl: Label
var _min_lbl: Label
var _live_dot: ColorRect
var _speed_btns: Dictionary = {}
var _cam_btns: Array = []
var _hl_btn: Button
var _cam_box: HBoxContainer
var _mode2d_badge: PanelContainer
var _toggle_3d_btn: Button
var _mute_btn: Button

# Visual Broadcast Telemetry controls
var _poss_h_lbl: Label
var _poss_a_lbl: Label
var _poss_bar_h: ColorRect
var _poss_bar_a: ColorRect
var _xg_val_lbl: Label
var _shots_val_lbl: Label
var _pass_val_lbl: Label
var _misc_val_lbl: Label
var _motm_lbl: Label

var _b_comm_tab: Button
var _b_rat_tab: Button
var _comm_scroll: ScrollContainer
var _rat_scroll: ScrollContainer
var _comm_vbox: VBoxContainer
var _rat_vbox: VBoxContainer
var _subs_hbox: HBoxContainer

var _overlay_backdrop: ColorRect
var _overlay_panel: PanelContainer
var _overlay_title: Label
var _overlay_desc: Label
var _overlay_btns: VBoxContainer


func _ready() -> void:
	theme = ThemeManager.app_theme
	AudioManager.play_match_crowd()
	if not GameState.career_active:
		GameState.start_new_career("c_001", ["tr_1"], "Teknik Direktör", "Taktik Dehası")
	if GameState.pending_match.is_empty():
		GameState.prepare_next_match()

	engine = MatchEngine.new()
	var fx: Dictionary = GameState.pending_match
	engine.setup_match(str(fx["home"]), str(fx["away"]), bool(fx.get("knockout", false)))
	_build_ui()
	renderer.bind_engine(engine)
	_show_dressing_room_overlay("PRE_MATCH")


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = ThemeManager.COL_BG_DEEP
	add_child(bg)

	var safe := MarginContainer.new()
	safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	safe.add_theme_constant_override("margin_left", 12)
	safe.add_theme_constant_override("margin_right", 12)
	safe.add_theme_constant_override("margin_top", 8)
	safe.add_theme_constant_override("margin_bottom", 8)
	add_child(safe)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 8)
	safe.add_child(root_vb)

	# 1. TOP TV BROADCAST SCOREBUG & CONTROLS BAR
	var sb_card := PanelContainer.new()
	var sb_style := ThemeManager.make_glass_card(Color(0.133, 0.827, 0.933, 0.36), true, false, 4, Color(0.024, 0.051, 0.082, 0.98))
	sb_style.border_width_bottom = 1
	sb_style.content_margin_left = 10
	sb_style.content_margin_right = 10
	sb_style.content_margin_top = 6
	sb_style.content_margin_bottom = 6
	sb_card.add_theme_stylebox_override("panel", sb_style)
	root_vb.add_child(sb_card)

	var sb_hb := HBoxContainer.new()
	sb_hb.add_theme_constant_override("separation", 7)
	sb_card.add_child(sb_hb)

	# TV-Grade Broadcast Scorebug with Team Color Accent Bars
	var hc: Dictionary = engine.home_club
	var ac: Dictionary = engine.away_club
	var home_col := Color("#" + str(hc["primary"]))
	var away_col := Color("#" + str(ac["primary"]))

	var bug_card := PanelContainer.new()
	var bug_sb := ThemeManager.make_panel_style(Color(0.016, 0.036, 0.064, 0.99), Color(0.133, 0.827, 0.933, 0.44), 3, 1)
	bug_sb.shadow_size = 0
	bug_sb.content_margin_left = 6
	bug_sb.content_margin_right = 6
	bug_sb.content_margin_top = 3
	bug_sb.content_margin_bottom = 3
	bug_card.add_theme_stylebox_override("panel", bug_sb)
	sb_hb.add_child(bug_card)

	var bug_hb := HBoxContainer.new()
	bug_hb.add_theme_constant_override("separation", 7)
	bug_card.add_child(bug_hb)

	var h_bar := ColorRect.new()
	h_bar.custom_minimum_size = Vector2(4, 28)
	h_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h_bar.color = home_col
	bug_hb.add_child(h_bar)

	bug_hb.add_child(ThemeManager.make_crest(home_col, Color("#" + str(hc["secondary"])), str(hc["short"]), 28))
	_home_short_lbl = ThemeManager.make_header_label(str(hc["short"]), 15, Color.WHITE)
	_home_short_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	bug_hb.add_child(_home_short_lbl)

	var sc_pill := PanelContainer.new()
	var sc_sb := ThemeManager.make_pill_style(Color(0.035, 0.22, 0.32, 0.98), ThemeManager.COL_CYAN_BRIGHT, 2)
	sc_sb.content_margin_left = 11
	sc_sb.content_margin_right = 11
	sc_sb.content_margin_top = 2
	sc_sb.content_margin_bottom = 2
	sc_pill.add_theme_stylebox_override("panel", sc_sb)
	_score_pill_lbl = ThemeManager.make_mono_label("0 - 0", 18, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_score_pill_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	sc_pill.add_child(_score_pill_lbl)
	bug_hb.add_child(sc_pill)

	_away_short_lbl = ThemeManager.make_header_label(str(ac["short"]), 15, Color.WHITE)
	_away_short_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	bug_hb.add_child(_away_short_lbl)
	bug_hb.add_child(ThemeManager.make_crest(away_col, Color("#" + str(ac["secondary"])), str(ac["short"]), 28))

	var a_bar := ColorRect.new()
	a_bar.custom_minimum_size = Vector2(4, 28)
	a_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	a_bar.color = away_col
	bug_hb.add_child(a_bar)

	# Live Minute Clock Badge (Tabular Mono)
	var min_pill := PanelContainer.new()
	min_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var msb := ThemeManager.make_pill_style(Color(0.025, 0.088, 0.145, 0.96), Color(0.133, 0.827, 0.933, 0.45), 2)
	msb.border_width_left = 2
	min_pill.add_theme_stylebox_override("panel", msb)
	sb_hb.add_child(min_pill)
	var min_hb := HBoxContainer.new()
	min_hb.add_theme_constant_override("separation", 6)
	min_pill.add_child(min_hb)
	_live_dot = ColorRect.new()
	_live_dot.custom_minimum_size = Vector2(7, 7)
	_live_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_live_dot.color = ThemeManager.COL_GREEN_BRIGHT
	min_hb.add_child(_live_dot)
	_min_lbl = ThemeManager.make_mono_label("00' • MAÇ ÖNÜ", 12, ThemeManager.COL_CYAN_BRIGHT)
	_min_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	min_hb.add_child(_min_lbl)

	var top_sp := Control.new()
	top_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sb_hb.add_child(top_sp)

	# Speed Buttons 1x / 2x / 4x
	for spd in [1.0, 2.0, 4.0]:
		var b := Button.new()
		b.text = "%dx" % int(spd)
		b.custom_minimum_size = Vector2(42, 38)
		b.add_theme_font_override("font", ThemeManager.font_mono)
		ThemeManager.style_pill_button(b, is_equal_approx(speed_mult, spd))
		ThemeManager.attach_button_fx(b)
		var s_val: float = spd
		b.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click")
			speed_mult = s_val
			_sync_speed_buttons()
			ThemeManager.show_toast("Maç hızı: %dx" % int(s_val), "info")
		)
		sb_hb.add_child(b)
		_speed_btns[spd] = b

	_hl_btn = Button.new()
	_hl_btn.text = "Tam Maç"
	_hl_btn.custom_minimum_size = Vector2(94, 38)
	ThemeManager.style_pill_button(_hl_btn, false, ThemeManager.COL_AMBER)
	ThemeManager.attach_button_fx(_hl_btn)
	_hl_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		highlights_only = not highlights_only
		_hl_btn.text = "Önemli Anlar" if highlights_only else "Tam Maç"
		ThemeManager.style_pill_button(_hl_btn, highlights_only, ThemeManager.COL_AMBER)
	)
	sb_hb.add_child(_hl_btn)

	# 4 3D Camera Buttons (HIDDEN in 2D Mod)
	_cam_box = HBoxContainer.new()
	_cam_box.add_theme_constant_override("separation", 4)
	sb_hb.add_child(_cam_box)
	var cam_names := ["Yayın", "Taktik", "Kale", "Drone"]
	for i in range(cam_names.size()):
		var cb := Button.new()
		cb.text = cam_names[i]
		cb.custom_minimum_size = Vector2(54, 38)
		ThemeManager.style_pill_button(cb, i == 0)
		ThemeManager.attach_button_fx(cb)
		var ci: int = i
		cb.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click")
			renderer.set_camera_preset(ci)
			_sync_cam_buttons(ci)
		)
		_cam_box.add_child(cb)
		_cam_btns.append(cb)

	_mode2d_badge = ThemeManager.make_pill_badge("2D MOD", ThemeManager.COL_AMBER, 0.20, 10, true)
	sb_hb.add_child(_mode2d_badge)

	_toggle_3d_btn = Button.new()
	_toggle_3d_btn.text = "2D Mod"
	_toggle_3d_btn.custom_minimum_size = Vector2(72, 38)
	ThemeManager.style_pill_button(_toggle_3d_btn, false, ThemeManager.COL_CYAN)
	ThemeManager.attach_button_fx(_toggle_3d_btn)
	_toggle_3d_btn.pressed.connect(_on_toggle_3d)
	sb_hb.add_child(_toggle_3d_btn)

	# Stadium Audio Mute Toggle
	_mute_btn = Button.new()
	_mute_btn.text = "🔇" if AudioManager.muted else "🔊"
	_mute_btn.tooltip_text = "Stadyum Sesini Aç/Kapat"
	_mute_btn.custom_minimum_size = Vector2(38, 38)
	ThemeManager.style_pill_button(_mute_btn, not AudioManager.muted, ThemeManager.COL_GREEN)
	ThemeManager.attach_button_fx(_mute_btn)
	_mute_btn.pressed.connect(func() -> void:
		AudioManager.set_muted(not AudioManager.muted)
		_mute_btn.text = "🔇" if AudioManager.muted else "🔊"
		ThemeManager.style_pill_button(_mute_btn, not AudioManager.muted, ThemeManager.COL_GREEN)
		GameState.save_global_settings()
	)
	sb_hb.add_child(_mute_btn)

	# 2. MAIN MATCH AREA: Left Pitch Renderer + Right Broadcast Telemetry Console
	var main_hb := HBoxContainer.new()
	main_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_hb.add_theme_constant_override("separation", 9)
	root_vb.add_child(main_hb)

	var pitch_card := PanelContainer.new()
	pitch_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pitch_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var p_sb := ThemeManager.make_panel_style(Color(0.016, 0.038, 0.068, 1.0), Color(0.133, 0.827, 0.933, 0.36), 4, 1)
	p_sb.content_margin_left = 3
	p_sb.content_margin_right = 3
	p_sb.content_margin_top = 3
	p_sb.content_margin_bottom = 3
	pitch_card.add_theme_stylebox_override("panel", p_sb)
	main_hb.add_child(pitch_card)

	renderer = MatchPitchRenderer.new()
	renderer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pitch_card.add_child(renderer)

	# Right Broadcast Telemetry Console
	var side_card := PanelContainer.new()
	side_card.custom_minimum_size.x = 342
	side_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side_card.add_theme_stylebox_override("panel", ThemeManager.make_glass_card(Color(0.133, 0.827, 0.933, 0.30), true, false, 4, Color(0.024, 0.051, 0.082, 0.96)))
	main_hb.add_child(side_card)

	var side_vb := VBoxContainer.new()
	side_vb.add_theme_constant_override("separation", 7)
	side_card.add_child(side_vb)

	side_vb.add_child(ThemeManager.make_section_header("CANLI MAÇ TELEMETRİSİ", "60 FPS", ThemeManager.COL_CYAN))

	# Possession Split Bar (uses team colors if distinct, else cyan/amber)
	var bar_col_h := home_col.lightened(0.12)
	var bar_col_a := away_col.lightened(0.12)
	if Vector3(bar_col_h.r, bar_col_h.g, bar_col_h.b).distance_to(Vector3(bar_col_a.r, bar_col_a.g, bar_col_a.b)) < 0.35:
		bar_col_h = ThemeManager.COL_CYAN_BRIGHT
		bar_col_a = ThemeManager.COL_AMBER

	var poss_hb := HBoxContainer.new()
	side_vb.add_child(poss_hb)
	_poss_h_lbl = ThemeManager.make_mono_label("%50", 12, bar_col_h.lightened(0.18))
	poss_hb.add_child(_poss_h_lbl)
	var poss_mid := Label.new()
	poss_mid.text = "TOPLA OYNAMA"
	poss_mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	poss_mid.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	poss_mid.add_theme_font_override("font", ThemeManager.font_bold)
	poss_mid.add_theme_font_size_override("font_size", 11)
	poss_mid.add_theme_color_override("font_color", ThemeManager.COL_TEXT_MUTED)
	poss_hb.add_child(poss_mid)
	_poss_a_lbl = ThemeManager.make_mono_label("%50", 12, bar_col_a.lightened(0.18), HORIZONTAL_ALIGNMENT_RIGHT)
	poss_hb.add_child(_poss_a_lbl)

	var bar_hb := HBoxContainer.new()
	bar_hb.custom_minimum_size.y = 7
	bar_hb.add_theme_constant_override("separation", 2)
	side_vb.add_child(bar_hb)
	_poss_bar_h = ColorRect.new()
	_poss_bar_h.color = bar_col_h
	_poss_bar_h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_poss_bar_h.size_flags_stretch_ratio = 0.5
	bar_hb.add_child(_poss_bar_h)
	_poss_bar_a = ColorRect.new()
	_poss_bar_a.color = bar_col_a
	_poss_bar_a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_poss_bar_a.size_flags_stretch_ratio = 0.5
	bar_hb.add_child(_poss_bar_a)

	# Structured Tabular Stat Rows Card
	var st_box := PanelContainer.new()
	var st_sb := ThemeManager.make_panel_style(Color(0.018, 0.042, 0.072, 0.96), Color(0.133, 0.827, 0.933, 0.22), 3, 1)
	st_sb.shadow_size = 0
	st_sb.content_margin_left = 10
	st_sb.content_margin_right = 10
	st_sb.content_margin_top = 6
	st_sb.content_margin_bottom = 6
	st_box.add_theme_stylebox_override("panel", st_sb)
	side_vb.add_child(st_box)

	var st_vb := VBoxContainer.new()
	st_vb.add_theme_constant_override("separation", 4)
	st_box.add_child(st_vb)

	_xg_val_lbl = _add_stat_row(st_vb, "Gol Beklentisi (xG)")
	_shots_val_lbl = _add_stat_row(st_vb, "Şut (İsabetli)")
	_pass_val_lbl = _add_stat_row(st_vb, "Pas İsabeti")
	st_vb.add_child(ThemeManager.make_accent_divider(Color(0.133, 0.827, 0.933, 0.16)))
	_misc_val_lbl = ThemeManager.make_mono_label("", 10, ThemeManager.COL_TEXT_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	st_vb.add_child(_misc_val_lbl)

	# MOTM Broadcast Highlight Strip
	var motm_card := PanelContainer.new()
	var motm_sb := ThemeManager.make_pill_style(Color(0.28, 0.19, 0.03, 0.36), ThemeManager.COL_GOLD, 2)
	motm_sb.border_width_left = 3
	motm_card.add_theme_stylebox_override("panel", motm_sb)
	side_vb.add_child(motm_card)
	_motm_lbl = ThemeManager.make_mono_label("⭐ MOTM: -", 11, ThemeManager.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	motm_card.add_child(_motm_lbl)

	# Segmented Tabs: Commentary vs Ratings
	var side_hdr_hb := HBoxContainer.new()
	side_hdr_hb.add_theme_constant_override("separation", 5)
	side_vb.add_child(side_hdr_hb)
	_b_comm_tab = Button.new()
	_b_comm_tab.text = "Canlı Anlatım"
	_b_comm_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_b_comm_tab.custom_minimum_size.y = 34
	ThemeManager.style_pill_button(_b_comm_tab, true)
	side_hdr_hb.add_child(_b_comm_tab)
	_b_rat_tab = Button.new()
	_b_rat_tab.text = "Puanlar (1-10)"
	_b_rat_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_b_rat_tab.custom_minimum_size.y = 34
	ThemeManager.style_pill_button(_b_rat_tab, false)
	side_hdr_hb.add_child(_b_rat_tab)

	_comm_scroll = ScrollContainer.new()
	_comm_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side_vb.add_child(_comm_scroll)
	_comm_vbox = VBoxContainer.new()
	_comm_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_comm_vbox.add_theme_constant_override("separation", 4)
	_comm_scroll.add_child(_comm_vbox)

	_rat_scroll = ScrollContainer.new()
	_rat_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rat_scroll.visible = false
	side_vb.add_child(_rat_scroll)
	_rat_vbox = VBoxContainer.new()
	_rat_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rat_vbox.add_theme_constant_override("separation", 3)
	_rat_scroll.add_child(_rat_vbox)

	_b_comm_tab.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		_active_side_tab = 0
		_comm_scroll.visible = true
		_rat_scroll.visible = false
		ThemeManager.style_pill_button(_b_comm_tab, true)
		ThemeManager.style_pill_button(_b_rat_tab, false)
	)
	_b_rat_tab.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		_active_side_tab = 1
		_comm_scroll.visible = false
		_rat_scroll.visible = true
		ThemeManager.style_pill_button(_b_comm_tab, false)
		ThemeManager.style_pill_button(_b_rat_tab, true)
		_refresh_ratings_panel()
	)

	# 3. BOTTOM SMART SUBSTITUTION SUGGESTIONS DOCK
	var sub_card := PanelContainer.new()
	sub_card.custom_minimum_size.y = 54
	sub_card.add_theme_stylebox_override("panel", ThemeManager.make_glass_card(Color(0.133, 0.827, 0.933, 0.28), false, true, 3, Color(0.024, 0.051, 0.082, 0.96)))
	root_vb.add_child(sub_card)
	_subs_hbox = HBoxContainer.new()
	_subs_hbox.add_theme_constant_override("separation", 10)
	sub_card.add_child(_subs_hbox)

	# 4. DRESSING ROOM TALK OVERLAY (Backdrop Dim + Centered Precision Modal)
	_overlay_backdrop = ColorRect.new()
	_overlay_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay_backdrop.color = Color(0.012, 0.025, 0.045, 0.74)
	add_child(_overlay_backdrop)

	_overlay_panel = PanelContainer.new()
	_overlay_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_overlay_panel.offset_left = -310
	_overlay_panel.offset_right = 310
	_overlay_panel.offset_top = -188
	_overlay_panel.offset_bottom = 188
	_overlay_panel.add_theme_stylebox_override("panel", ThemeManager.make_hero_card(ThemeManager.COL_CYAN_BRIGHT, 5))
	add_child(_overlay_panel)

	var ov_vb := VBoxContainer.new()
	ov_vb.add_theme_constant_override("separation", 10)
	_overlay_panel.add_child(ov_vb)
	_overlay_title = ThemeManager.make_header_label("SOYUNMA ODASI", 21, ThemeManager.COL_CYAN_BRIGHT)
	_overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ov_vb.add_child(_overlay_title)
	ov_vb.add_child(ThemeManager.make_accent_divider(Color(0.133, 0.827, 0.933, 0.36)))
	_overlay_desc = Label.new()
	_overlay_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_overlay_desc.add_theme_color_override("font_color", ThemeManager.COL_TEXT_MUTED)
	ov_vb.add_child(_overlay_desc)
	_overlay_btns = VBoxContainer.new()
	_overlay_btns.add_theme_constant_override("separation", 8)
	ov_vb.add_child(_overlay_btns)

	_sync_3d_ui_visibility()


func _add_stat_row(parent: VBoxContainer, label_txt: String) -> Label:
	var hb := HBoxContainer.new()
	parent.add_child(hb)
	var l := Label.new()
	l.text = label_txt
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", ThemeManager.COL_TEXT_MUTED)
	hb.add_child(l)
	var v := ThemeManager.make_mono_label("0 — 0", 12, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	hb.add_child(v)
	return v


func _sync_speed_buttons() -> void:
	for k in _speed_btns.keys():
		var b: Button = _speed_btns[k]
		if is_instance_valid(b):
			ThemeManager.style_pill_button(b, is_equal_approx(float(k), speed_mult))


func _sync_cam_buttons(active_i: int) -> void:
	for i in range(_cam_btns.size()):
		var b: Button = _cam_btns[i]
		if is_instance_valid(b):
			ThemeManager.style_pill_button(b, i == active_i)


func _on_toggle_3d() -> void:
	AudioManager.play_sfx("ui_click")
	renderer.set_mode_3d(not renderer.mode_3d)
	_sync_3d_ui_visibility()


func _sync_3d_ui_visibility() -> void:
	var is_3d := renderer.mode_3d
	_cam_box.visible = is_3d
	_mode2d_badge.visible = not is_3d
	_toggle_3d_btn.text = "2D Mod" if is_3d else "3D Mod"


func _process(delta: float) -> void:
	if engine == null or not is_inside_tree():
		return
	var eff_speed := speed_mult
	if highlights_only and not engine._highlight_active and engine.phase in ["FIRST_HALF", "SECOND_HALF"]:
		eff_speed = maxf(speed_mult, 4.5)

	engine.step(delta, eff_speed)
	AudioManager.set_crowd_excitement(engine.crowd_excitement)
	if not engine.last_event_sfx.is_empty():
		AudioManager.play_sfx(engine.last_event_sfx)

	if _live_dot != null:
		var playing := engine.phase in ["FIRST_HALF", "SECOND_HALF", "EXTRA_TIME"]
		_live_dot.color = ThemeManager.COL_GREEN_BRIGHT if playing else ThemeManager.COL_AMBER
		_live_dot.modulate.a = (0.45 + 0.55 * absf(sin(Time.get_ticks_msec() * 0.005))) if playing else 0.9

	_update_hud()

	if engine.phase != _last_phase:
		_last_phase = engine.phase
		if engine.phase in ["HALF_TIME", "FULL_TIME"]:
			_show_dressing_room_overlay(engine.phase)


func _update_hud() -> void:
	if not is_inside_tree() or engine == null:
		return
	var pen_s := (" (%s)" % engine.pen_text) if not engine.pen_text.is_empty() else ""
	_score_pill_lbl.text = "%d - %d%s" % [engine.home_goals, engine.away_goals, pen_s]
	_min_lbl.text = "%02d' • %s" % [int(engine.minute), _phase_tr(engine.phase)]

	var poss := engine.get_possession_pct()
	var s: Dictionary = engine.stats
	var h_pass_pct := int(round(float(s["home_passes_ok"]) * 100.0 / float(maxi(1, int(s["home_passes"])))))
	var a_pass_pct := int(round(float(s["away_passes_ok"]) * 100.0 / float(maxi(1, int(s["away_passes"])))))
	var motm := engine.get_motm()

	_poss_h_lbl.text = "%%%d" % poss.x
	_poss_a_lbl.text = "%%%d" % poss.y
	_poss_bar_h.size_flags_stretch_ratio = maxf(0.08, float(poss.x) / 100.0)
	_poss_bar_a.size_flags_stretch_ratio = maxf(0.08, float(poss.y) / 100.0)
	_xg_val_lbl.text = "%.2f — %.2f" % [float(s["home_xg"]), float(s["away_xg"])]
	_shots_val_lbl.text = "%d(%d) — %d(%d)" % [int(s["home_shots"]), int(s["home_sot"]), int(s["away_shots"]), int(s["away_sot"])]
	_pass_val_lbl.text = "%%%d — %%%d" % [h_pass_pct, a_pass_pct]
	_misc_val_lbl.text = "KRN %d-%d • OFS %d-%d • FAL %d-%d • KRM %d-%d" % [
		int(s["home_corners"]), int(s["away_corners"]), int(s["home_offsides"]), int(s["away_offsides"]),
		int(s.get("home_fouls", 0)), int(s.get("away_fouls", 0)), int(s.get("home_reds", 0)), int(s.get("away_reds", 0))
	]
	_motm_lbl.text = "⭐ MOTM: %s (%.1f)" % [str(motm.get("name", "-")), float(motm.get("rating", 6.5))]

	if _comm_vbox.get_child_count() != engine.commentary.size():
		for c in _comm_vbox.get_children():
			c.queue_free()
		var c_idx := 0
		for ev in engine.commentary:
			var k: String = str(ev["kind"])
			var accent := ThemeManager.COL_GREEN if k == "goal" else (ThemeManager.COL_AMBER if k == "warn" else (ThemeManager.COL_CYAN if k == "save" else Color(0.25, 0.42, 0.56, 0.50)))
			var ec := PanelContainer.new()
			var bg := ThemeManager.COL_ROW_EVEN if c_idx % 2 == 0 else ThemeManager.COL_ROW_ODD
			var esb := ThemeManager.make_glass_card(accent, false, true, 2, bg)
			esb.shadow_size = 0
			esb.content_margin_left = 8
			esb.content_margin_right = 8
			esb.content_margin_top = 4
			esb.content_margin_bottom = 4
			ec.add_theme_stylebox_override("panel", esb)
			var l := Label.new()
			l.text = str(ev["text"])
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.add_theme_font_size_override("font_size", 12)
			l.add_theme_color_override("font_color", ThemeManager.COL_GREEN_BRIGHT if k == "goal" else (ThemeManager.COL_AMBER if k == "warn" else (ThemeManager.COL_CYAN_BRIGHT if k == "save" else ThemeManager.COL_TEXT)))
			ec.add_child(l)
			_comm_vbox.add_child(ec)
			c_idx += 1

	if Engine.get_process_frames() % 30 == 0:
		_refresh_smart_subs()
		_refresh_ratings_panel()


func _refresh_ratings_panel() -> void:
	if not is_inside_tree() or _rat_vbox == null or not is_instance_valid(_rat_vbox) or not _rat_scroll.visible or engine == null:
		return
	for c in _rat_vbox.get_children():
		c.queue_free()
	var my_xi: Array = engine.home_players if engine.player_is_home else engine.away_players
	var r_idx := 0
	for p in my_xi:
		var r_val := clampf(float(p.get("rating", 6.5)), 1.0, 10.0)
		var fit_v := int(round(float(p.get("fitness", 100.0))))
		var card_s := " 🟥" if bool(p.get("sent_off", false)) else (" 🟨" if int(p.get("yellow", 0)) > 0 else "")
		var g_s := " ⚽%d" % int(p.get("goals", 0)) if int(p.get("goals", 0)) > 0 else ""

		var row := PanelContainer.new()
		var bg := ThemeManager.COL_ROW_EVEN if r_idx % 2 == 0 else ThemeManager.COL_ROW_ODD
		var rsb := ThemeManager.make_panel_style(bg, Color(0.133, 0.827, 0.933, 0.16), 2, 1)
		rsb.shadow_size = 0
		rsb.content_margin_left = 8
		rsb.content_margin_right = 8
		rsb.content_margin_top = 4
		rsb.content_margin_bottom = 4
		row.add_theme_stylebox_override("panel", rsb)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 6)
		row.add_child(hb)

		var nl := Label.new()
		nl.text = "#%d %s (%s)%s%s" % [int(p.get("shirt", 1)), str(p["name"]).split(" ")[-1], str(p["slot_role"]), card_s, g_s]
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nl.add_theme_font_size_override("font_size", 12)
		hb.add_child(nl)

		var fit_bar := ThemeManager.make_stat_bar(float(fit_v), ThemeManager.COL_GREEN if fit_v >= 72 else (ThemeManager.COL_AMBER if fit_v >= 55 else ThemeManager.COL_RED), 5)
		fit_bar.custom_minimum_size.x = 46
		fit_bar.size_flags_horizontal = Control.SIZE_SHRINK_END
		fit_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hb.add_child(fit_bar)

		var r_col := ThemeManager.COL_GREEN_BRIGHT if r_val >= 7.2 else (ThemeManager.COL_AMBER if r_val < 6.0 else ThemeManager.COL_CYAN_BRIGHT)
		var r_pill := ThemeManager.make_pill_badge("%.1f" % r_val, r_col, 0.20, 10, true)
		hb.add_child(r_pill)

		_rat_vbox.add_child(row)
		r_idx += 1


func _refresh_smart_subs() -> void:
	if not is_inside_tree() or _subs_hbox == null or engine == null:
		return
	for c in _subs_hbox.get_children():
		c.queue_free()
	var sub_pill := ThemeManager.make_pill_badge("🔄 DEĞİŞİKLİK %d/5" % engine.subs_used_player, ThemeManager.COL_CYAN_BRIGHT, 0.16, 11, true)
	_subs_hbox.add_child(sub_pill)

	var suggs := engine.get_smart_sub_suggestions()
	if suggs.is_empty():
		var ok := Label.new()
		ok.text = "Tüm oyuncuların kondisyonu ve performansı dengeli."
		ok.add_theme_font_size_override("font_size", 12)
		ok.add_theme_color_override("font_color", ThemeManager.COL_TEXT_MUTED)
		_subs_hbox.add_child(ok)
		return

	for sg in suggs:
		var btn := Button.new()
		btn.text = "%s (%s) ➡ %s (OVR %d)" % [str(sg["out_name"]).split(" ")[-1], str(sg["reason"]), str(sg["in_name"]).split(" ")[-1], int(sg["in_ovr"])]
		btn.custom_minimum_size.y = 38
		btn.focus_mode = Control.FOCUS_NONE
		ThemeManager.style_success_button(btn)
		var oi := int(sg["out_idx"])
		var ii := int(sg["in_idx"])
		btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click")
			if engine.perform_substitution(oi, ii):
				renderer._apply_team_colors()
				ThemeManager.show_toast("Oyuncu değişikliği yapıldı!", "success")
				call_deferred("_refresh_smart_subs")
				call_deferred("_refresh_ratings_panel")
		)
		_subs_hbox.add_child(btn)


func _show_dressing_room_overlay(phase_name: String) -> void:
	if not is_inside_tree():
		return
	_overlay_backdrop.visible = true
	_overlay_panel.visible = true
	ThemeManager.animate_entrance(_overlay_panel, 0.0)
	for c in _overlay_btns.get_children():
		c.queue_free()
	var arch := str(GameState.manager["archetype"])

	if phase_name == "PRE_MATCH":
		_overlay_title.text = "SOYUNMA ODASI — MAÇ ÖNÜ KONUŞMASI"
		_overlay_desc.text = "Karakterin: %s. Takımına vereceğin mesaj maç motorunda sinerji oluşturur." % arch
		_add_talk_btn("🔥  Cesaretlendirici Konuşma (Moral + Enerji)", "MOTIVATE", "success")
		_add_talk_btn("🧠  Taktiksel Analiz (Taktik Dehası Sinerjisi)", "TACTICAL", "primary")
		_add_talk_btn("⚡  Sert Disiplin Uyarısı (Despot Sinerjisi)", "DEMAND", "amber")
	elif phase_name == "HALF_TIME":
		_overlay_title.text = "DEVRE ARASI  (%d - %d)" % [engine.home_goals, engine.away_goals]
		_overlay_desc.text = "Oyuncular +%10 kondisyon toparladı. İkinci yarı öncesi takım konuşmanı seç:"
		_add_talk_btn("👏  İyi Gidiyoruz, Aynı Disiplinle Devam!", "MOTIVATE", "success")
		_add_talk_btn("📐  Taktik Düzeltme & Baskıyı Artır!", "TACTICAL", "primary")
		_add_talk_btn("😡  Daha Fazlasını İstiyorum, Uyanın!", "DEMAND", "amber")
	elif phase_name == "FULL_TIME":
		var motm := engine.get_motm()
		_overlay_title.text = "MAÇ SONU: %s  %d - %d  %s" % [str(engine.home_club["short"]), engine.home_goals, engine.away_goals, str(engine.away_club["short"])]
		_overlay_desc.text = "⭐ Maçın Adamı (MOTM): %s (Puan: %.1f)\n%s" % [str(motm.get("name", "-")), float(motm.get("rating", 7.0)), engine.pen_text]
		var fin_btn := Button.new()
		fin_btn.text = "✔  SOYUNMA ODASINDAN AYRIL & KARİYERE DÖN"
		fin_btn.custom_minimum_size.y = 48
		ThemeManager.style_primary_button(fin_btn)
		fin_btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click")
			GameState.complete_player_match(engine.build_result_summary())
			call_deferred("_goto_career_hub")
		)
		_overlay_btns.add_child(fin_btn)


func _goto_career_hub() -> void:
	if is_inside_tree():
		get_tree().change_scene_to_file("res://scenes/career_hub.tscn")


func _add_talk_btn(label: String, talk_code: String, style_kind: String) -> void:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size.y = 46
	if style_kind == "success":
		ThemeManager.style_success_button(b)
	elif style_kind == "amber":
		ThemeManager.style_amber_button(b)
	else:
		ThemeManager.style_primary_button(b)
	b.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		var msg := engine.apply_dressing_room_talk(talk_code)
		ThemeManager.show_toast(msg, "success")
		_overlay_backdrop.visible = false
		_overlay_panel.visible = false
		engine.start_half()
	)
	_overlay_btns.add_child(b)


func _phase_tr(p: String) -> String:
	match p:
		"PRE_MATCH": return "MAÇ ÖNÜ"
		"FIRST_HALF": return "1. YARI"
		"HALF_TIME": return "DEVRE ARASI"
		"SECOND_HALF": return "2. YARI"
		"EXTRA_TIME": return "UZATMALAR"
		"FULL_TIME": return "MAÇ SONU"
	return p
