class_name TacticalPitchView
extends Control

## ZEPHYR MANAGER 27 — EA FC / FM 27 Tactical Pitch View (3D Night Stadium & 2D Tactical Board)
## 3D perspective: camera behind OWN goal looking toward OPPONENT goal (GK bottom, ST top).
## Preserves 100% of drag-and-drop & tap-to-swap signals without boxy rectangular cards.

signal slot_clicked(slot_idx: int, player_id: String)
signal players_swapped(pid_a: String, pid_b: String)

var mode_3d: bool = true
var selected_player_id: String = ""

var _vp_container: SubViewportContainer
var _vp: SubViewport
var _cam3d: Camera3D
var _canvas2d: _Pitch2DCanvas
var _token_layer: Control
var _token_buttons: Array = []


func _ready() -> void:
	clip_contents = true
	custom_minimum_size = Vector2(460, 420)
	_build_layers()
	resized.connect(refresh_pitch)


func set_mode_3d(enabled: bool) -> void:
	mode_3d = enabled and not GameState.webgl_fallback_2d
	if _vp_container != null:
		_vp_container.visible = mode_3d
	if _canvas2d != null:
		_canvas2d.visible = not mode_3d
	refresh_pitch()


func _build_layers() -> void:
	_vp_container = SubViewportContainer.new()
	_vp_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vp_container.stretch = true
	_vp_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vp_container)

	_vp = SubViewport.new()
	_vp.size = Vector2i(760, 580)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp.transparent_bg = false
	_vp_container.add_child(_vp)
	_build_3d_pitch_scene()

	_canvas2d = _Pitch2DCanvas.new()
	_canvas2d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas2d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas2d)

	_token_layer = Control.new()
	_token_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_token_layer.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_token_layer)


