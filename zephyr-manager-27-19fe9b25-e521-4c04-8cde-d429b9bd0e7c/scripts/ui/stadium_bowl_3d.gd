class_name StadiumBowl3D
extends RefCounted

## ZEPHYR MANAGER 27 — Modern Open-Bowl Night Stadium 3D Builder
## Shared by 3D Tactical Pitch (tactical_pitch_view.gd) and Live 3D Match (match_pitch_renderer.gd).
## Features:
## - Wide, open oval/rounded-corner perimeter set back 5–7.5m from pitch lines (zero pit/cage feel).
## - Realistic 21°–25° gently sloped 2-tier seating bowl with smooth C1-continuous corners.
## - Soft blurred, mipmapped, low-contrast dark navy/charcoal crowd texture (zero Moiré/TV static).
## - Vertical fade into midnight sky + FogExp2 atmospheric depth + 4 corner night floodlights & beams.
## - Sleek low-profile LED perimeter boards + minimal floating roof rim (no cut-out white boxes).
## - Camera-aware sectional backface + opacity fade so no camera is ever obstructed.

const CORNER_SEGS := 8
const STRAIGHT_SEGS := 6
const STADIUM_GLB_PATH := "res://assets/models/emirates_stadium.glb"

var sections: Array = [] # Array of Dictionaries: {name, outward_dir, stand_mesh, stand_mat, roof_mesh, roof_mat, alpha, roof_alpha}
var led_material: StandardMaterial3D = null


static func configure_night_environment(env: Environment, is_match_scale: bool) -> void:
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#050e1a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.52, 0.70, 0.84)
	env.ambient_light_energy = 0.44
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	# Atmospheric depth fog (FogExp2 equivalent in Godot 4)
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color("#06111e")
	env.fog_light_energy = 0.78
	env.fog_density = 0.0052 if is_match_scale else 0.0105


