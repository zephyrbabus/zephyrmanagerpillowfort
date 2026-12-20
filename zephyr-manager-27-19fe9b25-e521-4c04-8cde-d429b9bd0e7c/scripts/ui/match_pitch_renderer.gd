class_name MatchPitchRenderer
extends Control

## ZEPHYR MANAGER 27 — Full 3D Stadium & Articulated Footballers + 2D Tactical Radar Renderer
## - 22 articulated multi-part 3D footballers (head, jersey, shorts, arms, animated legs, GK gloves, back numbers).
## - Full 4-sided tiered stadium stands with crowd texture, LED ad boards, 4 corner floodlights, corner flags,
##   mowed grass stripes, complete pitch markings, and 3D goals with wave-shader nets (ripple ONLY on goals).
## - 4 3D Cameras: Broadcast (Yayın), Tactical (Taktik), Behind-Goal (Kale Arkası), Drone.
## - Seamless mid-match toggle between 3D and 2D without interrupting MatchEngine.

var engine: MatchEngine
var mode_3d: bool = true
var cam_preset: int = 0 # 0=Yayın, 1=Taktik, 2=Kale Arkası, 3=Drone

var _vp_container: SubViewportContainer
var _vp: SubViewport
var _cam3d: Camera3D
var _ball3d: Node3D
const BALL_GLB_PATH := "res://assets/models/ball.glb"
var _ball_shadow: MeshInstance3D
var _net_left: MeshInstance3D
var _net_right: MeshInstance3D
var _net_left_mat: ShaderMaterial
var _net_right_mat: ShaderMaterial
var _led_mat: StandardMaterial3D
var _stadium_bowl: StadiumBowl3D
var _corner_flags: Array = []
var _home_rigs: Array = []
var _away_rigs: Array = []
var _canvas2d: _Match2DCanvas


func _ready() -> void:
	clip_contents = true
	mode_3d = GameState.render_3d_enabled and not GameState.webgl_fallback_2d
	_build_3d()
	_canvas2d = _Match2DCanvas.new()
	_canvas2d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas2d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas2d)
	set_mode_3d(mode_3d)


func bind_engine(eng: MatchEngine) -> void:
	engine = eng
	if _canvas2d != null:
		_canvas2d.engine = eng
	_apply_team_colors()


func set_mode_3d(enabled: bool) -> void:
	mode_3d = enabled and not GameState.webgl_fallback_2d
	if _vp_container != null:
		_vp_container.visible = mode_3d
	if _canvas2d != null:
		_canvas2d.visible = not mode_3d


func set_camera_preset(preset: int) -> void:
	cam_preset = preset % 4


