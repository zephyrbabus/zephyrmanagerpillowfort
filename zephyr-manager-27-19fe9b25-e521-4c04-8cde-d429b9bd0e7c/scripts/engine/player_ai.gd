class_name PlayerAI
extends RefCounted

## ZEPHYR MANAGER 27 — 22-Player Tactical Steering AI & Goalkeeper Dive Mechanics (PlayerAI.gd)
## - Dynamic formation anchor zones that expand/push up in possession and compact/press out of possession.
## - Final third attacking AI: (1) Shoot if goal visible, (2) Dribble if space ahead open, (3) Through pass to runner.
## - Never makes pointless back-passes in final third; fullbacks overlap, striker stays highest.
## - Goalkeeper calculates shot trajectory & triggers left/right dive animations; never concedes from 35m+ or kickoff.

const PITCH_L := 105.0
const PITCH_W := 68.0
const GOAL_Z_MIN := 30.34
const GOAL_Z_MAX := 37.66


static func compute_anchor_pos(
	p: Dictionary,
	team_idx: int,
	ball_2d: Vector2,
	has_possession: bool,
	tactics: Dictionary
) -> Vector2:
	var role: String = str(p["slot_role"])
	var att_dir := 1.0 if team_idx == 0 else -1.0

	if role == "GK":
		var gx := 4.8 if team_idx == 0 else PITCH_L - 4.8
		# GK tracks ball Z laterally within goalmouth corridor
		var gz := clampf(PITCH_W * 0.5 + (ball_2d.y - PITCH_W * 0.5) * 0.24, GOAL_Z_MIN + 0.4, GOAL_Z_MAX - 0.4)
		return Vector2(gx, gz)

	var mentality := float(tactics.get("mentality", 2)) # 0..4
	var width_lvl := float(tactics.get("width", 1)) # 0..2
	var press_lvl := float(tactics.get("pressing", 1)) # 0..2
	var def_line := float(tactics.get("def_line", 1)) # 0..2

	var tx := float(p["home_x"])
	var ty := float(p["home_y"])

	# Dynamic anchor zone shifts proportionally with ball position
	var ball_shift_x := (ball_2d.x - PITCH_L * 0.5) * 0.48
	tx += ball_shift_x + att_dir * (mentality - 2.0) * 3.8 + att_dir * (def_line - 1.0) * 3.0

	if has_possession:
		# Expand width & push into attacking channels
		var width_scale := 0.92 + width_lvl * 0.14
		ty = PITCH_W * 0.5 + (ty - PITCH_W * 0.5) * width_scale
		if role in ["LB", "RB", "LWB", "RWB"]:
			# Fullbacks overlap aggressively!
			tx += att_dir * 16.5
			ty = clampf(ty + (3.5 if ty > PITCH_W * 0.5 else -3.5), 4.0, PITCH_W - 4.0)
		elif role == "ST":
			# Striker stays highest, pinning opponent CBs
			tx += att_dir * 18.0
		elif role in ["LW", "RW", "CAM"]:
			tx += att_dir * 13.5
		elif role in ["CM", "LM", "RM"]:
			tx += att_dir * 9.0
	else:
		# Out of possession: compact horizontally and drop/press based on pressing setting
		var compact_scale := 0.78 - (0.04 if press_lvl == 0 else 0.0)
		ty = PITCH_W * 0.5 + (ty - PITCH_W * 0.5) * compact_scale
		ty += (ball_2d.y - PITCH_W * 0.5) * 0.28
		tx -= att_dir * (7.0 - press_lvl * 3.2)

	tx = clampf(tx, 6.5, PITCH_L - 6.5)
	ty = clampf(ty, 3.5, PITCH_W - 3.5)
	return Vector2(tx, ty)