static func make_soft_crowd_texture(home_accent: Color = Color("#22d3ee")) -> ImageTexture:
	var w := 256
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)

	# Muted, dark, low-contrast palette (navy/charcoal seats + subtle home accent + soft silhouettes)
	var accent_muted := home_accent.darkened(0.32).lerp(Color("#274973"), 0.30)
	var accent_soft := home_accent.darkened(0.48).lerp(Color("#1e3656"), 0.35)
	var seat_palette: Array[Color] = [
		Color("#132236"), Color("#182a42"), Color("#1d324d"), Color("#223855"),
		Color("#1a293e"), Color("#263b56"), Color("#2d435f"), Color("#1e3048"),
		Color("#344963"), Color("#25364c"), accent_muted, accent_soft,
	]

	# 1. Base smooth horizontal seating tiers (wide rows, no 1px stripes!)
	for y in range(h):
		var v := float(y) / float(h - 1)
		var row_phase := sin(v * 14.0 * TAU) * 0.5 + 0.5
		var base_c := Color("#101d2e").lerp(Color("#1f334d"), row_phase * 0.62)
		# Darken gently toward the top of the texture (upper rows)
		base_c = base_c.lerp(Color("#081220"), smoothstep(0.50, 1.0, v) * 0.55)
		for x in range(w):
			img.set_pixel(x, y, base_c)

	# 2. Soft low-contrast spectator silhouettes & seat clusters (organic blobs, not 1px noise)
	var rng := RandomNumberGenerator.new()
	rng.seed = 270827
	var rows := 14
	var row_h := float(h) / float(rows)
	for r in range(rows):
		var row_v := float(r) / float(rows)
		var cy := int((float(r) + 0.55) * row_h)
		var x := 0
		while x < w:
			var step_x := rng.randi_range(4, 7)
			if rng.randf() < 0.80:
				var col: Color = seat_palette[rng.randi() % seat_palette.size()]
				# Slight tonal variation, muted for upper rows
				col = col.lerp(Color("#091423"), row_v * 0.42)
				var bw := rng.randi_range(3, 5)
				var bh := rng.randi_range(3, 5)
				for dy in range(-bh / 2, bh / 2 + 1):
					var py := clampi(cy + dy, 0, h - 1)
					for dx in range(-bw / 2, bw / 2 + 1):
						var px := posmod(x + dx, w)
						var dist := sqrt(float(dx * dx + dy * dy)) / maxf(float(bw) * 0.65, 1.0)
						var blend := clampf(1.0 - dist, 0.0, 1.0) * 0.78
						if blend > 0.02:
							var cur := img.get_pixel(px, py)
							img.set_pixel(px, py, cur.lerp(col, blend))
			x += step_x

	# 3. 2-pass separable-style soft box/Gaussian blur (wraps horizontally for seamless tiling)
	for _pass in range(2):
		var tmp := img.duplicate() as Image
		for y in range(h):
			var y0 := maxi(y - 1, 0)
			var y2 := mini(y + 1, h - 1)
			for x in range(w):
				var x0 := posmod(x - 1, w)
				var x2 := posmod(x + 1, w)
				var c := (
					tmp.get_pixel(x, y) * 4.0 +
					tmp.get_pixel(x0, y) * 2.0 + tmp.get_pixel(x2, y) * 2.0 +
					tmp.get_pixel(x, y0) * 2.0 + tmp.get_pixel(x, y2) * 2.0 +
					tmp.get_pixel(x0, y0) + tmp.get_pixel(x2, y0) +
					tmp.get_pixel(x0, y2) + tmp.get_pixel(x2, y2)
				) / 16.0
				img.set_pixel(x, y, c)

	# 4. Generate full mipmap chain to permanently eliminate distance/angle Moiré
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _make_soft_glow_texture(size_px: int = 64) -> ImageTexture:
	var img := Image.create(size_px, size_px, false, Image.FORMAT_RGBA8)
	var half := float(size_px - 1) * 0.5
	for y in range(size_px):
		for x in range(size_px):
			var dx := (float(x) - half) / half
			var dy := (float(y) - half) / half
			var r := sqrt(dx * dx + dy * dy)
			var a := pow(clampf(1.0 - r, 0.0, 1.0), 2.4)
			img.set_pixel(x, y, Color(0.86, 0.95, 1.0, a))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _make_beam_texture(w: int = 64, h: int = 128) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var v := float(y) / float(h - 1) # 0 = top (at lamp), 1 = bottom (near pitch)
		# Soft fade in right at top, long smooth falloff toward pitch
		var v_fade := smoothstep(0.0, 0.08, v) * pow(clampf(1.0 - v, 0.0, 1.0), 1.65)
		for x in range(w):
			var u := (float(x) / float(w - 1)) * 2.0 - 1.0
			# Cone widens smoothly as v increases
			var half_width := lerpf(0.18, 0.96, v)
			var edge := clampf(1.0 - absf(u) / maxf(half_width, 0.01), 0.0, 1.0)
			var h_fade := pow(edge, 2.2)
			var a := v_fade * h_fade
			img.set_pixel(x, y, Color(0.78, 0.92, 1.0, a))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _make_led_texture(accent: Color) -> ImageTexture:
	var w := 128
	var h := 16
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var base := Color("#071828")
	var glow := accent.lerp(Color("#1ea8c8"), 0.55)
	for y in range(h):
		var v := float(y) / float(h - 1)
		var band := 1.0 - absf(v - 0.5) * 1.4
		for x in range(w):
			var u := float(x) / float(w - 1)
			var wave := 0.55 + 0.45 * sin(u * TAU * 3.0)
			var stripe := 0.25 if (y == 1 or y == h - 2) else 0.0
			var c := base.lerp(glow, clampf(band * wave * 0.65 + stripe, 0.0, 1.0))
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func build(
	root3d: Node3D,
	pitch_hx: float,
	pitch_hz: float,
	setback_x: float,
	setback_z: float,
	corner_r: float,
	scale_s: float,
	home_accent: Color = Color("#22d3ee"),
	omit_south: bool = false
) -> void:
	sections.clear()

	if ResourceLoader.exists(STADIUM_GLB_PATH):
		var stad_res := load(STADIUM_GLB_PATH)
		if stad_res is PackedScene:
			var stad_inst := (stad_res as PackedScene).instantiate() as Node3D
			stad_inst.name = "EmiratesStadiumGLB"
			# Raw GLB footprint is ~217.7 (X) x 76.5 (Y) x 256.5 (Z).
			# Fit cleanly around pitch perimeter while keeping match pitch unobstructed.
			var target_w := (pitch_hx + setback_x) * 3.1
			var target_l := (pitch_hz + setback_z) * 3.1
			var sx := target_w / 217.72
			var sz := target_l / 256.54
			var s_fit := maxf(sx, sz)
			stad_inst.scale = Vector3(s_fit, s_fit, s_fit)
			# Align stadium slightly below pitch plane so pitch lines never z-fight
			stad_inst.position = Vector3(0.0, -0.35 * scale_s, 0.0)
			root3d.add_child(stad_inst)
			# Keep sleek corner floodlights & night atmosphere
			_build_corner_floodlights(root3d, pitch_hx + setback_x, pitch_hz + setback_z, corner_r, scale_s, omit_south)
			return

	# Inner stand front wall perimeter (pulled back generously from pitch lines)
	var inner_hx := pitch_hx + setback_x
	var inner_hz := pitch_hz + setback_z
	var r := minf(corner_r, minf(inner_hx * 0.42, inner_hz * 0.42))

	var stand_shader: Shader = load("res://assets/shaders/stadium_stand.gdshader") if ResourceLoader.exists("res://assets/shaders/stadium_stand.gdshader") else null
	var crowd_tex := make_soft_crowd_texture(home_accent)

	# 1. Running-track / stadium surround border ring (dark matte slate-blue, lets emerald pitch pop)
	_build_track_surround(root3d, pitch_hx, pitch_hz, inner_hx + 24.0 * scale_s, inner_hz + 24.0 * scale_s)

	# 2. Thin, sleek lower-row LED advertising boards along the inner perimeter
	var led_hx := pitch_hx + setback_x * 0.72
	var led_hz := pitch_hz + setback_z * 0.72
	var led_r := maxf(r - setback_x * 0.25, 2.0 * scale_s)
	_build_led_boards(root3d, led_hx, led_hz, led_r, scale_s, home_accent, omit_south)

	# 3. 8 Seamless Curved-Corner Sloped Stand Sections + Minimal Roof Rim
	# Cross-section profile: [out_dist, y, uv_v]
	# Gentle 21.5° lower tier + subtle concourse + 25.5° upper tier (open, airy, never a pit/cage!)
	var stand_profile: Array = [
		[0.0, 0.0, 0.0],
		[0.0, 0.85 * scale_s, 0.03],
		[9.5 * scale_s, 4.55 * scale_s, 0.48],
		[10.8 * scale_s, 4.95 * scale_s, 0.52],
		[21.2 * scale_s, 9.95 * scale_s, 1.0],
	]

	# Sleek minimal floating roof overhang rim (thin, architectural, zero white box cutouts)
	var roof_profile: Array = [
		[13.2 * scale_s, 12.1 * scale_s, 0.0],
		[23.0 * scale_s, 11.4 * scale_s, 1.0],
	]

	var seg_defs := _build_perimeter_sections(inner_hx, inner_hz, r)
	var base_roof_mat := StandardMaterial3D.new()
	base_roof_mat.albedo_color = Color("#07111d")
	base_roof_mat.metallic = 0.28
	base_roof_mat.roughness = 0.72
	base_roof_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var fascia_mat := StandardMaterial3D.new()
	fascia_mat.albedo_color = Color("#0c1b2c")
	fascia_mat.roughness = 0.90

	for sdef in seg_defs:
		var sname: String = str(sdef["name"])
		if omit_south and (sname == "south" or sname == "se_corner" or sname == "sw_corner"):
			continue

		var pts: Array = sdef["pts"]
		var normals: Array = sdef["normals"]
		var arc_len: float = float(sdef["arc_len"])
		var out_dir: Vector2 = sdef["outward_dir"]

		# Stand seating mesh
		var stand_mesh := _extrude_profile_mesh(pts, normals, stand_profile, arc_len, scale_s, false)
		var stand_mi := MeshInstance3D.new()
		stand_mi.mesh = stand_mesh
		stand_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		var s_mat: Material
		if stand_shader != null:
			var sm := ShaderMaterial.new()
			sm.shader = stand_shader
			sm.set_shader_parameter("crowd_tex", crowd_tex)
			sm.set_shader_parameter("uv_tile", Vector2(maxf(arc_len / (18.0 * scale_s), 1.2), 1.0))
			sm.set_shader_parameter("sky_fade_color", Color("#050e1a"))
			sm.set_shader_parameter("brightness", 0.84)
			sm.set_shader_parameter("contrast", 0.68)
			sm.set_shader_parameter("vertical_fade_start", 0.44)
			sm.set_shader_parameter("vertical_fade_strength", 0.86)
			sm.set_shader_parameter("fade_alpha", 1.0)
			s_mat = sm
		else:
			var fm := StandardMaterial3D.new()
			fm.albedo_texture = crowd_tex
			fm.albedo_color = Color(0.55, 0.58, 0.64)
			fm.uv1_scale = Vector3(maxf(arc_len / (18.0 * scale_s), 1.2), 1.0, 1.0)
			fm.roughness = 0.95
			fm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			s_mat = fm
		stand_mi.material_override = s_mat
		root3d.add_child(stand_mi)

		# Subtle dark concourse divider lip (thin horizontal ribbon between lower & upper tiers)
		var lip_profile: Array = [
			[9.45 * scale_s, 4.52 * scale_s, 0.0],
			[9.45 * scale_s, 4.92 * scale_s, 0.5],
			[10.85 * scale_s, 4.96 * scale_s, 1.0],
		]
		var lip_mi := MeshInstance3D.new()
		lip_mi.mesh = _extrude_profile_mesh(pts, normals, lip_profile, arc_len, scale_s, false)
		lip_mi.material_override = fascia_mat
		lip_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stand_mi.add_child(lip_mi)

		# Minimal sleek roof rim mesh (independent material for smooth camera fade)
		var roof_mesh := _extrude_profile_mesh(pts, normals, roof_profile, arc_len, scale_s, true)
		var roof_mi := MeshInstance3D.new()
		roof_mi.mesh = roof_mesh
		roof_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var r_mat := base_roof_mat.duplicate() as StandardMaterial3D
		roof_mi.material_override = r_mat
		root3d.add_child(roof_mi)

		sections.append({
			"name": sname,
			"outward_dir": out_dir,
			"stand_mesh": stand_mi,
			"stand_mat": s_mat,
			"roof_mesh": roof_mi,
			"roof_mat": r_mat,
			"alpha": 1.0,
			"roof_alpha": 1.0,
		})

	# 4. 4 Corner Night Floodlight Towers with Soft Glowing Projectors & Volumetric Light Beams
	_build_corner_floodlights(root3d, inner_hx, inner_hz, r, scale_s, omit_south)