func _build_3d() -> void:
	_vp_container = SubViewportContainer.new()
	_vp_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vp_container.stretch = true
	_vp_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vp_container)

	_vp = SubViewport.new()
	_vp.size = Vector2i(820, 460)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp_container.add_child(_vp)

	var root3d := Node3D.new()
	_vp.add_child(root3d)

	var env := WorldEnvironment.new()
	var e := Environment.new()
	StadiumBowl3D.configure_night_environment(e, true)
	env.environment = e
	root3d.add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 24, 0)
	sun.light_color = Color(0.95, 0.98, 1.0)
	sun.light_energy = 1.12
	root3d.add_child(sun)

	# Stadium turf: X in [-52.5, 52.5], Z in [-34.0, 34.0]
	var turf := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(114.0, 76.0)
	turf.mesh = pm
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color("#0e5433")
	tmat.roughness = 0.88
	turf.material_override = tmat
	root3d.add_child(turf)

	# Mowed grass stripes
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color("#146940")
	smat.roughness = 0.88
	for i in range(-5, 6, 2):
		var s := MeshInstance3D.new()
		var sm := PlaneMesh.new()
		sm.size = Vector2(9.5, 68.0)
		s.mesh = sm
		s.position = Vector3(float(i) * 9.5, 0.015, 0.0)
		s.material_override = smat
		root3d.add_child(s)

	# Full Pitch Markings (touchlines, halfway, center circle, 18-yard boxes, 6-yard boxes)
	_build_pitch_markings(root3d)

	# Full 4-Sided Tiered Stadium Bowl with Crowd Texture, Roof, LED Boards, Floodlights & Corner Flags
	_build_stadium_bowl(root3d)

	# 3D Goals + Stanchions + Wave-Shader Nets (ripples ONLY on goals!)
	_build_goals(root3d)

	# 22 Articulated Multi-Part 3D Footballers (ZERO capsules/cylinders/cubes!)
	var skin_tones := [Color("#e8be9e"), Color("#d6a17c"), Color("#c48b66"), Color("#8d583a")]
	var hair_tones := [Color("#18181b"), Color("#3f2718"), Color("#523a28"), Color("#785a32")]
	for i in range(11):
		var h_rig := Humanoid3DBuilder.build_footballer(
			Color("#facc15") if i == 0 else Color("#22d3ee"),
			Color("#111827") if i == 0 else Color("#0f172a"),
			Color("#facc15") if i == 0 else Color("#22d3ee"),
			skin_tones[i % skin_tones.size()],
			hair_tones[(i * 3) % hair_tones.size()],
			i + 1,
			i == 0
		)
		root3d.add_child(h_rig["root"])
		_home_rigs.append(h_rig)

		var a_rig := Humanoid3DBuilder.build_footballer(
			Color("#34d399") if i == 0 else Color("#ef4444"),
			Color("#111827") if i == 0 else Color("#f8fafc"),
			Color("#34d399") if i == 0 else Color("#ef4444"),
			skin_tones[(i + 2) % skin_tones.size()],
			hair_tones[(i * 5 + 1) % hair_tones.size()],
			i + 1,
			i == 0
		)
		root3d.add_child(a_rig["root"])
		_away_rigs.append(a_rig)

	# Match Ball + Ground Shadow (uses real ball.glb when present)
	if ResourceLoader.exists(BALL_GLB_PATH):
		var ball_res := load(BALL_GLB_PATH)
		if ball_res is PackedScene:
			var ball_root := Node3D.new()
			var ball_model := (ball_res as PackedScene).instantiate() as Node3D
			# Raw ball.glb diameter is 111.845 units -> scale to 0.88m diameter
			ball_model.scale = Vector3(0.0079, 0.0079, 0.0079)
			ball_root.add_child(ball_model)
			_ball3d = ball_root
	if _ball3d == null:
		var fallback_ball := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 0.44
		sph.height = 0.88
		sph.radial_segments = 14
		sph.rings = 10
		fallback_ball.mesh = sph
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = Color.WHITE
		bmat.emission_enabled = true
		bmat.emission = Color(0.30, 0.88, 1.0)
		bmat.emission_energy_multiplier = 0.35
		fallback_ball.material_override = bmat
		_ball3d = fallback_ball
	root3d.add_child(_ball3d)

	_ball_shadow = MeshInstance3D.new()
	var cym := CylinderMesh.new()
	cym.top_radius = 0.50
	cym.bottom_radius = 0.50
	cym.height = 0.04
	_ball_shadow.mesh = cym
	var shmat := StandardMaterial3D.new()
	shmat.albedo_color = Color(0, 0, 0, 0.48)
	shmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ball_shadow.material_override = shmat
	root3d.add_child(_ball_shadow)

	_cam3d = Camera3D.new()
	_cam3d.fov = 42.0
	_cam3d.position = Vector3(0.0, 34.0, 44.0)
	root3d.add_child(_cam3d)
	if _stadium_bowl != null:
		_stadium_bowl.update_camera_visibility(_cam3d.position, 1.0)