func _build_3d_pitch_scene() -> void:
	var root3d := Node3D.new()
	_vp.add_child(root3d)

	var env := WorldEnvironment.new()
	var e := Environment.new()
	StadiumBowl3D.configure_night_environment(e, false)
	env.environment = e
	root3d.add_child(env)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-56, -18, 0)
	light.light_color = Color(0.95, 0.98, 1.0)
	light.light_energy = 1.12
	root3d.add_child(light)

	# Emerald mowed turf (Z=+19.5 is OWN goal bottom, Z=-19.5 is OPPONENT goal top)
	var turf := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30.0, 44.0)
	turf.mesh = pm
	var turf_mat := StandardMaterial3D.new()
	turf_mat.albedo_color = Color("#13522f")
	turf_mat.roughness = 0.86
	turf.material_override = turf_mat
	root3d.add_child(turf)

	var st_mat := StandardMaterial3D.new()
	st_mat.albedo_color = Color("#1b6a3e")
	st_mat.roughness = 0.88
	for i in range(-5, 6, 2):
		var stripe := MeshInstance3D.new()
		var sm := PlaneMesh.new()
		sm.size = Vector2(28.0, 3.9)
		stripe.mesh = sm
		stripe.position = Vector3(0.0, 0.012, float(i) * 3.9)
		stripe.material_override = st_mat
		root3d.add_child(stripe)

	# Crisp white pitch markings
	var line_mat := StandardMaterial3D.new()
	line_mat.albedo_color = Color(0.90, 0.98, 0.96, 0.92)
	line_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# Outer boundaries & halfway
	_add_3d_box(root3d, Vector3(0, 0.025, 0), Vector3(26.0, 0.02, 0.15), line_mat)
	_add_3d_box(root3d, Vector3(0, 0.025, -19.5), Vector3(26.0, 0.02, 0.15), line_mat)
	_add_3d_box(root3d, Vector3(0, 0.025, 19.5), Vector3(26.0, 0.02, 0.15), line_mat)
	_add_3d_box(root3d, Vector3(-13.0, 0.025, 0), Vector3(0.15, 0.02, 39.15), line_mat)
	_add_3d_box(root3d, Vector3(13.0, 0.025, 0), Vector3(0.15, 0.02, 39.15), line_mat)
	# Center circle + spot
	var c_rad := 3.8
	for seg in range(28):
		var a0 := float(seg) * TAU / 28.0
		var a1 := float(seg + 1) * TAU / 28.0
		var p0 := Vector3(cos(a0) * c_rad, 0.025, sin(a0) * c_rad)
		var p1 := Vector3(cos(a1) * c_rad, 0.025, sin(a1) * c_rad)
		var mi := _add_3d_box(root3d, (p0 + p1) * 0.5, Vector3(p0.distance_to(p1) + 0.05, 0.02, 0.13), line_mat)
		mi.rotation.y = -atan2(p1.z - p0.z, p1.x - p0.x)
	_add_3d_box(root3d, Vector3(0, 0.025, 0), Vector3(0.32, 0.02, 0.32), line_mat)

	# Penalty boxes, 6-yard boxes, penalty spots & arcs (both ends)
	for side: float in [-1.0, 1.0]:
		var gz := side * 19.5
		_add_3d_box(root3d, Vector3(0, 0.025, gz - side * 6.0), Vector3(14.0, 0.02, 0.14), line_mat)
		_add_3d_box(root3d, Vector3(-7.0, 0.025, gz - side * 3.0), Vector3(0.14, 0.02, 6.0), line_mat)
		_add_3d_box(root3d, Vector3(7.0, 0.025, gz - side * 3.0), Vector3(0.14, 0.02, 6.0), line_mat)
		# 6-yard box
		_add_3d_box(root3d, Vector3(0, 0.025, gz - side * 2.2), Vector3(7.4, 0.02, 0.12), line_mat)
		_add_3d_box(root3d, Vector3(-3.7, 0.025, gz - side * 1.1), Vector3(0.12, 0.02, 2.2), line_mat)
		_add_3d_box(root3d, Vector3(3.7, 0.025, gz - side * 1.1), Vector3(0.12, 0.02, 2.2), line_mat)
		# Penalty spot
		_add_3d_box(root3d, Vector3(0, 0.025, gz - side * 4.2), Vector3(0.24, 0.02, 0.24), line_mat)
		# Penalty arc
		var arc_cz := gz - side * 4.2
		var arc_r := 3.1
		for seg in range(10):
			var t0 := lerpf(-0.92, 0.92, float(seg) / 10.0)
			var t1 := lerpf(-0.92, 0.92, float(seg + 1) / 10.0)
			var q0 := Vector3(sin(t0) * arc_r, 0.025, arc_cz - side * cos(t0) * arc_r)
			var q1 := Vector3(sin(t1) * arc_r, 0.025, arc_cz - side * cos(t1) * arc_r)
			if (side < 0.0 and q0.z > gz + 5.95) or (side > 0.0 and q0.z < gz - 5.95):
				var ami := _add_3d_box(root3d, (q0 + q1) * 0.5, Vector3(q0.distance_to(q1) + 0.04, 0.02, 0.12), line_mat)
				ami.rotation.y = -atan2(q1.z - q0.z, q1.x - q0.x)

	# Realistic 3D Goalposts & Wave-Shader Nets at BOTH ends (Own goal bottom + Opponent goal top)
	_build_3d_goals(root3d)

	# Full Night Stadium Bowl: Multi-tiered Crowd Stands, LED Ad Boards, Roof & Floodlight Beams
	_build_3d_stadium_atmosphere(root3d)

	# Camera behind OWN goal looking toward opponent goal (shows own goal net at bottom + full night stadium)
	_cam3d = Camera3D.new()
	_cam3d.fov = 45.0
	root3d.add_child(_cam3d)
	_cam3d.position = Vector3(0.0, 22.2, 34.4)
	if _cam3d.is_inside_tree():
		_cam3d.look_at(Vector3(0.0, 0.3, -2.0), Vector3.UP)
	else:
		_cam3d.basis = Basis.looking_at(Vector3(0.0, -21.9, -36.4), Vector3.UP)