func update_camera_visibility(cam_pos: Vector3, delta: float) -> void:
	if sections.is_empty():
		return
	var cam_horiz := Vector2(cam_pos.x, cam_pos.z)
	if cam_horiz.length() < 1.0:
		return
	var cam_dir := cam_horiz.normalized()
	var blend_speed := clampf(delta * 9.0, 0.0, 1.0)

	for sec in sections:
		var out_dir: Vector2 = sec["outward_dir"]
		var dot := cam_dir.dot(out_dir)

		# Smoothly fade out stands on the camera's side so no camera is ever obstructed
		var target_stand := 1.0 - smoothstep(0.18, 0.48, dot)
		var target_roof := 1.0 - smoothstep(0.05, 0.34, dot)

		var cur_a: float = lerpf(float(sec["alpha"]), target_stand, blend_speed)
		var cur_ra: float = lerpf(float(sec["roof_alpha"]), target_roof, blend_speed)
		sec["alpha"] = cur_a
		sec["roof_alpha"] = cur_ra

		var stand_mi: MeshInstance3D = sec["stand_mesh"]
		var stand_mat: Material = sec["stand_mat"]
		stand_mi.visible = cur_a > 0.03
		if stand_mi.visible:
			if stand_mat is ShaderMaterial:
				(stand_mat as ShaderMaterial).set_shader_parameter("fade_alpha", cur_a)
			elif stand_mat is StandardMaterial3D:
				var sm := stand_mat as StandardMaterial3D
				sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if cur_a < 0.98 else BaseMaterial3D.TRANSPARENCY_DISABLED
				sm.albedo_color.a = cur_a

		var roof_mi: MeshInstance3D = sec["roof_mesh"]
		var roof_mat: StandardMaterial3D = sec["roof_mat"]
		roof_mi.visible = cur_ra > 0.03
		if roof_mi.visible:
			roof_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if cur_ra < 0.98 else BaseMaterial3D.TRANSPARENCY_DISABLED
			roof_mat.albedo_color.a = cur_ra