func _build_pitch_markings(root3d: Node3D) -> void:
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color(0.92, 0.98, 1.0)
	lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# Perimeter & Halfway
	_add_box(root3d, Vector3(0, 0.03, 0), Vector3(0.24, 0.03, 68.0), lmat)
	_add_box(root3d, Vector3(0, 0.03, -34.0), Vector3(105.0, 0.03, 0.24), lmat)
	_add_box(root3d, Vector3(0, 0.03, 34.0), Vector3(105.0, 0.03, 0.24), lmat)
	_add_box(root3d, Vector3(-52.5, 0.03, 0), Vector3(0.24, 0.03, 68.0), lmat)
	_add_box(root3d, Vector3(52.5, 0.03, 0), Vector3(0.24, 0.03, 68.0), lmat)
	# Center circle (16 segments)
	var rad := 9.15
	for seg in range(20):
		var a0 := float(seg) * TAU / 20.0
		var a1 := float(seg + 1) * TAU / 20.0
		var p0 := Vector3(cos(a0) * rad, 0.03, sin(a0) * rad)
		var p1 := Vector3(cos(a1) * rad, 0.03, sin(a1) * rad)
		var mid := (p0 + p1) * 0.5
		var mi := _add_box(root3d, mid, Vector3(p0.distance_to(p1) + 0.08, 0.03, 0.20), lmat)
		mi.rotation.y = -atan2(p1.z - p0.z, p1.x - p0.x)
	# Penalty boxes (16.5m x 40.3m) & 6-yard boxes (5.5m x 18.3m)
	for side: float in [-1.0, 1.0]:
		var gx := side * 52.5
		_add_box(root3d, Vector3(gx - side * 16.5, 0.03, 0.0), Vector3(0.22, 0.03, 40.3), lmat)
		_add_box(root3d, Vector3(gx - side * 8.25, 0.03, -20.15), Vector3(16.5, 0.03, 0.22), lmat)
		_add_box(root3d, Vector3(gx - side * 8.25, 0.03, 20.15), Vector3(16.5, 0.03, 0.22), lmat)
		_add_box(root3d, Vector3(gx - side * 5.5, 0.03, 0.0), Vector3(0.20, 0.03, 18.3), lmat)
		_add_box(root3d, Vector3(gx - side * 2.75, 0.03, -9.15), Vector3(5.5, 0.03, 0.20), lmat)
		_add_box(root3d, Vector3(gx - side * 2.75, 0.03, 9.15), Vector3(5.5, 0.03, 0.20), lmat)
		_add_box(root3d, Vector3(gx - side * 11.0, 0.03, 0.0), Vector3(0.45, 0.03, 0.45), lmat)


func _build_stadium_bowl(root3d: Node3D) -> void:
	var club: Dictionary = GameState.get_player_club()
	var home_accent := Color("#" + str(club.get("primary", "22d3ee")))
	_stadium_bowl = StadiumBowl3D.new()
	# Pitch is 105m x 68m (half 52.5m x 34.0m): 7.5m behind goal lines, 6.5m behind touchlines, wide 15m oval corners
	_stadium_bowl.build(root3d, 52.5, 34.0, 7.5, 6.5, 15.0, 1.0, home_accent, false)
	_led_mat = _stadium_bowl.led_material

	# 4 Corner Flags
	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color("#f8fafc")
	var flag_mat := StandardMaterial3D.new()
	flag_mat.albedo_color = Color("#22d3ee")
	flag_mat.emission_enabled = true
	flag_mat.emission = Color("#22d3ee")
	flag_mat.emission_energy_multiplier = 0.45
	_corner_flags.clear()
	for fx: float in [-52.5, 52.5]:
		for fz: float in [-34.0, 34.0]:
			_add_box(root3d, Vector3(fx, 0.85, fz), Vector3(0.08, 1.7, 0.08), pole_mat)
			var fl := _add_box(root3d, Vector3(fx + 0.32, 1.50, fz), Vector3(0.65, 0.42, 0.05), flag_mat)
			_corner_flags.append(fl)