static func steer_team(
	team: Array,
	team_idx: int,
	ball_2d: Vector2,
	ball_owner_team: int,
	ball_owner_idx: int,
	tactics: Dictionary,
	sim_dt: float
) -> void:
	var has_poss := (ball_owner_team == team_idx)

	# Identify nearest 2 outfield pressers when out of possession
	var presser_1 := -1
	var presser_2 := -1
	if not has_poss:
		var d1 := 9999.0
		var d2 := 9999.0
		for i in range(1, team.size()):
			if bool(team[i].get("sent_off", false)):
				continue
			var d := (team[i]["pos_v"] as Vector2).distance_to(ball_2d)
			if d < d1:
				d2 = d1; presser_2 = presser_1
				d1 = d; presser_1 = i
			elif d < d2:
				d2 = d; presser_2 = i

	for i in range(team.size()):
		var p: Dictionary = team[i]
		if bool(p.get("sent_off", false)):
			continue
		if ball_owner_team == team_idx and ball_owner_idx == i:
			continue

		# Decay GK dive animation timer
		if float(p.get("dive_timer", 0.0)) > 0.0:
			p["dive_timer"] = maxf(0.0, float(p["dive_timer"]) - sim_dt)
			if float(p["dive_timer"]) <= 0.0:
				p["dive_dir"] = 0

		var target := compute_anchor_pos(p, team_idx, ball_2d, has_poss, tactics)

		# Active pressing: closest defender steers directly toward ball/carrier
		var press_lvl := int(tactics.get("pressing", 1))
		if not has_poss and (i == presser_1 or (press_lvl == 2 and i == presser_2)):
			target = ball_2d
			p["sprinting"] = true
		else:
			p["sprinting"] = false

		var cur: Vector2 = p["pos_v"]
		if is_nan(cur.x) or is_nan(cur.y):
			cur = Vector2(float(p["home_x"]), float(p["home_y"]))
			p["pos_v"] = cur
		var delta := target - cur
		var dist := delta.length()
		if dist > 0.15 and not is_nan(dist):
			var max_spd := (5.8 + float(p["pace"]) * 0.055) * (0.68 + 0.32 * float(p["fitness"]) / 100.0)
			if bool(p.get("sprinting", false)):
				max_spd *= 1.15
			var step_dist := minf(dist, max_spd * sim_dt)
			var dir := delta / maxf(dist, 0.001)
			p["pos_v"] = (cur + dir * step_dist).clamp(Vector2(1.5, 1.5), Vector2(PITCH_L - 1.5, PITCH_W - 1.5))
			p["move_speed"] = step_dist / maxf(sim_dt, 0.001)
			p["yaw"] = atan2(dir.x, dir.y)
			p["anim_phase"] = float(p.get("anim_phase", 0.0)) + step_dist * 1.45
			if dist > 4.0:
				p["sprinting"] = true
		else:
			p["move_speed"] = 0.0
			p["anim_phase"] = float(p.get("anim_phase", 0.0)) + sim_dt * 2.5
			var to_ball := ball_2d - cur
			if to_ball.length() > 0.001:
				p["yaw"] = atan2(to_ball.x, to_ball.y)


## Physical separation so no two active players ever overlap at the same coordinates
static func apply_separation(home_team: Array, away_team: Array, min_dist: float = 1.65) -> void:
	var all_p: Array = []
	for p in home_team:
		if not bool(p.get("sent_off", false)):
			all_p.append(p)
	for p in away_team:
		if not bool(p.get("sent_off", false)):
			all_p.append(p)
	var n := all_p.size()
	for i in range(n):
		var pa: Dictionary = all_p[i]
		var pos_a: Vector2 = pa["pos_v"]
		for j in range(i + 1, n):
			var pb: Dictionary = all_p[j]
			var pos_b: Vector2 = pb["pos_v"]
			var diff := pos_b - pos_a
			var dist := diff.length()
			if dist < min_dist:
				var push_dir := (diff / dist) if dist > 0.001 else Vector2(1.0, 0.35).normalized()
				var push := (min_dist - dist) * 0.52
				pos_a = (pos_a - push_dir * push).clamp(Vector2(1.5, 1.5), Vector2(PITCH_L - 1.5, PITCH_W - 1.5))
				pos_b = (pos_b + push_dir * push).clamp(Vector2(1.5, 1.5), Vector2(PITCH_L - 1.5, PITCH_W - 1.5))
				pa["pos_v"] = pos_a
				pb["pos_v"] = pos_b