func _build_track_surround(root3d: Node3D, _pitch_hx: float, _pitch_hz: float, outer_hx: float, outer_hz: float) -> void:
	var apron := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(outer_hx * 2.2, outer_hz * 2.2)
	apron.mesh = pm
	apron.position = Vector3(0.0, -0.055, 0.0)
	var amat := StandardMaterial3D.new()
	amat.albedo_color = Color("#081520")
	amat.roughness = 0.95
	apron.material_override = amat
	root3d.add_child(apron)


func _build_led_boards(
	root3d: Node3D,
	led_hx: float,
	led_hz: float,
	led_r: float,
	scale_s: float,
	home_accent: Color,
	omit_south: bool
) -> void:
	var led_tex := _make_led_texture(home_accent)
	led_material = StandardMaterial3D.new()
	led_material.albedo_texture = led_tex
	led_material.albedo_color = Color("#12364c")
	led_material.emission_enabled = true
	led_material.emission_texture = led_tex
	led_material.emission = Color("#1ea8c8")
	led_material.emission_energy_multiplier = 0.62
	led_material.roughness = 0.45
	led_material.cull_mode = BaseMaterial3D.CULL_BACK

	var seg_defs := _build_perimeter_sections(led_hx, led_hz, led_r)
	var led_h := 0.88 * scale_s
	var led_profile: Array = [
		[0.0, 0.0, 0.0],
		[0.0, led_h, 1.0],
	]
	for sdef in seg_defs:
		var sname: String = str(sdef["name"])
		if omit_south and (sname == "south" or sname == "se_corner" or sname == "sw_corner"):
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = _extrude_profile_mesh(sdef["pts"], sdef["normals"], led_profile, float(sdef["arc_len"]), scale_s, false)
		mi.material_override = led_material
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root3d.add_child(mi)