func _build_goals(root3d: Node3D) -> void:
	var post_mat := StandardMaterial3D.new()
	post_mat.albedo_color = Color.WHITE
	for gx: float in [-52.5, 52.5]:
		_add_box(root3d, Vector3(gx, 1.25, -3.66), Vector3(0.20, 2.5, 0.20), post_mat)
		_add_box(root3d, Vector3(gx, 1.25, 3.66), Vector3(0.20, 2.5, 0.20), post_mat)
		_add_box(root3d, Vector3(gx, 2.48, 0.0), Vector3(0.20, 0.20, 7.52), post_mat)
		var back_x := gx + (2.5 if gx > 0.0 else -2.5)
		_add_box(root3d, Vector3(back_x, 1.1, -3.66), Vector3(0.10, 2.2, 0.10), post_mat)
		_add_box(root3d, Vector3(back_x, 1.1, 3.66), Vector3(0.10, 2.2, 0.10), post_mat)

	var net_shader: Shader = load("res://assets/shaders/goal_net.gdshader") if ResourceLoader.exists("res://assets/shaders/goal_net.gdshader") else null
	if net_shader != null:
		_net_left_mat = ShaderMaterial.new()
		_net_left_mat.shader = net_shader
		_net_right_mat = ShaderMaterial.new()
		_net_right_mat.shader = net_shader
		_net_left = _add_subdiv_box(root3d, Vector3(-53.8, 1.25, 0.0), Vector3(2.4, 2.45, 7.3), _net_left_mat)
		_net_right = _add_subdiv_box(root3d, Vector3(53.8, 1.25, 0.0), Vector3(2.4, 2.45, 7.3), _net_right_mat)
	else:
		var fallback_net := StandardMaterial3D.new()
		fallback_net.albedo_color = Color(0.85, 0.96, 1.0, 0.55)
		fallback_net.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_net_left = _add_box(root3d, Vector3(-53.8, 1.25, 0.0), Vector3(2.4, 2.45, 7.3), fallback_net)
		_net_right = _add_box(root3d, Vector3(53.8, 1.25, 0.0), Vector3(2.4, 2.45, 7.3), fallback_net)


func _add_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi


func _add_subdiv_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	bm.subdivide_width = 4
	bm.subdivide_height = 4
	bm.subdivide_depth = 6
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi


func _apply_team_colors() -> void:
	if engine == null:
		return
	var hc := Color("#" + str(engine.home_club.get("primary", "22d3ee"))).lightened(0.22)
	var h_sec := Color("#" + str(engine.home_club.get("secondary", "f8fafc")))
	var ac := Color("#" + str(engine.away_club.get("primary", "ef4444"))).lightened(0.22)
	var a_sec := Color("#" + str(engine.away_club.get("secondary", "111827")))
	if absf(hc.r - ac.r) + absf(hc.g - ac.g) + absf(hc.b - ac.b) < 0.45:
		ac = Color("#f97316")

	for i in range(mini(_home_rigs.size(), engine.home_players.size())):
		var num := int(engine.home_players[i].get("shirt", i + 1))
		if i == 0:
			Humanoid3DBuilder.update_footballer_kit(_home_rigs[i], Color("#facc15"), Color("#111827"), Color("#facc15"), num)
		else:
			Humanoid3DBuilder.update_footballer_kit(_home_rigs[i], hc, h_sec, hc, num)

	for i in range(mini(_away_rigs.size(), engine.away_players.size())):
		var num := int(engine.away_players[i].get("shirt", i + 1))
		if i == 0:
			Humanoid3DBuilder.update_footballer_kit(_away_rigs[i], Color("#34d399"), Color("#111827"), Color("#34d399"), num)
		else:
			Humanoid3DBuilder.update_footballer_kit(_away_rigs[i], ac, a_sec, ac, num)


