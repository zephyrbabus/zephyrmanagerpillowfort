class_name BallPhysics
extends RefCounted

## ZEPHYR MANAGER 27 — 3D Vector Ball Physics (Ball.gd)
## Coordinate space: X in [0..105] (length), Y >= 0 (height), Z in [0..68] (width).
## Simulates 3D velocity, gravity, grass friction, Magnus curve (spin), and goalpost/crossbar bounce.

const PITCH_L := 105.0
const PITCH_W := 68.0
const GOAL_Z_MIN := 30.34
const GOAL_Z_MAX := 37.66
const GOAL_HEIGHT := 2.44
const GRAVITY := -18.0
const GRASS_FRICTION := 1.85
const AIR_DRAG := 0.24
const BOUNCE_RESTITUTION := 0.56
const POST_RADIUS := 0.32

var pos: Vector3 = Vector3(PITCH_L * 0.5, 0.22, PITCH_W * 0.5)
var vel: Vector3 = Vector3.ZERO
var spin: Vector3 = Vector3.ZERO # spin.y produces lateral Magnus curve; spin.z produces topspin/backspin
var in_flight_shot: bool = false
var shot_team: int = -1
var shot_shooter_idx: int = -1
var shot_start_dist: float = 0.0
var shot_xg: float = 0.0
var last_touch_team: int = 0


func reset_center() -> void:
	pos = Vector3(PITCH_L * 0.5, 0.22, PITCH_W * 0.5)
	vel = Vector3.ZERO
	spin = Vector3.ZERO
	in_flight_shot = false
	shot_team = -1
	shot_shooter_idx = -1
	shot_start_dist = 0.0
	shot_xg = 0.0


func pos_2d() -> Vector2:
	return Vector2(pos.x, pos.z)


func set_carried(carrier_pos: Vector2, attack_dir: float) -> void:
	pos = Vector3(carrier_pos.x + attack_dir * 0.85, 0.22, carrier_pos.y)
	vel = Vector3.ZERO
	spin = Vector3.ZERO
	in_flight_shot = false


func launch_pass(from_2d: Vector2, to_2d: Vector2, speed: float, loft: float = 0.0) -> void:
	pos = Vector3(from_2d.x, 0.22, from_2d.y)
	var delta2 := to_2d - from_2d
	var d := delta2.length()
	var dir2 := (delta2 / d) if d > 0.001 else Vector2(1.0, 0.0)
	vel = Vector3(dir2.x * speed, loft, dir2.y * speed)
	spin = Vector3(0.0, randf_range(-0.6, 0.6), 0.0)
	in_flight_shot = false


func launch_shot(from_2d: Vector2, target_x: float, target_y: float, target_z: float, speed: float, magnus_spin: float, team_idx: int, shooter_idx: int, xg: float) -> void:
	pos = Vector3(from_2d.x, 0.25, from_2d.y)
	var target := Vector3(target_x, target_y, target_z)
	var delta := target - pos
	var horiz_dist := maxf(0.1, Vector2(delta.x, delta.z).length())
	var flight_t := maxf(0.18, horiz_dist / maxf(10.0, speed))
	var vx := delta.x / flight_t
	var vz := delta.z / flight_t
	# Solve ballistic vertical velocity to reach target_y at flight_t under GRAVITY
	var vy := (delta.y - 0.5 * GRAVITY * flight_t * flight_t) / flight_t
	if is_nan(vx) or is_nan(vy) or is_nan(vz) or is_inf(vx) or is_inf(vy) or is_inf(vz):
		vx = 20.0 if team_idx == 0 else -20.0
		vy = 4.0
		vz = 0.0
	vel = Vector3(vx, clampf(vy, 1.5, 13.5), vz)
	spin = Vector3(0.0, magnus_spin, randf_range(-1.2, 1.2))
	in_flight_shot = true
	shot_team = team_idx
	shot_shooter_idx = shooter_idx
	shot_start_dist = horiz_dist
	shot_xg = xg
	last_touch_team = team_idx