func _build_corner_floodlights(
	root3d: Node3D,
	inner_hx: float,
	inner_hz: float,
	corner_r: float,
	scale_s: float,
	omit_south: bool
) -> void:
	var mast_mat := StandardMaterial3D.new()
	mast_mat.albedo_color = Color("#162333")
	mast_mat.metallic = 0.55
	mast_mat.roughness = 0.55

	var head_mat := StandardMaterial3D.new()
	head_mat.albedo_color = Color("#0f1b2a")
	head_mat.metallic = 0.45
	head_mat.roughness = 0.60

	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.albedo_color = Color("#f0f9ff")
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color("#dff4ff")
	lamp_mat.emission_energy_multiplier = 2.2
	lamp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var glow_tex := _make_soft_glow_texture(64)
	var glow_mat := StandardMaterial3D.new()
	glow_mat.albedo_texture = glow_tex
	glow_mat.albedo_color = Color(0.84, 0.94, 1.0, 0.42)
	glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	glow_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var beam_tex := _make_beam_texture(64, 128)
	var beam_mat := StandardMaterial3D.new()
	beam_mat.albedo_texture = beam_tex
	beam_mat.albedo_color = Color(0.76, 0.91, 1.0, 0.085 if not omit_south else 0.095)
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var cx_off := inner_hx - corner_r
	var cz_off := inner_hz - corner_r
	var radial_dist := corner_r + 17.5 * scale_s
	var mast_h := 24.5 * scale_s

	var corners: Array = [
		{"sx": -1.0, "sz": -1.0}, # NW
		{"sx": 1.0, "sz": -1.0},  # NE
		{"sx": -1.0, "sz": 1.0},  # SW
		{"sx": 1.0, "sz": 1.0},   # SE
	]

	for c in corners:
		var sx: float = float(c["sx"])
		var sz: float = float(c["sz"])
		# On 3D Tactical Pitch, keep the 2 far corners + subtle side-south corners slightly wider so nothing crowds the camera
		var extra_push := 5.0 * scale_s if (omit_south and sz > 0.0) else 0.0
		var px := sx * cx_off + sx * 0.7071 * (radial_dist + extra_push)
		var pz := sz * cz_off + sz * 0.7071 * (radial_dist + extra_push)

		var tower_root := Node3D.new()
		tower_root.position = Vector3(px, 0.0, pz)
		root3d.add_child(tower_root)

		# Sleek tapered steel pylon
		var pylon := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.42 * scale_s
		cyl.bottom_radius = 0.85 * scale_s
		cyl.height = mast_h
		cyl.radial_segments = 8
		pylon.mesh = cyl
		pylon.position = Vector3(0.0, mast_h * 0.5, 0.0)
		pylon.material_override = mast_mat
		pylon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tower_root.add_child(pylon)

		# Tilted floodlight head oriented toward the center of the pitch
		var head_node := Node3D.new()
		head_node.position = Vector3(0.0, mast_h, 0.0)
		tower_root.add_child(head_node)
		var aim_target := Vector3(-px * 0.65, 0.0, -pz * 0.65)
		head_node.basis = Basis.looking_at(aim_target - Vector3(0.0, mast_h, 0.0), Vector3.UP)

		var housing := MeshInstance3D.new()
		var hbm := BoxMesh.new()
		hbm.size = Vector3(5.6 * scale_s, 2.2 * scale_s, 0.65 * scale_s)
		housing.mesh = hbm
		housing.material_override = head_mat
		head_node.add_child(housing)

		# Subtle individual projector lamp clusters inside housing
		for lx in [-1.6, 0.0, 1.6]:
			for ly in [-0.45, 0.45]:
				var lamp := MeshInstance3D.new()
				var lbm := BoxMesh.new()
				lbm.size = Vector3(1.15 * scale_s, 0.52 * scale_s, 0.16 * scale_s)
				lamp.mesh = lbm
				lamp.position = Vector3(lx * scale_s, ly * scale_s, -0.35 * scale_s)
				lamp.material_override = lamp_mat
				head_node.add_child(lamp)

		# Soft glowing atmospheric halo around projector head
		var halo := MeshInstance3D.new()
		var hqm := QuadMesh.new()
		hqm.size = Vector2(14.5 * scale_s, 14.5 * scale_s)
		halo.mesh = hqm
		halo.position = Vector3(0.0, 0.0, -0.6 * scale_s)
		halo.material_override = glow_mat
		head_node.add_child(halo)

		# Soft volumetric floodlight beams angling down toward the pitch
		var beam_len := Vector3(px * 0.68, mast_h, pz * 0.68).length() * 0.92
		var beam_w := 19.0 * scale_s
		for rot_z: float in [0.0, 90.0]:
			var beam := MeshInstance3D.new()
			var bqm := QuadMesh.new()
			bqm.size = Vector2(beam_w, beam_len)
			beam.mesh = bqm
			# In head_node local space, -Z points toward the pitch center
			beam.position = Vector3(0.0, 0.0, -beam_len * 0.5 - 0.5 * scale_s)
			beam.rotation_degrees = Vector3(-90.0, 0.0, rot_z)
			beam.material_override = beam_mat
			head_node.add_child(beam)