func _process(delta: float) -> void:
	if engine == null or not is_inside_tree():
		return
	if not mode_3d:
		if _canvas2d != null:
			_canvas2d.queue_redraw()
		return

	var now_sec := Time.get_ticks_msec() * 0.001

	# Sync 22 articulated 3D footballers (position, facing yaw, run cycle, GK dive)
	for i in range(mini(11, engine.home_players.size())):
		var p: Dictionary = engine.home_players[i]
		var rig: Dictionary = _home_rigs[i]
		var r_node: Node3D = rig["root"]
		r_node.visible = not bool(p.get("sent_off", false))
		var pv: Vector2 = p["pos_v"]
		r_node.position = Vector3(pv.x - 52.5, 0.0, pv.y - 34.0)
		Humanoid3DBuilder.animate_footballer(
			rig,
			float(p.get("move_speed", 0.0)),
			float(p.get("anim_phase", 0.0)),
			float(p.get("yaw", PI * 0.5)),
			int(p.get("dive_dir", 0)),
			float(p.get("dive_timer", 0.0))
		)

	for i in range(mini(11, engine.away_players.size())):
		var p: Dictionary = engine.away_players[i]
		var rig: Dictionary = _away_rigs[i]
		var r_node: Node3D = rig["root"]
		r_node.visible = not bool(p.get("sent_off", false))
		var pv: Vector2 = p["pos_v"]
		r_node.position = Vector3(pv.x - 52.5, 0.0, pv.y - 34.0)
		Humanoid3DBuilder.animate_footballer(
			rig,
			float(p.get("move_speed", 0.0)),
			float(p.get("anim_phase", 0.0)),
			float(p.get("yaw", -PI * 0.5)),
			int(p.get("dive_dir", 0)),
			float(p.get("dive_timer", 0.0))
		)

	# Sync Ball & Shadow
	var bx := engine.ball_pos.x - 52.5
	var bz := engine.ball_pos.y - 34.0
	_ball3d.position = Vector3(bx, 0.46 + engine.ball_z, bz)
	_ball_shadow.position = Vector3(bx, 0.04, bz)

	# Subtle animated LED perimeter boards & fluttering corner flags
	if _led_mat != null:
		var pulse := 0.5 + 0.5 * sin(now_sec * 1.8)
		_led_mat.emission = Color("#22d3ee").lerp(Color("#10b981"), pulse * 0.35)
		_led_mat.emission_energy_multiplier = 0.75 + (1.2 if engine.goal_net_ripple > 0.1 else 0.0)
	for fl in _corner_flags:
		(fl as MeshInstance3D).rotation.y = sin(now_sec * 4.5) * 0.25

	# Goal net shader ripple ONLY on goal
	if _net_left_mat != null and _net_right_mat != null:
		if engine.goal_net_ripple > 0.0:
			var r_str := minf(engine.goal_net_ripple, 2.0)
			_net_right_mat.set_shader_parameter("ripple_strength", r_str if engine.last_goal_side == 0 else 0.0)
			_net_right_mat.set_shader_parameter("ripple_time", now_sec)
			_net_left_mat.set_shader_parameter("ripple_strength", r_str if engine.last_goal_side == 1 else 0.0)
			_net_left_mat.set_shader_parameter("ripple_time", now_sec)
		else:
			_net_left_mat.set_shader_parameter("ripple_strength", 0.0)
			_net_right_mat.set_shader_parameter("ripple_strength", 0.0)

	# 4 Camera Presets: Broadcast, Tactical, Behind-Goal, Drone
	if _cam3d != null and _cam3d.is_inside_tree():
		var target := Vector3(clampf(bx * 0.65, -24.0, 24.0), 0.0, clampf(bz * 0.35, -10.0, 10.0))
		var cam_pos := Vector3(target.x, 30.0, 40.0)
		if cam_preset == 1: # Taktik
			cam_pos = Vector3(target.x * 0.4, 54.0, 26.0)
		elif cam_preset == 2: # Kale Arkası
			cam_pos = Vector3(-66.0, 22.0, target.z * 0.5)
		elif cam_preset == 3: # Drone (smooth orbital aerial sweep)
			var ang := now_sec * 0.35
			cam_pos = Vector3(target.x + cos(ang) * 36.0, 38.0 + sin(ang * 0.7) * 5.0, target.z + sin(ang) * 32.0)
		_cam3d.position = _cam3d.position.lerp(cam_pos, clampf(delta * 5.0, 0.0, 1.0))
		if _cam3d.position.distance_to(target) > 0.5:
			_cam3d.look_at(target, Vector3.UP)
		if _stadium_bowl != null:
			_stadium_bowl.update_camera_visibility(_cam3d.position, delta)


