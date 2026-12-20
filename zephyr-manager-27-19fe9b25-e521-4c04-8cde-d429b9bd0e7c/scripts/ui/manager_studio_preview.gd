class_name ManagerStudioPreview
extends PanelContainer

## ZEPHYR MANAGER 27 — Interactive 3D/2D Manager Studio Preview
## - 3D Mode: Rotatable articulated 3D manager on a glowing studio pedestal (drag to rotate).
## - 2D Mode: Crisp tailored 2D portrait (or custom uploaded photo) that updates suit color live.

var mode_3d: bool = true
var suit_color: Color = Color("#0e7490")
var photo_texture: Texture2D = null

var _vp_container: SubViewportContainer
var _vp: SubViewport
var _mgr_rig: Dictionary = {}
var _mgr_root: Node3D
var _canvas2d: _Manager2DPortrait
var _dragging := false
var _last_drag_x := 0.0
var _yaw: float = 0.25


func _ready() -> void:
	custom_minimum_size = Vector2(150, 175)
	add_theme_stylebox_override("panel", ThemeManager.make_panel_style(Color(0.025, 0.075, 0.13, 0.96), ThemeManager.COL_CYAN, 10, 2))
	_build_views()
	set_suit_color(suit_color)
	set_mode_3d(mode_3d and GameState.render_3d_enabled and not GameState.webgl_fallback_2d)


func _build_views() -> void:
	var stack := Control.new()
	stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stack.custom_minimum_size = Vector2(130, 155)
	stack.clip_contents = true
	add_child(stack)

	_vp_container = SubViewportContainer.new()
	_vp_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vp_container.stretch = true
	_vp_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(_vp_container)

	_vp = SubViewport.new()
	_vp.size = Vector2i(220, 260)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp_container.add_child(_vp)

	var root3d := Node3D.new()
	_vp.add_child(root3d)

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#05111e")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.65, 0.80, 0.92)
	e.ambient_light_energy = 0.45
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.environment = e
	root3d.add_child(env)

	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-32, 30, 0)
	key_light.light_energy = 1.05
	root3d.add_child(key_light)

	var rim_light := OmniLight3D.new()
	rim_light.position = Vector3(-1.8, 2.2, -1.5)
	rim_light.light_color = Color("#22d3ee")
	rim_light.light_energy = 1.1
	rim_light.omni_range = 6.0
	root3d.add_child(rim_light)

	# Glowing studio pedestal
	var ped := MeshInstance3D.new()
	var pc := CylinderMesh.new()
	pc.top_radius = 0.72
	pc.bottom_radius = 0.82
	pc.height = 0.14
	ped.mesh = pc
	ped.position = Vector3(0.0, -0.07, 0.0)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color("#0c2438")
	pmat.emission_enabled = true
	pmat.emission = Color("#22d3ee")
	pmat.emission_energy_multiplier = 0.35
	ped.material_override = pmat
	root3d.add_child(ped)

	_mgr_rig = Humanoid3DBuilder.build_manager(suit_color)
	_mgr_root = _mgr_rig["root"]
	_mgr_root.rotation.y = _yaw
	root3d.add_child(_mgr_root)

	var cam := Camera3D.new()
	cam.fov = 36.0
	root3d.add_child(cam)
	cam.position = Vector3(0.0, 1.32, 3.35)
	if cam.is_inside_tree():
		cam.look_at(Vector3(0.0, 1.05, 0.0), Vector3.UP)
	else:
		cam.basis = Basis.looking_at(Vector3(0.0, -0.27, -3.35), Vector3.UP)

	_canvas2d = _Manager2DPortrait.new()
	_canvas2d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas2d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(_canvas2d)

	var hint := Label.new()
	hint.text = "< 3D Döndür >"
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top = -20
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 10)
	hint.add_theme_color_override("font_color", ThemeManager.COL_CYAN)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(hint)


func set_mode_3d(enabled: bool) -> void:
	mode_3d = enabled and GameState.render_3d_enabled and not GameState.webgl_fallback_2d
	if _vp_container != null:
		_vp_container.visible = mode_3d
	if _canvas2d != null:
		_canvas2d.visible = not mode_3d
		_canvas2d.queue_redraw()


func set_suit_color(col: Color) -> void:
	suit_color = col
	if not _mgr_rig.is_empty():
		Humanoid3DBuilder.update_manager_suit(_mgr_rig, suit_color)
	if _canvas2d != null:
		_canvas2d.suit_color = suit_color
		_canvas2d.queue_redraw()


func set_photo_texture(tex: Texture2D) -> void:
	photo_texture = tex
	if _canvas2d != null:
		_canvas2d.photo_texture = tex
		_canvas2d.queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not mode_3d:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		_last_drag_x = event.position.x
	elif event is InputEventMouseMotion and _dragging:
		var dx: float = event.position.x - _last_drag_x
		_last_drag_x = event.position.x
		_yaw += dx * 0.022
		if _mgr_root != null:
			_mgr_root.rotation.y = _yaw
	elif event is InputEventScreenDrag:
		_yaw += event.relative.x * 0.022
		if _mgr_root != null:
			_mgr_root.rotation.y = _yaw


func _process(delta: float) -> void:
	if not is_inside_tree() or not mode_3d or _mgr_root == null:
		return
	if not _dragging:
		_yaw += delta * 0.35
		_mgr_root.rotation.y = _yaw


class _Manager2DPortrait extends Control:
	var suit_color: Color = Color("#0e7490")
	var photo_texture: Texture2D = null

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#071525"), true)
		if photo_texture != null:
			draw_texture_rect(photo_texture, Rect2(Vector2(6, 6), size - Vector2(12, 12)), false)
			return
		var cx := size.x * 0.5
		var cy := size.y * 0.5
		# Suit shoulders & jacket
		var pts := PackedVector2Array([
			Vector2(cx - 52, size.y),
			Vector2(cx - 46, cy + 16),
			Vector2(cx - 18, cy + 4),
			Vector2(cx + 18, cy + 4),
			Vector2(cx + 46, cy + 16),
			Vector2(cx + 52, size.y),
		])
		draw_colored_polygon(pts, suit_color)
		# White shirt collar V
		var shirt := PackedVector2Array([
			Vector2(cx - 14, cy + 4),
			Vector2(cx + 14, cy + 4),
			Vector2(cx, cy + 44),
		])
		draw_colored_polygon(shirt, Color("#f8fafc"))
		# Cyan tie
		var tie := PackedVector2Array([
			Vector2(cx - 4, cy + 10),
			Vector2(cx + 4, cy + 10),
			Vector2(cx + 6, cy + 48),
			Vector2(cx, cy + 56),
			Vector2(cx - 6, cy + 48),
		])
		draw_colored_polygon(tie, ThemeManager.COL_CYAN_BRIGHT)
		# Neck & Head
		draw_rect(Rect2(cx - 9, cy - 10, 18, 18), Color("#d4a485"), true)
		draw_circle(Vector2(cx, cy - 26), 24.0, Color("#e2b89b"))
		# Hair
		draw_arc(Vector2(cx, cy - 30), 24.0, PI, TAU, 20, Color("#1e293b"), 10.0)
		# Eyes
		draw_circle(Vector2(cx - 8, cy - 26), 2.5, Color("#0f172a"))
		draw_circle(Vector2(cx + 8, cy - 26), 2.5, Color("#0f172a"))