func _build_perimeter_sections(hx: float, hz: float, r: float) -> Array:
	# Trace clockwise from above (X right, Z down):
	# North (-Z): left to right -> normal (0, -1)
	# NE corner: angle -PI/2 -> 0
	# East (+X): top to bottom -> normal (+1, 0)
	# SE corner: angle 0 -> +PI/2
	# South (+Z): right to left -> normal (0, +1)
	# SW corner: angle +PI/2 -> PI
	# West (-X): bottom to top -> normal (-1, 0)
	# NW corner: angle PI -> 3*PI/2
	var cx := hx - r
	var cz := hz - r
	var out: Array = []

	out.append(_make_straight_section("north", Vector2(-cx, -hz), Vector2(cx, -hz), Vector2(0.0, -1.0)))
	out.append(_make_corner_section("ne_corner", Vector2(cx, -cz), r, -PI * 0.5, 0.0))
	out.append(_make_straight_section("east", Vector2(hx, -cz), Vector2(hx, cz), Vector2(1.0, 0.0)))
	out.append(_make_corner_section("se_corner", Vector2(cx, cz), r, 0.0, PI * 0.5))
	out.append(_make_straight_section("south", Vector2(cx, hz), Vector2(-cx, hz), Vector2(0.0, 1.0)))
	out.append(_make_corner_section("sw_corner", Vector2(-cx, cz), r, PI * 0.5, PI))
	out.append(_make_straight_section("west", Vector2(-hx, cz), Vector2(-hx, -cz), Vector2(-1.0, 0.0)))
	out.append(_make_corner_section("nw_corner", Vector2(-cx, -cz), r, PI, PI * 1.5))
	return out