class _Match2DCanvas extends Control:
	var engine: MatchEngine

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#0a3f27"), true)
		var sw := size.x / 12.0
		for i in range(0, 12, 2):
			draw_rect(Rect2(i * sw, 0, sw, size.y), Color("#0e5032"), true)

		var pad := 18.0
		var pw := size.x - pad * 2.0
		var ph := size.y - pad * 2.0
		var pr := Rect2(pad, pad, pw, ph)
		var lc := Color(0.85, 0.96, 1.0, 0.65)
		draw_rect(pr, lc, false, 2.0)
		draw_line(Vector2(size.x * 0.5, pad), Vector2(size.x * 0.5, size.y - pad), lc, 2.0)
		draw_arc(Vector2(size.x * 0.5, size.y * 0.5), ph * 0.14, 0, TAU, 32, lc, 2.0)
		draw_rect(Rect2(pad, size.y * 0.5 - ph * 0.28, pw * 0.14, ph * 0.56), lc, false, 2.0)
		draw_rect(Rect2(size.x - pad - pw * 0.14, size.y * 0.5 - ph * 0.28, pw * 0.14, ph * 0.56), lc, false, 2.0)

		if engine == null:
			return

		var hc := Color("#" + str(engine.home_club.get("primary", "22d3ee")))
		var ac := Color("#" + str(engine.away_club.get("primary", "ef4444")))
		for i in range(engine.home_players.size()):
			var p: Dictionary = engine.home_players[i]
			if bool(p.get("sent_off", false)):
				continue
			var pv: Vector2 = p["pos_v"]
			var pt := Vector2(pad + (pv.x / 105.0) * pw, pad + (pv.y / 68.0) * ph)
			var col := Color("#facc15") if i == 0 else hc
			var r := 10.0 if (i == 0 and float(p.get("dive_timer", 0.0)) > 0.05) else 8.0
			draw_circle(pt, r, col)
			draw_arc(pt, r, 0, TAU, 16, Color.WHITE, 1.5)
		for i in range(engine.away_players.size()):
			var p: Dictionary = engine.away_players[i]
			if bool(p.get("sent_off", false)):
				continue
			var pv: Vector2 = p["pos_v"]
			var pt := Vector2(pad + (pv.x / 105.0) * pw, pad + (pv.y / 68.0) * ph)
			var col := Color("#34d399") if i == 0 else ac
			var r := 10.0 if (i == 0 and float(p.get("dive_timer", 0.0)) > 0.05) else 8.0
			draw_circle(pt, r, col)
			draw_arc(pt, r, 0, TAU, 16, Color.WHITE, 1.5)

		var bpt := Vector2(pad + (engine.ball_pos.x / 105.0) * pw, pad + (engine.ball_pos.y / 68.0) * ph)
		var br := 5.0 + engine.ball_z * 0.7
		draw_circle(bpt + Vector2(2, 2), 4.5, Color(0, 0, 0, 0.4))
		draw_circle(bpt, br, Color.WHITE)
		draw_arc(bpt, br, 0, TAU, 16, ThemeManager.COL_CYAN_BRIGHT, 1.5)