func predict_at_goal_line(goal_x: float) -> Dictionary:
	if absf(vel.x) < 0.5 or is_nan(vel.x):
		return {"valid": false, "y": pos.y, "z": pos.z, "t": 0.0}
	var t := (goal_x - pos.x) / vel.x
	if t < 0.0 or t > 3.0 or is_nan(t) or is_inf(t):
		return {"valid": false, "y": pos.y, "z": pos.z, "t": 0.0}
	var pred_y := maxf(0.0, pos.y + vel.y * t + 0.5 * GRAVITY * t * t)
	var magnus_lat := spin.y * 0.42 * t * t
	var pred_z := pos.z + vel.z * t + magnus_lat
	return {"valid": true, "y": pred_y, "z": pred_z, "t": t}


func step(dt: float) -> Dictionary:
	var ev := {"goal": -1, "post_hit": false, "out": "", "bounced": false}
	if dt <= 0.0 or is_nan(dt) or is_inf(dt):
		return ev
	if is_nan(pos.x) or is_nan(pos.y) or is_nan(pos.z) or is_nan(vel.x) or is_nan(vel.y) or is_nan(vel.z):
		reset_center()
		return ev

	# Magnus force (spin x velocity) for realistic curved shots
	var magnus := Vector3(-vel.z * spin.y, spin.z * 0.12, vel.x * spin.y) * 0.035
	vel += magnus * dt
	vel.y += GRAVITY * dt

	# Air drag & spin decay
	vel.x *= maxf(0.0, 1.0 - AIR_DRAG * dt)
	vel.z *= maxf(0.0, 1.0 - AIR_DRAG * dt)
	spin *= maxf(0.0, 1.0 - 0.8 * dt)

	var prev_x := pos.x
	pos += vel * dt

	# Ground bounce & grass rolling friction
	if pos.y <= 0.22:
		pos.y = 0.22
		if vel.y < -1.8:
			vel.y = -vel.y * BOUNCE_RESTITUTION
			ev["bounced"] = true
		else:
			vel.y = 0.0
			var fric := maxf(0.0, 1.0 - GRASS_FRICTION * dt)
			vel.x *= fric
			vel.z *= fric

	# Check Post / Crossbar / Goal Line at both ends (x = 0 and x = 105)
	if (prev_x < PITCH_L and pos.x >= PITCH_L) or (prev_x > 0.0 and pos.x <= 0.0):
		var right_goal := pos.x >= PITCH_L
		var in_z := pos.z >= GOAL_Z_MIN and pos.z <= GOAL_Z_MAX
		var in_y := pos.y <= GOAL_HEIGHT

		# Check goalpost / crossbar metallic collision
		var hit_left_post := absf(pos.z - GOAL_Z_MIN) < POST_RADIUS and pos.y <= GOAL_HEIGHT + POST_RADIUS
		var hit_right_post := absf(pos.z - GOAL_Z_MAX) < POST_RADIUS and pos.y <= GOAL_HEIGHT + POST_RADIUS
		var hit_crossbar := in_z and absf(pos.y - GOAL_HEIGHT) < POST_RADIUS

		if hit_left_post or hit_right_post or hit_crossbar:
			ev["post_hit"] = true
			pos.x = PITCH_L - 0.35 if right_goal else 0.35
			vel.x = -vel.x * 0.62
			vel.z += randf_range(-5.0, 5.0)
			vel.y = maxf(2.5, absf(vel.y) * 0.55)
			in_flight_shot = false
			return ev

		if in_z and in_y:
			# Ball crossed goal line cleanly inside the frame!
			ev["goal"] = 0 if right_goal else 1
			in_flight_shot = false
			return ev
		else:
			ev["out"] = "goal_line_right" if right_goal else "goal_line_left"
			in_flight_shot = false
			return ev

	# Touchline out of bounds
	if pos.z <= 0.0 or pos.z >= PITCH_W:
		pos.z = clampf(pos.z, 0.5, PITCH_W - 0.5)
		ev["out"] = "touchline"
		in_flight_shot = false

	return ev