func _make_straight_section(sname: String, p0: Vector2, p1: Vector2, n_out: Vector2) -> Dictionary:
	var pts: Array = []
	var normals: Array = []
	for i in range(STRAIGHT_SEGS + 1):
		var t := float(i) / float(STRAIGHT_SEGS)
		pts.append(p0.lerp(p1, t))
		normals.append(n_out)
	return {
		"name": sname,
		"pts": pts,
		"normals": normals,
		"arc_len": p0.distance_to(p1),
		"outward_dir": n_out,
	}


func _make_corner_section(sname: String, center: Vector2, r: float, ang0: float, ang1: float) -> Dictionary:
	var pts: Array = []
	var normals: Array = []
	for i in range(CORNER_SEGS + 1):
		var t := float(i) / float(CORNER_SEGS)
		var a := lerpf(ang0, ang1, t)
		var n := Vector2(cos(a), sin(a))
		pts.append(center + n * r)
		normals.append(n)
	var mid_a := (ang0 + ang1) * 0.5
	return {
		"name": sname,
		"pts": pts,
		"normals": normals,
		"arc_len": absf(ang1 - ang0) * r,
		"outward_dir": Vector2(cos(mid_a), sin(mid_a)),
	}


func _extrude_profile_mesh(
	pts: Array,
	normals: Array,
	profile: Array,
	arc_len: float,
	_scale_s: float,
	flip_winding: bool
) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var n_pts := pts.size()
	var n_prof := profile.size()

	# Precompute cumulative UV.x along perimeter
	var u_coords: PackedFloat32Array = PackedFloat32Array()
	u_coords.resize(n_pts)
	var accum := 0.0
	u_coords[0] = 0.0
	for i in range(1, n_pts):
		var p_prev: Vector2 = pts[i - 1]
		var p_cur: Vector2 = pts[i]
		accum += p_prev.distance_to(p_cur)
		u_coords[i] = accum / maxf(arc_len, 0.001)

	for i in range(n_pts - 1):
		var p0: Vector2 = pts[i]
		var p1: Vector2 = pts[i + 1]
		var n0: Vector2 = normals[i]
		var n1: Vector2 = normals[i + 1]
		var u0 := u_coords[i]
		var u1 := u_coords[i + 1]

		for j in range(n_prof - 1):
			var d0: float = float(profile[j][0])
			var y0: float = float(profile[j][1])
			var v0: float = float(profile[j][2])
			var d1: float = float(profile[j + 1][0])
			var y1: float = float(profile[j + 1][1])
			var v1: float = float(profile[j + 1][2])

			var v_bl := Vector3(p0.x + n0.x * d0, y0, p0.y + n0.y * d0)
			var v_br := Vector3(p1.x + n1.x * d0, y0, p1.y + n1.y * d0)
			var v_tl := Vector3(p0.x + n0.x * d1, y1, p0.y + n0.y * d1)
			var v_tr := Vector3(p1.x + n1.x * d1, y1, p1.y + n1.y * d1)

			# Compute inward/upward face normal for crisp lighting
			var edge_along := v_br - v_bl
			var edge_up := v_tl - v_bl
			var face_n := edge_along.cross(edge_up).normalized()
			if flip_winding:
				face_n = -face_n

			st.set_normal(face_n)
			if not flip_winding:
				# Winding facing inward & upward toward the pitch center
				st.set_uv(Vector2(u0, v0))
				st.add_vertex(v_bl)
				st.set_uv(Vector2(u0, v1))
				st.add_vertex(v_tl)
				st.set_uv(Vector2(u1, v1))
				st.add_vertex(v_tr)

				st.set_uv(Vector2(u0, v0))
				st.add_vertex(v_bl)
				st.set_uv(Vector2(u1, v1))
				st.add_vertex(v_tr)
				st.set_uv(Vector2(u1, v0))
				st.add_vertex(v_br)
			else:
				st.set_uv(Vector2(u0, v0))
				st.add_vertex(v_bl)
				st.set_uv(Vector2(u1, v1))
				st.add_vertex(v_tr)
				st.set_uv(Vector2(u0, v1))
				st.add_vertex(v_tl)

				st.set_uv(Vector2(u0, v0))
				st.add_vertex(v_bl)
				st.set_uv(Vector2(u1, v0))
				st.add_vertex(v_br)
				st.set_uv(Vector2(u1, v1))
				st.add_vertex(v_tr)

	return st.commit()
