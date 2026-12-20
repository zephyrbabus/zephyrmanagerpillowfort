class_name Humanoid3DBuilder
extends RefCounted

## ZEPHYR MANAGER 27 — Articulated Multi-Part 3D Humanoid Footballer & Manager Builder
## Zero single-piece cylinders/capsules/cubes: every character has hierarchical limbs,
## torso, shorts/trousers, head, hair, boots/shoes, GK gloves, jersey number, and smooth animation.

static var _shared_head_mesh: SphereMesh
static var _shared_hair_mesh: SphereMesh
static var _shared_torso_mesh: BoxMesh
static var _shared_shorts_mesh: BoxMesh
static var _shared_upper_limb_mesh: BoxMesh
static var _shared_lower_limb_mesh: BoxMesh
static var _shared_hand_mesh: SphereMesh
static var _shared_boot_mesh: BoxMesh
static var _shared_shadow_mesh: CylinderMesh
static var _shared_shadow_mat: StandardMaterial3D

const PLAYER_GLB_PATH := "res://assets/models/player.glb"
static var _player_glb_scene: PackedScene = null
static var _player_glb_checked := false


static func _get_player_glb() -> PackedScene:
	if not _player_glb_checked:
		_player_glb_checked = true
		if ResourceLoader.exists(PLAYER_GLB_PATH):
			var res := load(PLAYER_GLB_PATH)
			if res is PackedScene:
				_player_glb_scene = res
	return _player_glb_scene


static func _find_anim_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for c in node.get_children():
		var found := _find_anim_player(c)
		if found != null:
			return found
	return null


static func _apply_glb_kit(node: Node, mat_jersey: StandardMaterial3D, mat_shorts: StandardMaterial3D, mat_sock: StandardMaterial3D) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var nm := mi.name.to_lower()
		if nm.find("shirt") != -1:
			mi.material_override = mat_jersey
		elif nm.find("short") != -1:
			mi.material_override = mat_shorts
		elif nm.find("sock") != -1:
			mi.material_override = mat_sock
	for c in node.get_children():
		_apply_glb_kit(c, mat_jersey, mat_shorts, mat_sock)




static func _ensure_shared_meshes() -> void:
	if _shared_head_mesh != null:
		return
	_shared_head_mesh = SphereMesh.new()
	_shared_head_mesh.radius = 0.21
	_shared_head_mesh.height = 0.44
	_shared_head_mesh.radial_segments = 12
	_shared_head_mesh.rings = 8

	_shared_hair_mesh = SphereMesh.new()
	_shared_hair_mesh.radius = 0.225
	_shared_hair_mesh.height = 0.28
	_shared_hair_mesh.radial_segments = 10
	_shared_hair_mesh.rings = 6

	_shared_torso_mesh = BoxMesh.new()
	_shared_torso_mesh.size = Vector3(0.56, 0.66, 0.30)

	_shared_shorts_mesh = BoxMesh.new()
	_shared_shorts_mesh.size = Vector3(0.52, 0.28, 0.29)

	_shared_upper_limb_mesh = BoxMesh.new()
	_shared_upper_limb_mesh.size = Vector3(0.17, 0.42, 0.17)

	_shared_lower_limb_mesh = BoxMesh.new()
	_shared_lower_limb_mesh.size = Vector3(0.15, 0.40, 0.15)

	_shared_hand_mesh = SphereMesh.new()
	_shared_hand_mesh.radius = 0.085
	_shared_hand_mesh.height = 0.17
	_shared_hand_mesh.radial_segments = 8
	_shared_hand_mesh.rings = 6

	_shared_boot_mesh = BoxMesh.new()
	_shared_boot_mesh.size = Vector3(0.17, 0.11, 0.28)

	_shared_shadow_mesh = CylinderMesh.new()
	_shared_shadow_mesh.top_radius = 0.58
	_shared_shadow_mesh.bottom_radius = 0.58
	_shared_shadow_mesh.height = 0.03
	_shared_shadow_mesh.radial_segments = 14

	_shared_shadow_mat = StandardMaterial3D.new()
	_shared_shadow_mat.albedo_color = Color(0.0, 0.0, 0.0, 0.42)
	_shared_shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shared_shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