func _build_3d_goals(root3d: Node3D) -> void:
	var post_mat := StandardMaterial3D.new()
	post_mat.albedo_color = Color("#f8fafc")
	post_mat.roughness = 0.32
	post_mat.metallic = 0.25

	var net_mat: Material
	if ResourceLoader.exists("res://assets/shaders/goal_net.gdshader"):
		var sm := ShaderMaterial.new()
		sm.shader = load("res://assets/shaders/goal_net.gdshader")
		sm.set_shader_parameter("net_color", Color(0.90, 0.97, 1.0, 0.56))
		sm.set_shader_parameter("ripple_strength", 0.0)
		net_mat = sm
	else:
		var fm := StandardMaterial3D.new()
		fm.albedo_color = Color(0.9, 0.96, 1.0, 0.35)
		fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fm.cull_mode = BaseMaterial3D.CULL_DISABLED
		net_mat = fm

	for side: float in [-1.0, 1.0]:
		var gz := side * 19.6
		var back_z := gz + side * 1.95
		var half_w := 3.15
		var gh := 2.25
		# Posts & Crossbar
		_add_3d_box(root3d, Vector3(-half_w, gh * 0.5, gz), Vector3(0.14, gh, 0.14), post_mat)
		_add_3d_box(root3d, Vector3(half_w, gh * 0.5, gz), Vector3(0.14, gh, 0.14), post_mat)
		_add_3d_box(root3d, Vector3(0.0, gh, gz), Vector3(half_w * 2.0 + 0.14, 0.14, 0.14), post_mat)
		# Back stanchions & ground frame
		_add_3d_box(root3d, Vector3(-half_w, gh * 0.45, back_z), Vector3(0.08, gh * 0.9, 0.08), post_mat)
		_add_3d_box(root3d, Vector3(half_w, gh * 0.45, back_z), Vector3(0.08, gh * 0.9, 0.08), post_mat)
		_add_3d_box(root3d, Vector3(0.0, gh * 0.9, back_z), Vector3(half_w * 2.0, 0.08, 0.08), post_mat)
		_add_3d_box(root3d, Vector3(-half_w, 0.05, (gz + back_z) * 0.5), Vector3(0.08, 0.08, absf(back_z - gz)), post_mat)
		_add_3d_box(root3d, Vector3(half_w, 0.05, (gz + back_z) * 0.5), Vector3(0.08, 0.08, absf(back_z - gz)), post_mat)
		# Net box (top, back, left, right panels)
		var mid_z := (gz + back_z) * 0.5
		var depth := absf(back_z - gz)
		# Back net
		var back_net := MeshInstance3D.new()
		var bn_m := QuadMesh.new()
		bn_m.size = Vector2(half_w * 2.0, gh * 0.92)
		back_net.mesh = bn_m
		back_net.position = Vector3(0.0, gh * 0.46, back_z)
		back_net.material_override = net_mat
		root3d.add_child(back_net)
		# Top net
		var top_net := MeshInstance3D.new()
		var tn_m := PlaneMesh.new()
		tn_m.size = Vector2(half_w * 2.0, depth)
		top_net.mesh = tn_m
		top_net.position = Vector3(0.0, gh * 0.95, mid_z)
		top_net.material_override = net_mat
		root3d.add_child(top_net)
		# Left & Right side nets
		for sx: float in [-1.0, 1.0]:
			var side_net := MeshInstance3D.new()
			var sn_m := QuadMesh.new()
			sn_m.size = Vector2(depth, gh * 0.94)
			side_net.mesh = sn_m
			side_net.position = Vector3(sx * half_w, gh * 0.47, mid_z)
			side_net.rotation_degrees.y = 90.0
			side_net.material_override = net_mat
			root3d.add_child(side_net)


func _build_3d_stadium_atmosphere(root3d: Node3D) -> void:
	var club: Dictionary = GameState.get_player_club()
	var club_primary := Color("#" + str(club.get("primary", "0e4b68")))
	var bowl := StadiumBowl3D.new()
	# Pitch is 26 x 39 units (half 13.0 x 19.5): generous setback (~4.2-4.4 units ≈ 5-6m+ margin), wide oval corners
	bowl.build(root3d, 13.0, 19.5, 4.2, 4.4, 7.2, 0.42, club_primary, true)


func _add_3d_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi


func refresh_pitch() -> void:
	if _token_layer == null or not is_inside_tree() or is_queued_for_deletion():
		return
	_vp_container.visible = mode_3d
	_canvas2d.visible = not mode_3d

	for c in _token_layer.get_children():
		c.queue_free()
	_token_buttons.clear()

	var form_name: String = str(GameState.tactics.get("formation", "4-2-3-1"))
	var slots: Array = DataGenerator.FORMATIONS.get(form_name, DataGenerator.FORMATIONS["4-2-3-1"])
	var club: Dictionary = GameState.get_player_club()
	var club_primary := Color("#" + str(club.get("primary", "0e4b68")))
	var club_secondary := Color("#" + str(club.get("secondary", "22d3ee")))

	var w := maxf(size.x, 460.0)
	var h := maxf(size.y, 400.0)
	var centers_2d: Array[Vector2] = []

	for i in range(mini(11, slots.size())):
		var slot: Dictionary = slots[i]
		var pid: String = str(GameState.starting_11[i]) if i < GameState.starting_11.size() else ""
		var p: Dictionary = GameState.players.get(pid, {})
		var role: String = str(slot["role"])
		var fit: int = DataGenerator.get_position_fit(p, role) if not p.is_empty() else 0

		var nx := float(slot["x"])
		var ny := float(slot["y"]) # 0.90 = GK bottom, 0.15 = ST top
		var px: float
		var py: float
		if mode_3d:
			var persp_scale := lerpf(0.62, 0.98, ny)
			px = w * 0.5 + (nx - 0.5) * (w * 0.84) * persp_scale
			py = h * (0.18 + ny * 0.68)
		else:
			px = w * (0.09 + nx * 0.82)
			py = h * (0.09 + ny * 0.82)
			centers_2d.append(Vector2(px, py))

		var token := _build_player_token(i, pid, p, role, fit, ny, club_primary, club_secondary)
		var card_w := 96.0 if mode_3d else 88.0
		var card_h := 88.0 if mode_3d else 76.0
		token.position = Vector2(
			clampf(px - card_w * 0.5, 4.0, w - card_w - 4.0),
			clampf(py - card_h * 0.5, 4.0, h - card_h - 4.0)
		)
		token.custom_minimum_size = Vector2(card_w, card_h)
		token.size = Vector2(card_w, card_h)
		_token_layer.add_child(token)
		_token_buttons.append(token)

	if not mode_3d and _canvas2d != null:
		_canvas2d.set_formation_links(centers_2d, slots)


func _build_player_token(
	slot_idx: int,
	pid: String,
	p: Dictionary,
	role: String,
	fit: int,
	ny: float,
	club_primary: Color,
	club_secondary: Color
) -> Button:
	var btn := _DraggablePlayerToken.new()
	btn.player_id = pid
	var surname := str(p.get("name", "Boş")).split(" ")[-1]
	btn.player_label = "%s • %s" % [role, surname]
	btn.surname = surname
	btn.role_txt = role
	btn.shirt_num = int(p.get("shirt", slot_idx + 1))
	btn.ovr = int(p.get("ovr", 0))
	btn.fitness = clampf(float(p.get("fitness", 100.0)), 0.0, 100.0)
	btn.fit_level = fit
	btn.is_gk = (role == "GK")
	btn.is_selected = (not selected_player_id.is_empty() and selected_player_id == pid)
	btn.is_3d_mode = mode_3d
	btn.persp_scale = lerpf(0.86, 1.04, ny) if mode_3d else 1.0
	btn.kit_primary = Color("#9aa7b8") if btn.is_gk else _stylize_jersey_color(club_primary)
	btn.kit_accent = Color("#334155") if btn.is_gk else club_secondary
	btn.focus_mode = Control.FOCUS_NONE
	btn.flat = true

	var empty_sb := StyleBoxEmpty.new()
	btn.add_theme_stylebox_override("normal", empty_sb)
	btn.add_theme_stylebox_override("hover", empty_sb)
	btn.add_theme_stylebox_override("pressed", empty_sb)
	btn.add_theme_stylebox_override("focus", empty_sb)

	btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click")
		slot_clicked.emit(slot_idx, pid)
	)
	btn.dropped_on_player.connect(func(from_pid: String, to_pid: String) -> void:
		AudioManager.play_sfx("ui_click")
		players_swapped.emit(from_pid, to_pid)
	)
	return btn


func _stylize_jersey_color(raw: Color) -> Color:
	# Keep outfield kits deep, sleek & high-contrast against emerald turf (never washed out)
	var lum := raw.r * 0.299 + raw.g * 0.587 + raw.b * 0.114
	if lum > 0.72:
		return raw.darkened(0.35)
	if lum < 0.14:
		return raw.lightened(0.16)
	return raw