## Final-Third & Build-up Attacking Decision Tree
## Returns: {"action": "SHOOT" | "DRIBBLE" | "PASS", "target_idx": int}
static func decide_carrier_action(
	att_team: Array,
	def_team: Array,
	carrier_idx: int,
	team_idx: int,
	tactics: Dictionary,
	kickoff_locked: bool
) -> Dictionary:
	var carrier: Dictionary = att_team[carrier_idx]
	var cpos: Vector2 = carrier["pos_v"]
	var attack_dir := 1.0 if team_idx == 0 else -1.0
	var opp_goal := Vector2(PITCH_L if team_idx == 0 else 0.0, PITCH_W * 0.5)
	var dist_to_goal := cpos.distance_to(opp_goal)
	var in_final_third := dist_to_goal < 32.0

	# Kickoff MUST start with a safe pass
	if kickoff_locked:
		var safe_mid := _find_best_pass_target(att_team, def_team, carrier_idx, attack_dir, false)
		return {"action": "PASS", "target_idx": safe_mid if safe_mid >= 0 else clampi(5, 1, att_team.size() - 1)}

	# Check space ahead (nearest defender in front cone)
	var space_ahead := 99.0
	for i in range(1, def_team.size()):
		if bool(def_team[i].get("sent_off", false)):
			continue
		var dpos: Vector2 = def_team[i]["pos_v"]
		var dx := (dpos.x - cpos.x) * attack_dir
		if dx > -1.0 and dx < 14.0 and absf(dpos.y - cpos.y) < 5.5:
			space_ahead = minf(space_ahead, dpos.distance_to(cpos))

	# FINAL THIRD STRICT PRIORITY: (1) Shoot if goal visible, (2) Dribble if open, (3) Through pass forward
	if in_final_third:
		var angle_ok := absf(cpos.y - PITCH_W * 0.5) < 21.0
		# (1) Shoot if goal is visible and within realistic shooting range (never 35m+)
		if dist_to_goal <= 27.5 and angle_ok:
			var shoot_prob := 0.72 if dist_to_goal < 18.0 else 0.42
			if str(carrier["slot_role"]) in ["ST", "LW", "RW", "CAM"]:
				shoot_prob += 0.14
			if randf() < shoot_prob:
				return {"action": "SHOOT", "target_idx": -1}

		# (2) Dribble if space ahead is open
		if space_ahead > 5.8 and dist_to_goal > 11.0 and randf() < 0.60:
			return {"action": "DRIBBLE", "target_idx": -1}

		# (3) Through pass / forward pass to making-run teammate (NEVER pointless back-pass!)
		var runner := _find_best_pass_target(att_team, def_team, carrier_idx, attack_dir, true)
		if runner >= 0:
			return {"action": "PASS", "target_idx": runner}

		# Fallback in final third: shoot or keep driving toward goal
		if dist_to_goal <= 28.0:
			return {"action": "SHOOT", "target_idx": -1}
		return {"action": "DRIBBLE", "target_idx": -1}

	# Build-up phase: pass style & tempo influence pass vs dribble
	var pass_style := int(tactics.get("passing", 1))
	var pass_chance := 0.66 if pass_style == 0 else (0.56 if pass_style == 1 else 0.48)
	if space_ahead < 4.5:
		pass_chance += 0.25
	if randf() < pass_chance:
		var tgt := _find_best_pass_target(att_team, def_team, carrier_idx, attack_dir, false)
		if tgt >= 0:
			return {"action": "PASS", "target_idx": tgt}
	return {"action": "DRIBBLE", "target_idx": -1}