static func _make_mat(col: Color, rough: float = 0.72, emit_strength: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	if emit_strength > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emit_strength
	return m


## Builds a multi-part articulated 3D footballer rig scaled for pitch visibility (~2.25m visual height).
## Returns Dictionary with root Node3D, limb pivots, materials, and jersey Label3D.
static func build_footballer(
	jersey_col: Color,
	shorts_col: Color,
	sock_col: Color,
	skin_col: Color,
	hair_col: Color,
	shirt_num: int,
	is_gk: bool
) -> Dictionary:
	_ensure_shared_meshes()

	var root := Node3D.new()
	var body_pivot := Node3D.new()
	body_pivot.scale = Vector3(1.18, 1.18, 1.18)
	root.add_child(body_pivot)

	# Ground shadow
	var shadow := MeshInstance3D.new()
	shadow.mesh = _shared_shadow_mesh
	shadow.material_override = _shared_shadow_mat
	shadow.position = Vector3(0.0, 0.03, 0.0)
	root.add_child(shadow)

	var mat_jersey := _make_mat(jersey_col, 0.65, 0.18)
	var mat_shorts := _make_mat(shorts_col, 0.75, 0.08)
	var mat_sock := _make_mat(sock_col, 0.78, 0.10)
	var mat_skin := _make_mat(skin_col, 0.68, 0.0)
	var mat_hair := _make_mat(hair_col, 0.85, 0.0)
	var mat_boot := _make_mat(Color("#111827") if not is_gk else Color("#f8fafc"), 0.45, 0.0)
	var mat_hand := _make_mat(Color("#fef08a") if is_gk else skin_col, 0.55, 0.25 if is_gk else 0.0)

	var player_scene := _get_player_glb()
	if player_scene != null:
		var model := player_scene.instantiate() as Node3D
		# Mixamo GLB is in centimeters (~180 units tall); scale to match ~2.0m field player height
		model.scale = Vector3(0.011, 0.011, 0.011)
		body_pivot.add_child(model)
		_apply_glb_kit(model, mat_jersey, mat_shorts, mat_sock)

		var num_lbl_glb := Label3D.new()
		num_lbl_glb.text = str(shirt_num)
		num_lbl_glb.font_size = 54
		num_lbl_glb.pixel_size = 0.0055
		num_lbl_glb.outline_size = 8
		num_lbl_glb.outline_modulate = Color(0.02, 0.05, 0.10, 0.95)
		num_lbl_glb.modulate = Color.WHITE
		num_lbl_glb.position = Vector3(0.0, 1.38, -0.22)
		num_lbl_glb.rotation_degrees = Vector3(0.0, 180.0, 0.0)
		body_pivot.add_child(num_lbl_glb)

		var ap := _find_anim_player(model)
		var anim_name := ""
		if ap != null:
			var list := ap.get_animation_list()
			if not list.is_empty():
				anim_name = list[0]
				var anim := ap.get_animation(anim_name)
				if anim != null:
					anim.loop_mode = Animation.LOOP_LINEAR
				ap.play(anim_name)

		return {
			"root": root,
			"body": body_pivot,
			"is_glb": true,
			"anim_player": ap,
			"anim_name": anim_name,
			"mat_jersey": mat_jersey,
			"mat_shorts": mat_shorts,
			"mat_sock": mat_sock,
			"mat_hand": mat_hand,
			"num_lbl": num_lbl_glb,
			"is_gk": is_gk,
		}

	# Pelvis / Hips root (y = 0.92)
	var hips := Node3D.new()
	hips.position = Vector3(0.0, 0.92, 0.0)
	body_pivot.add_child(hips)

	var shorts_mi := MeshInstance3D.new()
	shorts_mi.mesh = _shared_shorts_mesh
	shorts_mi.material_override = mat_shorts
	shorts_mi.position = Vector3(0.0, 0.0, 0.0)
	hips.add_child(shorts_mi)

	# Torso (jersey)
	var torso := Node3D.new()
	torso.position = Vector3(0.0, 0.45, 0.0)
	hips.add_child(torso)

	var torso_mi := MeshInstance3D.new()
	torso_mi.mesh = _shared_torso_mesh
	torso_mi.material_override = mat_jersey
	torso.add_child(torso_mi)

	# Back jersey number (Label3D)
	var num_lbl := Label3D.new()
	num_lbl.text = str(shirt_num)
	num_lbl.font_size = 54
	num_lbl.pixel_size = 0.0055
	num_lbl.outline_size = 8
	num_lbl.outline_modulate = Color(0.02, 0.05, 0.10, 0.95)
	num_lbl.modulate = Color.WHITE
	num_lbl.position = Vector3(0.0, 0.04, -0.17)
	num_lbl.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	torso.add_child(num_lbl)

	# Head + Hair
	var head_mi := MeshInstance3D.new()
	head_mi.mesh = _shared_head_mesh
	head_mi.material_override = mat_skin
	head_mi.position = Vector3(0.0, 0.54, 0.0)
	torso.add_child(head_mi)

	var hair_mi := MeshInstance3D.new()
	hair_mi.mesh = _shared_hair_mesh
	hair_mi.material_override = mat_hair
	hair_mi.position = Vector3(0.0, 0.62, -0.02)
	torso.add_child(hair_mi)

	# Left & Right Arms (pivoted at shoulders)
	var l_arm := _build_arm_limb(Vector3(-0.37, 0.25, 0.0), mat_jersey, mat_skin, mat_hand, is_gk)
	var r_arm := _build_arm_limb(Vector3(0.37, 0.25, 0.0), mat_jersey, mat_skin, mat_hand, is_gk)
	torso.add_child(l_arm)
	torso.add_child(r_arm)

	# Left & Right Legs (pivoted at hips)
	var l_leg := _build_leg_limb(Vector3(-0.15, -0.08, 0.0), mat_shorts, mat_skin, mat_sock, mat_boot)
	var r_leg := _build_leg_limb(Vector3(0.15, -0.08, 0.0), mat_shorts, mat_skin, mat_sock, mat_boot)
	hips.add_child(l_leg)
	hips.add_child(r_leg)

	return {
		"root": root,
		"body": body_pivot,
		"hips": hips,
		"torso": torso,
		"l_arm": l_arm,
		"r_arm": r_arm,
		"l_leg": l_leg,
		"r_leg": r_leg,
		"mat_jersey": mat_jersey,
		"mat_shorts": mat_shorts,
		"mat_sock": mat_sock,
		"mat_hand": mat_hand,
		"num_lbl": num_lbl,
		"is_gk": is_gk,
	}


static func _build_arm_limb(offset: Vector3, mat_sleeve: StandardMaterial3D, mat_skin: StandardMaterial3D, mat_hand: StandardMaterial3D, is_gk: bool) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = offset

	var upper := MeshInstance3D.new()
	upper.mesh = _shared_upper_limb_mesh
	upper.material_override = mat_sleeve
	upper.scale = Vector3(0.85, 0.72, 0.85)
	upper.position = Vector3(0.0, -0.15, 0.0)
	pivot.add_child(upper)

	var lower := MeshInstance3D.new()
	lower.mesh = _shared_lower_limb_mesh
	lower.material_override = mat_sleeve if is_gk else mat_skin
	lower.scale = Vector3(0.76, 0.72, 0.76)
	lower.position = Vector3(0.0, -0.42, 0.0)
	pivot.add_child(lower)

	var hand := MeshInstance3D.new()
	hand.mesh = _shared_hand_mesh
	hand.material_override = mat_hand
	hand.scale = Vector3(1.35, 1.35, 1.35) if is_gk else Vector3.ONE
	hand.position = Vector3(0.0, -0.58, 0.0)
	pivot.add_child(hand)

	return pivot


static func _build_leg_limb(offset: Vector3, mat_shorts: StandardMaterial3D, mat_skin: StandardMaterial3D, mat_sock: StandardMaterial3D, mat_boot: StandardMaterial3D) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = offset

	var thigh := MeshInstance3D.new()
	thigh.mesh = _shared_upper_limb_mesh
	thigh.material_override = mat_shorts
	thigh.position = Vector3(0.0, -0.18, 0.0)
	pivot.add_child(thigh)

	var knee := MeshInstance3D.new()
	knee.mesh = _shared_lower_limb_mesh
	knee.material_override = mat_skin
	knee.scale = Vector3(0.92, 0.32, 0.92)
	knee.position = Vector3(0.0, -0.40, 0.0)
	pivot.add_child(knee)

	var shin := MeshInstance3D.new()
	shin.mesh = _shared_lower_limb_mesh
	shin.material_override = mat_sock
	shin.position = Vector3(0.0, -0.60, 0.0)
	pivot.add_child(shin)

	var boot := MeshInstance3D.new()
	boot.mesh = _shared_boot_mesh
	boot.material_override = mat_boot
	boot.position = Vector3(0.0, -0.80, 0.06)
	pivot.add_child(boot)

	return pivot


static func update_footballer_kit(rig: Dictionary, jersey_col: Color, shorts_col: Color, sock_col: Color, shirt_num: int) -> void:
	var mj: StandardMaterial3D = rig["mat_jersey"]
	mj.albedo_color = jersey_col
	mj.emission = jersey_col
	var ms: StandardMaterial3D = rig["mat_shorts"]
	ms.albedo_color = shorts_col
	ms.emission = shorts_col
	var mk: StandardMaterial3D = rig["mat_sock"]
	mk.albedo_color = sock_col
	mk.emission = sock_col
	var nl: Label3D = rig["num_lbl"]
	nl.text = str(shirt_num)


## Drives smooth running stride, idle breathing, facing yaw, and GK dive animations
static func animate_footballer(rig: Dictionary, speed: float, phase: float, yaw: float, dive_dir: int, dive_timer: float) -> void:
	var body: Node3D = rig["body"]
	if rig.get("is_glb", false):
		body.rotation.y = yaw
		var ap: AnimationPlayer = rig.get("anim_player", null)
		if dive_timer > 0.04 and dive_dir != 0:
			var k := clampf(dive_timer * 2.2, 0.0, 1.0)
			body.rotation.z = float(dive_dir) * 1.32 * k
			body.position.y = 0.55 * k
			if ap != null:
				ap.speed_scale = 0.4
			return
		body.rotation.z = 0.0
		var run_b := clampf(speed / 7.5, 0.0, 1.4)
		body.position.y = absf(cos(phase)) * 0.04 * run_b if run_b > 0.08 else 0.0
		if ap != null:
			ap.speed_scale = maxf(0.15, run_b * 1.25) if run_b > 0.08 else 0.12
		return

	var hips: Node3D = rig["hips"]
	var torso: Node3D = rig["torso"]
	var l_arm: Node3D = rig["l_arm"]
	var r_arm: Node3D = rig["r_arm"]
	var l_leg: Node3D = rig["l_leg"]
	var r_leg: Node3D = rig["r_leg"]

	body.rotation.y = yaw

	if dive_timer > 0.04 and dive_dir != 0:
		# Goalkeeper full lateral dive extension
		var k := clampf(dive_timer * 2.2, 0.0, 1.0)
		body.rotation.z = float(dive_dir) * 1.32 * k
		body.position.y = 0.55 * k
		l_arm.rotation = Vector3(-2.6 * k, 0.0, 0.25)
		r_arm.rotation = Vector3(-2.6 * k, 0.0, -0.25)
		l_leg.rotation.x = 0.35 * k
		r_leg.rotation.x = -0.20 * k
		torso.rotation.x = 0.10
		return

	body.rotation.z = 0.0
	body.position.y = 0.0

	var run_blend := clampf(speed / 7.5, 0.0, 1.15)
	if run_blend > 0.06:
		var swing := sin(phase)
		var leg_ang := swing * 0.78 * run_blend
		var arm_ang := -swing * 0.68 * run_blend
		l_leg.rotation.x = leg_ang
		r_leg.rotation.x = -leg_ang
		l_arm.rotation = Vector3(arm_ang, 0.0, 0.10)
		r_arm.rotation = Vector3(-arm_ang, 0.0, -0.10)
		hips.position.y = 0.92 + absf(cos(phase)) * 0.08 * run_blend
		torso.rotation.x = 0.16 * run_blend
	else:
		# Subtle idle breathing
		var breath := sin(phase * 0.35) * 0.03
		l_leg.rotation.x = 0.0
		r_leg.rotation.x = 0.0
		l_arm.rotation = Vector3(0.06, 0.0, 0.12 + breath)
		r_arm.rotation = Vector3(0.06, 0.0, -0.12 - breath)
		hips.position.y = 0.92 + breath * 0.35
		torso.rotation.x = 0.02


## Builds an articulated 3D Manager in tailored suit for the Manager Studio (no cylinder/cube!)
static func build_manager(suit_col: Color, hair_col: Color = Color("#1e293b"), skin_col: Color = Color("#e2b89b")) -> Dictionary:
	_ensure_shared_meshes()

	var root := Node3D.new()
	var mat_suit := _make_mat(suit_col, 0.58, 0.06)
	var mat_trouser := _make_mat(suit_col.darkened(0.22), 0.65, 0.04)
	var mat_shirt := _make_mat(Color("#f8fafc"), 0.55, 0.0)
	var mat_tie := _make_mat(Color("#22d3ee"), 0.40, 0.25)
	var mat_skin := _make_mat(skin_col, 0.65, 0.0)
	var mat_hair := _make_mat(hair_col, 0.80, 0.0)
	var mat_shoe := _make_mat(Color("#0f172a"), 0.32, 0.0)

	var hips := Node3D.new()
	hips.position = Vector3(0.0, 0.92, 0.0)
	root.add_child(hips)

	var pelvis_mi := MeshInstance3D.new()
	pelvis_mi.mesh = _shared_shorts_mesh
	pelvis_mi.material_override = mat_trouser
	hips.add_child(pelvis_mi)

	var torso := Node3D.new()
	torso.position = Vector3(0.0, 0.46, 0.0)
	hips.add_child(torso)

	# Suit Jacket
	var jacket_mi := MeshInstance3D.new()
	var jbm := BoxMesh.new()
	jbm.size = Vector3(0.60, 0.70, 0.32)
	jacket_mi.mesh = jbm
	jacket_mi.material_override = mat_suit
	torso.add_child(jacket_mi)

	# Crisp White Shirt V-panel
	var shirt_mi := MeshInstance3D.new()
	var sbm := BoxMesh.new()
	sbm.size = Vector3(0.20, 0.44, 0.04)
	shirt_mi.mesh = sbm
	shirt_mi.material_override = mat_shirt
	shirt_mi.position = Vector3(0.0, 0.11, 0.155)
	torso.add_child(shirt_mi)

	# Cyan Tie
	var tie_mi := MeshInstance3D.new()
	var tbm := BoxMesh.new()
	tbm.size = Vector3(0.06, 0.38, 0.03)
	tie_mi.mesh = tbm
	tie_mi.material_override = mat_tie
	tie_mi.position = Vector3(0.0, 0.07, 0.178)
	torso.add_child(tie_mi)

	# Head + Hair
	var head_mi := MeshInstance3D.new()
	head_mi.mesh = _shared_head_mesh
	head_mi.material_override = mat_skin
	head_mi.position = Vector3(0.0, 0.56, 0.0)
	torso.add_child(head_mi)

	var hair_mi := MeshInstance3D.new()
	hair_mi.mesh = _shared_hair_mesh
	hair_mi.material_override = mat_hair
	hair_mi.position = Vector3(0.0, 0.64, -0.02)
	torso.add_child(hair_mi)

	# Arms in suit sleeves
	var l_arm := _build_arm_limb(Vector3(-0.39, 0.26, 0.0), mat_suit, mat_suit, mat_skin, false)
	var r_arm := _build_arm_limb(Vector3(0.39, 0.26, 0.0), mat_suit, mat_suit, mat_skin, false)
	l_arm.rotation = Vector3(0.12, 0.0, 0.10)
	r_arm.rotation = Vector3(-0.22, 0.0, -0.14)
	torso.add_child(l_arm)
	torso.add_child(r_arm)

	# Trousers + Dress Shoes
	var l_leg := _build_leg_limb(Vector3(-0.15, -0.08, 0.0), mat_trouser, mat_trouser, mat_trouser, mat_shoe)
	var r_leg := _build_leg_limb(Vector3(0.15, -0.08, 0.0), mat_trouser, mat_trouser, mat_trouser, mat_shoe)
	hips.add_child(l_leg)
	hips.add_child(r_leg)

	return {
		"root": root,
		"torso": torso,
		"l_arm": l_arm,
		"r_arm": r_arm,
		"mat_suit": mat_suit,
		"mat_trouser": mat_trouser,
		"mat_tie": mat_tie,
	}


static func update_manager_suit(rig: Dictionary, suit_col: Color) -> void:
	if rig.has("mat_suit"):
		var ms: StandardMaterial3D = rig["mat_suit"]
		ms.albedo_color = suit_col
		ms.emission = suit_col
	if rig.has("mat_trouser"):
		var mt: StandardMaterial3D = rig["mat_trouser"]
		mt.albedo_color = suit_col.darkened(0.22)
		mt.emission = suit_col.darkened(0.22)