class _DraggablePlayerToken extends Button:
	signal dropped_on_player(from_pid: String, to_pid: String)

	var player_id: String = ""
	var player_label: String = ""
	var surname: String = ""
	var role_txt: String = ""
	var shirt_num: int = 1
	var ovr: int = 75
	var fitness: float = 100.0
	var fit_level: int = 2
	var is_gk: bool = false
	var is_selected: bool = false
	var is_3d_mode: bool = true
	var persp_scale: float = 1.0
	var kit_primary: Color = Color("#13314a")
	var kit_accent: Color = Color("#22d3ee")
	var _hovered: bool = false

	func _ready() -> void:
		mouse_entered.connect(func() -> void:
			_hovered = true
			queue_redraw()
		)
		mouse_exited.connect(func() -> void:
			_hovered = false
			queue_redraw()
		)

	func _ring_color() -> Color:
		if is_selected:
			return ThemeManager.COL_CYAN_BRIGHT
		if fit_level == 2:
			return Color("#22c55e")
		if fit_level == 1:
			return Color("#f59e0b")
		return Color("#ef4444")

	func _fitness_color() -> Color:
		if fitness >= 80.0:
			return Color("#22c55e")
		if fitness >= 62.0:
			return Color("#f59e0b")
		return Color("#ef4444")

	func _draw() -> void:
		if is_3d_mode:
			_draw_3d_jersey_token()
		else:
			_draw_2d_disc_token()

	func _draw_3d_jersey_token() -> void:
		var cx := size.x * 0.5
		var s := persp_scale * (1.06 if (_hovered or is_selected) else 1.0)
		var ring_c := _ring_color()
		var jersey_cy := size.y * 0.37

		# 1. Glowing elliptical positional compatibility ring underneath the jersey
		var ring_y := jersey_cy + 18.0 * s
		var rx := 22.0 * s
		var ry := 7.2 * s
		_draw_ellipse(Vector2(cx, ring_y), rx * 1.18, ry * 1.32, Color(ring_c.r, ring_c.g, ring_c.b, 0.22 if not is_selected else 0.36), true, 0.0)
		_draw_ellipse(Vector2(cx, ring_y), rx, ry, Color(ring_c.r, ring_c.g, ring_c.b, 0.92), false, 2.2 if is_selected else 1.8)
		if is_selected or _hovered:
			_draw_ellipse(Vector2(cx, ring_y), rx * 1.24, ry * 1.38, Color(ThemeManager.COL_CYAN_BRIGHT.r, ThemeManager.COL_CYAN_BRIGHT.g, ThemeManager.COL_CYAN_BRIGHT.b, 0.85), false, 1.4)

		# 2. Sleek Jersey / Shirt Icon
		var jw := 14.5 * s
		var jh := 17.5 * s
		var sw := 22.5 * s
		var top_y := jersey_cy - jh
		var bot_y := jersey_cy + jh * 0.95
		var sleeve_y := jersey_cy - jh * 0.20

		# Soft drop shadow
		var sh_pts := PackedVector2Array([
			Vector2(cx - jw * 0.55, top_y + 2.0),
			Vector2(cx - sw, sleeve_y - 3.0),
			Vector2(cx - sw * 0.84, sleeve_y + 6.5 * s),
			Vector2(cx - jw, sleeve_y + 4.0 * s),
			Vector2(cx - jw * 0.95, bot_y + 2.0),
			Vector2(cx + jw * 0.95, bot_y + 2.0),
			Vector2(cx + jw, sleeve_y + 4.0 * s),
			Vector2(cx + sw * 0.84, sleeve_y + 6.5 * s),
			Vector2(cx + sw, sleeve_y - 3.0),
			Vector2(cx + jw * 0.55, top_y + 2.0),
		])
		draw_colored_polygon(sh_pts, Color(0.0, 0.0, 0.0, 0.38))

		# Main jersey silhouette
		var j_pts := PackedVector2Array([
			Vector2(cx - jw * 0.48, top_y),
			Vector2(cx - sw, sleeve_y - 4.0 * s),
			Vector2(cx - sw * 0.82, sleeve_y + 5.0 * s),
			Vector2(cx - jw, sleeve_y + 2.5 * s),
			Vector2(cx - jw * 0.94, bot_y),
			Vector2(cx + jw * 0.94, bot_y),
			Vector2(cx + jw, sleeve_y + 2.5 * s),
			Vector2(cx + sw * 0.82, sleeve_y + 5.0 * s),
			Vector2(cx + sw, sleeve_y - 4.0 * s),
			Vector2(cx + jw * 0.48, top_y),
		])
		draw_colored_polygon(j_pts, kit_primary)

		# Subtle shoulder / chest trim & depth sheen
		var shade_pts := PackedVector2Array([
			Vector2(cx, top_y + 2.0),
			Vector2(cx + jw * 0.48, top_y),
			Vector2(cx + sw, sleeve_y - 4.0 * s),
			Vector2(cx + sw * 0.82, sleeve_y + 5.0 * s),
			Vector2(cx + jw, sleeve_y + 2.5 * s),
			Vector2(cx + jw * 0.94, bot_y),
			Vector2(cx, bot_y),
		])
		draw_colored_polygon(shade_pts, Color(0.0, 0.0, 0.0, 0.14))

		# Collar V-neck / crew highlight
		var collar_pts := PackedVector2Array([
			Vector2(cx - jw * 0.45, top_y),
			Vector2(cx, top_y + 5.5 * s),
			Vector2(cx + jw * 0.45, top_y),
		])
		draw_colored_polygon(collar_pts, Color(0.05, 0.09, 0.14, 0.85))
		draw_polyline(collar_pts, kit_accent.lightened(0.25), 1.6, true)

		# Crisp jersey outline
		var outline := j_pts.duplicate()
		outline.append(j_pts[0])
		draw_polyline(outline, Color(kit_accent.r, kit_accent.g, kit_accent.b, 0.78) if not is_gk else Color(0.95, 0.98, 1.0, 0.85), 1.3, true)

		# Shirt number / OVR centered on chest
		var num_str := str(shirt_num) if is_gk else str(ovr)
		var num_font: Font = ThemeManager.font_bold
		var num_sz := int(round(12.0 * s))
		var num_col := Color("#0f172a") if is_gk else Color.WHITE
		var ts := num_font.get_string_size(num_str, HORIZONTAL_ALIGNMENT_CENTER, -1, num_sz)
		draw_string(num_font, Vector2(cx - ts.x * 0.5, jersey_cy + ts.y * 0.32), num_str, HORIZONTAL_ALIGNMENT_LEFT, -1, num_sz, num_col)

		# 3. Clean compact dark label pill: "Soyad · OVR"
		var pill_y := ring_y + 5.5
		_draw_name_ovr_pill(cx, pill_y, true)

		# 4. Thin horizontal condition bar directly under the label
		var bar_w := 56.0
		var bar_h := 3.5
		var bar_x := cx - bar_w * 0.5
		var bar_y := pill_y + 20.5
		draw_rect(Rect2(bar_x, bar_y, bar_w, bar_h), Color(0.02, 0.05, 0.09, 0.82), true)
		var fill_w := bar_w * clampf(fitness / 100.0, 0.0, 1.0)
		draw_rect(Rect2(bar_x, bar_y, fill_w, bar_h), _fitness_color(), true)

	func _draw_2d_disc_token() -> void:
		var cx := size.x * 0.5
		var cy := 25.0
		var r := 20.5 if not (_hovered or is_selected) else 22.0
		var ring_c := _ring_color()
		var fit_c := _fitness_color()

		# Soft drop shadow
		draw_circle(Vector2(cx, cy + 2.5), r + 1.5, Color(0.0, 0.0, 0.0, 0.36))

		# Outer selection glow if selected/hovered
		if is_selected or _hovered:
			draw_arc(Vector2(cx, cy), r + 4.0, 0.0, TAU, 36, Color(ThemeManager.COL_CYAN_BRIGHT.r, ThemeManager.COL_CYAN_BRIGHT.g, ThemeManager.COL_CYAN_BRIGHT.b, 0.85), 2.0, true)

		# Dark circular tactical disc fill
		draw_circle(Vector2(cx, cy), r, Color("#0c1a28") if not is_gk else Color("#1c2430"))
		# Subtle inner rim
		draw_arc(Vector2(cx, cy), r - 2.5, 0.0, TAU, 32, Color(1.0, 1.0, 1.0, 0.12), 1.0, true)

		# Positional compatibility background track ring
		draw_arc(Vector2(cx, cy), r, 0.0, TAU, 36, Color(ring_c.r, ring_c.g, ring_c.b, 0.28), 3.0, true)

		# Condition arc wrapping around the disc (starts at top -PI/2)
		var arc_span := TAU * clampf(fitness / 100.0, 0.05, 1.0)
		draw_arc(Vector2(cx, cy), r, -PI * 0.5, -PI * 0.5 + arc_span, 36, ring_c if fit_level < 2 else fit_c, 3.0, true)

		# Jersey number centered inside disc
		var num_str := str(shirt_num)
		var num_font: Font = ThemeManager.font_bold
		var num_sz := 14
		var ts := num_font.get_string_size(num_str, HORIZONTAL_ALIGNMENT_CENTER, -1, num_sz)
		draw_string(num_font, Vector2(cx - ts.x * 0.5, cy + ts.y * 0.32), num_str, HORIZONTAL_ALIGNMENT_LEFT, -1, num_sz, Color.WHITE)

		# Minimal "Soyad · OVR" dark pill below disc
		_draw_name_ovr_pill(cx, cy + r + 5.0, false)

	func _draw_name_ovr_pill(cx: float, top_y: float, with_dot: bool) -> void:
		var font_b: Font = ThemeManager.font_bold
		var fsz := 11
		var name_part := surname if surname.length() <= 10 else surname.substr(0, 9) + "."
		var sep_part := " · " if with_dot else " "
		var ovr_part := str(ovr)

		var w_name := font_b.get_string_size(name_part, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
		var w_sep := font_b.get_string_size(sep_part, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
		var w_ovr := font_b.get_string_size(ovr_part, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
		var total_w := w_name + w_sep + w_ovr
		var pad_x := 7.0
		var pill_w := clampf(total_w + pad_x * 2.0, 52.0, size.x - 2.0)
		var pill_h := 18.0
		var px := cx - pill_w * 0.5

		var bg_c := Color(0.04, 0.16, 0.24, 0.94) if is_selected else Color(0.04, 0.08, 0.13, 0.88)
		var bdr_c := ThemeManager.COL_CYAN_BRIGHT if is_selected else Color(0.45, 0.72, 0.88, 0.22)
		var sb := StyleBoxFlat.new()
		sb.bg_color = bg_c
		sb.border_color = bdr_c
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(5)
		draw_style_box(sb, Rect2(px, top_y, pill_w, pill_h))

		var tx := cx - total_w * 0.5
		var ty := top_y + 13.0
		draw_string(font_b, Vector2(tx, ty), name_part, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color.WHITE)
		draw_string(font_b, Vector2(tx + w_name, ty), sep_part, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color("#7c96b0"))
		var ovr_col := Color("#4ade80") if ovr >= 80 else (Color("#38e8ff") if ovr >= 74 else Color("#fbbf24"))
		draw_string(font_b, Vector2(tx + w_name + w_sep, ty), ovr_part, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, ovr_col)

	func _draw_ellipse(center: Vector2, rx: float, ry: float, col: Color, filled: bool, width: float) -> void:
		var segs := 28
		var pts := PackedVector2Array()
		for i in range(segs + (0 if filled else 1)):
			var ang := float(i) * TAU / float(segs)
			pts.append(center + Vector2(cos(ang) * rx, sin(ang) * ry))
		if filled:
			draw_colored_polygon(pts, col)
		else:
			draw_polyline(pts, col, width, true)

	func _get_drag_data(_at_position: Vector2) -> Variant:
		if player_id.is_empty():
			return null
		var prev := PanelContainer.new()
		prev.add_theme_stylebox_override("panel", ThemeManager.make_panel_style(Color(0.05, 0.28, 0.38, 0.96), ThemeManager.COL_CYAN_BRIGHT, 8, 2))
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


class _Pitch2DCanvas extends Control:
	var _links: Array = []

	func set_formation_links(centers: Array[Vector2], slots: Array) -> void:
		_links.clear()
		var n := mini(centers.size(), slots.size())
		if n < 2:
			queue_redraw()
			return
		var seen: Dictionary = {}
		for i in range(n):
			var c_a := centers[i]
			# Connect each player to their 2 closest tactical neighbors (skipping GK to forwards)
			var dists: Array = []
			for j in range(n):
				if i == j:
					continue
				var d := c_a.distance_to(centers[j])
				if i == 0 and d > size.y * 0.28:
					continue
				if j == 0 and d > size.y * 0.28:
					continue
				dists.append({"idx": j, "d": d})
			dists.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["d"]) < float(b["d"]))
			var max_conn := 2 if i == 0 else 3
			for k in range(mini(max_conn, dists.size())):
				var j: int = int(dists[k]["idx"])
				if float(dists[k]["d"]) > maxf(size.x, size.y) * 0.44:
					continue
				var key := "%d_%d" % [mini(i, j), maxi(i, j)]
				if not seen.has(key):
					seen[key] = true
					_links.append([centers[i], centers[j]])
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		# Deep dark emerald mowed grass stripes
		draw_rect(r, Color("#0c3d25"), true)
		var stripes := 10
		var sh := size.y / float(stripes)
		for i in range(0, stripes, 2):
			draw_rect(Rect2(0.0, float(i) * sh, size.x, sh), Color("#114e30"), true)

		# Subtle pitch perimeter glow / vignette
		draw_rect(Rect2(0, 0, size.x, 14), Color(0.02, 0.08, 0.05, 0.35), true)
		draw_rect(Rect2(0, size.y - 14, size.x, 14), Color(0.02, 0.08, 0.05, 0.35), true)

		# Crisp white-mint pitch markings
		var line_c := Color(0.86, 0.98, 0.92, 0.56)
		var pad := 16.0
		var pr := Rect2(pad, pad, size.x - pad * 2.0, size.y - pad * 2.0)
		draw_rect(pr, line_c, false, 1.8)
		draw_line(Vector2(pr.position.x, size.y * 0.5), Vector2(pr.end.x, size.y * 0.5), line_c, 1.8)
		draw_arc(Vector2(size.x * 0.5, size.y * 0.5), minf(size.x, size.y) * 0.115, 0.0, TAU, 48, line_c, 1.8, true)
		draw_circle(Vector2(size.x * 0.5, size.y * 0.5), 3.2, line_c)

		# 18-yard penalty boxes
		var bw := pr.size.x * 0.48
		var bh := pr.size.y * 0.155
		draw_rect(Rect2(size.x * 0.5 - bw * 0.5, pr.position.y, bw, bh), line_c, false, 1.8)
		draw_rect(Rect2(size.x * 0.5 - bw * 0.5, pr.end.y - bh, bw, bh), line_c, false, 1.8)

		# 6-yard goal boxes
		var sw := pr.size.x * 0.22
		var sbh := pr.size.y * 0.058
		draw_rect(Rect2(size.x * 0.5 - sw * 0.5, pr.position.y, sw, sbh), line_c, false, 1.5)
		draw_rect(Rect2(size.x * 0.5 - sw * 0.5, pr.end.y - sbh, sw, sbh), line_c, false, 1.5)

		# Penalty spots & penalty arcs
		draw_circle(Vector2(size.x * 0.5, pr.position.y + bh * 0.72), 2.5, line_c)
		draw_circle(Vector2(size.x * 0.5, pr.end.y - bh * 0.72), 2.5, line_c)
		draw_arc(Vector2(size.x * 0.5, pr.position.y + bh), pr.size.x * 0.088, 0.18, PI - 0.18, 24, line_c, 1.6, true)
		draw_arc(Vector2(size.x * 0.5, pr.end.y - bh), pr.size.x * 0.088, PI + 0.18, TAU - 0.18, 24, line_c, 1.6, true)

		# 4 Corner arcs
		var cr := 11.0
		draw_arc(Vector2(pr.position.x, pr.position.y), cr, 0.0, PI * 0.5, 12, line_c, 1.5, true)
		draw_arc(Vector2(pr.end.x, pr.position.y), cr, PI * 0.5, PI, 12, line_c, 1.5, true)
		draw_arc(Vector2(pr.end.x, pr.end.y), cr, PI, PI * 1.5, 12, line_c, 1.5, true)
		draw_arc(Vector2(pr.position.x, pr.end.y), cr, PI * 1.5, TAU, 12, line_c, 1.5, true)

		# Very subtle tactical passing / connection lines between teammates
		var link_c := Color(0.78, 0.96, 0.88, 0.24)
		var arrow_c := Color(0.78, 0.96, 0.88, 0.34)
		for pair in _links:
			var a: Vector2 = pair[0] + Vector2(0.0, -13.0)
			var b: Vector2 = pair[1] + Vector2(0.0, -13.0)
			var dir := b - a
			var dist := dir.length()
			if dist < 56.0:
				continue
			var u := dir / dist
			var p_start := a + u * 26.0
			var p_end := b - u * 26.0
			draw_line(p_start, p_end, link_c, 1.4, true)
			# Tiny subtle chevron near midpoint
			var tip := p_start.lerp(p_end, 0.55)
			var perp := Vector2(-u.y, u.x)
			draw_line(tip, tip - u * 5.5 + perp * 3.2, arrow_c, 1.3, true)
			draw_line(tip, tip - u * 5.5 - perp * 3.2, arrow_c, 1.3, true)