static func _find_best_pass_target(att_team: Array, def_team: Array, from_idx: int, attack_dir: float, forward_only: bool) -> int:
	var from_pos: Vector2 = att_team[from_idx]["pos_v"]
	var best_i := -1
	var best_sc := -999.0
	for i in range(1, att_team.size()):
		if i == from_idx or bool(att_team[i].get("sent_off", false)):
			continue
		var ppos: Vector2 = att_team[i]["pos_v"]
		var advance := (ppos.x - from_pos.x) * attack_dir
		if forward_only and advance < -1.0:
			continue # Strictly forbid pointless back-passes in final third
		var dist := ppos.distance_to(from_pos)
		if dist < 6.0 or dist > 42.0:
			continue
		# Check how open the receiver is
		var min_def := 99.0
		for d in def_team:
			if not bool(d.get("sent_off", false)):
				min_def = minf(min_def, (d["pos_v"] as Vector2).distance_to(ppos))
		var sc := advance * 1.65 + minf(min_def, 12.0) * 0.9 - absf(dist - 19.0) * 0.35 + randf() * 4.5
		if str(att_team[i]["slot_role"]) in ["ST", "LW", "RW", "CAM"]:
			sc += 4.0
		if sc > best_sc:
			best_sc = sc
			best_i = i
	return best_i


static func is_offside(receiver: Dictionary, passer_pos: Vector2, def_team: Array, team_idx: int) -> bool:
	var rpos: Vector2 = receiver["pos_v"]
	var att_dir := 1.0 if team_idx == 0 else -1.0
	# Must be in opponent half
	if (team_idx == 0 and rpos.x <= PITCH_L * 0.5) or (team_idx == 1 and rpos.x >= PITCH_L * 0.5):
		return false
	# Must be ahead of the ball
	if (rpos.x - passer_pos.x) * att_dir <= 0.5:
		return false
	# Count opponents closer to their own goal line than receiver
	var deeper_defs := 0
	for d in def_team:
		if bool(d.get("sent_off", false)):
			continue
		var dx: float = (d["pos_v"] as Vector2).x
		if (team_idx == 0 and dx >= rpos.x - 0.3) or (team_idx == 1 and dx <= rpos.x + 0.3):
			deeper_defs += 1
	return deeper_defs < 2


## Goalkeeper Save & Dive Calculation
## Returns: {"saved": bool, "parry_corner": bool, "dive_dir": int}
static func evaluate_gk_save(gk: Dictionary, ball: BallPhysics, goal_x: float) -> Dictionary:
	var pred := ball.predict_at_goal_line(goal_x)
	var gk_pos: Vector2 = gk["pos_v"]
	var target_z: float = float(pred["z"]) if bool(pred["valid"]) else ball.pos.z
	var target_y: float = float(pred["y"]) if bool(pred["valid"]) else ball.pos.y

	var dz := target_z - gk_pos.y
	var dive_dir := 0
	if absf(dz) > 0.75:
		dive_dir = 1 if dz > 0.0 else -1
	gk["dive_dir"] = dive_dir
	gk["dive_timer"] = 0.95 if dive_dir != 0 else 0.35
	# Shift GK visually along goal line toward the dive target
	gk["pos_v"] = Vector2(gk_pos.x, clampf(gk_pos.y + float(dive_dir) * 1.9, GOAL_Z_MIN, GOAL_Z_MAX))

	# Hard rule: 35m+ shots are ALWAYS saved cleanly!
	if ball.shot_start_dist >= 34.5:
		return {"saved": true, "parry_corner": false, "dive_dir": dive_dir}

	# Calculate save probability from GK OVR, shot distance, corner placement, and height
	var corner_difficulty := clampf(absf(dz) / 3.4, 0.0, 1.0)
	var height_difficulty := clampf(target_y / 2.4, 0.0, 1.0)
	var gk_skill := clampf((float(gk["ovr"]) - 50.0) / 45.0, 0.1, 1.0)
	var save_prob := clampf(0.42 + gk_skill * 0.30 - ball.shot_xg * 0.58 - corner_difficulty * 0.12 - height_difficulty * 0.08, 0.18, 0.90)

	if randf() < save_prob:
		var parry := (absf(dz) > 1.4 or target_y > 1.4) and randf() < 0.45
		return {"saved": true, "parry_corner": parry, "dive_dir": dive_dir}
	return {"saved": false, "parry_corner": false, "dive_dir": dive_dir}
