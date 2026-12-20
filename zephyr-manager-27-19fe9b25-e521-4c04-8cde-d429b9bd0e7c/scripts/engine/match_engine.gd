class_name MatchEngine
extends RefCounted

## ZEPHYR MANAGER 27 — 60 FPS Vector Physics & Steering AI Match Engine
## Uses BallPhysics (Ball.gd) and PlayerAI (PlayerAI.gd).
## - 1' & 45' kickoff half-resets; kickoff starts with a pass; zero goals from 35m+ or kickoff.
## - 3D ball physics with Magnus curve, gravity, grass friction, post/crossbar bounce, and goal-only net ripple.
## - Full rules: offside, fouls, yellow & red cards, corners, penalties, Extra Time + Penalty Shootout.
## - Realistic 90-min stamina curve: GK >=92%, outfielders 50-65% by 70'-85' (+10% HT recovery).

const PITCH_L := 105.0
const PITCH_W := 68.0
const GOAL_Y_MIN := 30.34
const GOAL_Y_MAX := 37.66

var ball: BallPhysics = BallPhysics.new()
var home_club: Dictionary = {}
var away_club: Dictionary = {}
var player_is_home := true
var is_knockout := false

var minute: float = 0.0
var phase: String = "PRE_MATCH" # PRE_MATCH, FIRST_HALF, HALF_TIME, SECOND_HALF, EXTRA_TIME, FULL_TIME
var home_goals: int = 0
var away_goals: int = 0
var pen_text: String = ""

var home_players: Array = []
var away_players: Array = []
var home_bench: Array = []
var away_bench: Array = []
var subs_used_player: int = 0

# Backwards-compatible properties exposed to renderer & HUD
var ball_pos := Vector2(52.5, 34.0)
var ball_z: float = 0.0
var ball_owner_team: int = 0 # 0=home, 1=away, -1=loose
var ball_owner_idx: int = 10
var kickoff_lock_timer: float = 0.0
var goal_net_ripple: float = 0.0 # >0 ONLY when a goal was just scored
var last_goal_side: int = 0 # 0=home scored (right net), 1=away scored (left net)
var crowd_excitement: float = 0.2 # 0.0..1.0 reactive crowd surge

var stats: Dictionary = {
	"home_xg": 0.0, "away_xg": 0.0,
	"home_shots": 0, "away_shots": 0,
	"home_sot": 0, "away_sot": 0,
	"home_poss_ticks": 1, "away_poss_ticks": 1,
	"home_passes": 0, "home_passes_ok": 0,
	"away_passes": 0, "away_passes_ok": 0,
	"home_corners": 0, "away_corners": 0,
	"home_offsides": 0, "away_offsides": 0,
	"home_fouls": 0, "away_fouls": 0,
	"home_reds": 0, "away_reds": 0,
}

var commentary: Array = []
var last_event_sfx: String = ""
var team_talk_bonus: float = 0.0
var _action_cooldown: float = 0.0
var _stamina_accum: float = 0.0
var _highlight_active: bool = false
var _pass_target_team: int = -1
var _pass_target_idx: int = -1
var _shot_gk_checked: bool = false


func setup_match(home_id: String, away_id: String, knockout: bool) -> void:
	home_club = GameState.clubs[home_id]
	away_club = GameState.clubs[away_id]
	player_is_home = (home_id == GameState.player_club_id)
	is_knockout = knockout
	minute = 0.0
	phase = "PRE_MATCH"
	home_goals = 0
	away_goals = 0
	pen_text = ""
	subs_used_player = 0
	goal_net_ripple = 0.0
	crowd_excitement = 0.25
	team_talk_bonus = 0.0
	commentary.clear()
	ball.reset_center()

	home_players = _build_match_xi(home_id, true)
	away_players = _build_match_xi(away_id, false)
	home_bench = _build_match_bench(home_id)
	away_bench = _build_match_bench(away_id)

	_reset_for_kickoff(0)
	_log_event("Maç başlamak üzere! %s - %s" % [home_club["name"], away_club["name"]], "info")


func apply_dressing_room_talk(talk_type: String) -> String:
	var arch: String = str(GameState.manager.get("archetype", "Taktik Dehası"))
	var bonus := 0.03
	var msg := "Takım konuşmayı dinledi."
	match talk_type:
		"MOTIVATE":
			bonus = 0.06 if arch == "Cesaretlendirici" else 0.035
			msg = "Cesaretlendirici konuşma! Oyuncuların morali ve enerjisi yükseldi."
		"TACTICAL":
			bonus = 0.075 if arch == "Taktik Dehası" else 0.04
			msg = "Taktiksel analiz oyuncuların pozisyon alışını keskinleştirdi!"
		"DEMAND":
			bonus = 0.07 if arch == "Despot" else 0.03
			msg = "Sert uyarı etkili oldu! Takım sahaya yüksek konsantrasyonla çıkıyor."
	team_talk_bonus = clampf(team_talk_bonus + bonus, -0.05, 0.12)
	_log_event("Soyunma Odası: %s" % msg, "info")
	return msg


func start_half() -> void:
	if phase == "PRE_MATCH":
		phase = "FIRST_HALF"
		minute = 0.0
		_reset_for_kickoff(0)
		last_event_sfx = "whistle"
		_log_event("1' — Hakem ilk düdüğü çaldı! Santra pasıyla maç başladı.", "info")
	elif phase == "HALF_TIME":
		phase = "SECOND_HALF"
		minute = 45.0
		# Realistic +10% half-time stamina recovery
		for p in home_players + away_players:
			if not bool(p.get("sent_off", false)):
				p["fitness"] = minf(100.0, float(p["fitness"]) + 10.0)
		_reset_for_kickoff(1)
		last_event_sfx = "whistle"
		_log_event("45' — İkinci yarı başladı! 22 oyuncu kendi yarı sahasında yerini aldı.", "info")


func _build_match_xi(cid: String, is_home: bool) -> Array:
	var is_player_team := (cid == GameState.player_club_id)
	var form_name: String = str(GameState.tactics["formation"]) if is_player_team else str(GameState.clubs[cid].get("formation", "4-2-3-1"))
	var slots: Array = DataGenerator.FORMATIONS.get(form_name, DataGenerator.FORMATIONS["4-2-3-1"])
	var ids: Array = GameState.starting_11.duplicate() if is_player_team else GameState.clubs[cid]["squad"].slice(0, 11)
	var out: Array = []
	for i in range(mini(11, ids.size())):
		var pid: String = str(ids[i])
		var base: Dictionary = GameState.players[pid]
		var slot: Dictionary = slots[i]
		var base_x := (1.0 - float(slot["y"])) * PITCH_L
		var base_y := float(slot["x"]) * PITCH_W
		if not is_home:
			base_x = PITCH_L - base_x
			base_y = PITCH_W - base_y
		out.append({
			"id": pid,
			"name": str(base["name"]),
			"pos": str(base["pos"]),
			"slot_role": str(slot["role"]),
			"ovr": int(base["ovr"]),
			"stamina": int(base["stamina"]),
			"pace": int(base["pace"]),
			"sho": int(base["sho"]),
			"pas": int(base["pas"]),
			"def": int(base["def"]),
			"shirt": int(base["shirt"]),
			"fitness": float(base.get("fitness", 100.0)),
			"rating": 6.5,
			"goals": 0,
			"assists": 0,
			"yellow": 0,
			"red": 0,
			"sent_off": false,
			"sprinting": false,
			"dive_dir": 0,
			"dive_timer": 0.0,
			"move_speed": 0.0,
			"yaw": PI * 0.5 if is_home else -PI * 0.5,
			"anim_phase": float(i) * 0.7,
			"home_x": base_x,
			"home_y": base_y,
			"pos_v": Vector2(base_x, base_y),
		})
	return out


func _build_match_bench(cid: String) -> Array:
	var is_player_team := (cid == GameState.player_club_id)
	var ids: Array = GameState.subs.duplicate() if is_player_team else GameState.clubs[cid]["squad"].slice(11, 18)
	var out: Array = []
	for pid in ids:
		if GameState.players.has(pid) and int(GameState.players[pid].get("injured_weeks", 0)) == 0:
			out.append(GameState.players[pid].duplicate())
	return out


## Strict Kickoff Half-Reset: ALL 22 players placed in their own halves; kickoff starts with a pass.
func _reset_for_kickoff(kickoff_team: int) -> void:
	ball.reset_center()
	ball_pos = ball.pos_2d()
	ball_z = 0.0
	ball_owner_team = kickoff_team
	ball_owner_idx = _find_active_striker(home_players if kickoff_team == 0 else away_players)
	kickoff_lock_timer = 1.6
	_pass_target_team = -1
	_pass_target_idx = -1
	_shot_gk_checked = false

	for p in home_players:
		p["dive_dir"] = 0
		p["dive_timer"] = 0.0
		if bool(p.get("sent_off", false)):
			p["pos_v"] = Vector2(-5.0, -5.0)
			continue
		var kx := clampf(float(p["home_x"]) * 0.50, 4.8, PITCH_L * 0.47)
		if str(p["slot_role"]) == "GK":
			kx = 4.8
		p["pos_v"] = Vector2(kx, float(p["home_y"]))

	for p in away_players:
		p["dive_dir"] = 0
		p["dive_timer"] = 0.0
		if bool(p.get("sent_off", false)):
			p["pos_v"] = Vector2(PITCH_L + 5.0, -5.0)
			continue
		var kx := clampf(PITCH_L - (PITCH_L - float(p["home_x"])) * 0.50, PITCH_L * 0.53, PITCH_L - 4.8)
		if str(p["slot_role"]) == "GK":
			kx = PITCH_L - 4.8
		p["pos_v"] = Vector2(kx, float(p["home_y"]))

	var ko_team := home_players if kickoff_team == 0 else away_players
	if ball_owner_idx >= 0 and ball_owner_idx < ko_team.size():
		ko_team[ball_owner_idx]["pos_v"] = Vector2(PITCH_L * (0.49 if kickoff_team == 0 else 0.51), PITCH_W * 0.50)


func _find_active_striker(team: Array) -> int:
	for i in range(team.size() - 1, 0, -1):
		if not bool(team[i].get("sent_off", false)):
			return i
	return 0


func step(dt: float, speed_mult: float = 1.0) -> void:
	last_event_sfx = ""
	if phase not in ["FIRST_HALF", "SECOND_HALF", "EXTRA_TIME"]:
		crowd_excitement = lerpf(crowd_excitement, 0.15, clampf(dt * 2.0, 0.0, 1.0))
		return

	var safe_dt := clampf(dt, 0.0, 0.05)
	if is_nan(safe_dt) or is_inf(safe_dt):
		return
	var sim_dt := safe_dt * speed_mult
	minute += sim_dt * 1.15
	goal_net_ripple = maxf(0.0, goal_net_ripple - safe_dt * 1.15)
	kickoff_lock_timer = maxf(0.0, kickoff_lock_timer - sim_dt)
	_action_cooldown = maxf(0.0, _action_cooldown - sim_dt)

	# Decay crowd excitement smoothly unless in danger zone / goal
	var target_exc := 0.22
	if goal_net_ripple > 0.1:
		target_exc = 1.0
	elif ball_pos.x < 28.0 or ball_pos.x > PITCH_L - 28.0:
		target_exc = 0.68
	crowd_excitement = lerpf(crowd_excitement, target_exc, clampf(safe_dt * 2.5, 0.0, 1.0))

	# Half-time & Full-time transitions
	if phase == "FIRST_HALF" and minute >= 45.0:
		minute = 45.0
		phase = "HALF_TIME"
		last_event_sfx = "whistle"
		_log_event("45' — İlk yarı sona erdi! Skor: %d - %d" % [home_goals, away_goals], "info")
		return
	elif phase == "SECOND_HALF" and minute >= 90.0:
		minute = 90.0
		if is_knockout and home_goals == away_goals:
			phase = "EXTRA_TIME"
			_reset_for_kickoff(0)
			_log_event("90' — Beraberlik! Uzatmalara geçiliyor!", "info")
		else:
			phase = "FULL_TIME"
			last_event_sfx = "whistle"
			_log_event("90' — Maç sona erdi! %s %d - %d %s" % [home_club["name"], home_goals, away_goals, away_club["name"]], "info")
		return
	elif phase == "EXTRA_TIME" and minute >= 120.0:
		minute = 120.0
		if home_goals == away_goals:
			_resolve_penalties()
		phase = "FULL_TIME"
		last_event_sfx = "whistle"
		return

	# Realistic 90-min stamina drain every ~1 match minute
	_stamina_accum += sim_dt * 1.15
	if _stamina_accum >= 1.0:
		_stamina_accum -= 1.0
		_drain_stamina_tick()

	# Step ball physics or possession AI
	if ball_owner_team == -1:
		_step_loose_ball(sim_dt)
	else:
		_step_possession_ai(sim_dt)

	# Steer all 22 players via PlayerAI + enforce physical separation (zero overlap!)
	var my_tac: Dictionary = GameState.tactics
	var ai_tac: Dictionary = {"mentality": 2, "width": 1, "pressing": 1, "def_line": 1, "passing": 1}
	PlayerAI.steer_team(home_players, 0, ball_pos, ball_owner_team, ball_owner_idx, my_tac if player_is_home else ai_tac, sim_dt)
	PlayerAI.steer_team(away_players, 1, ball_pos, ball_owner_team, ball_owner_idx, ai_tac if player_is_home else my_tac, sim_dt)
	PlayerAI.apply_separation(home_players, away_players, 1.65)


func _drain_stamina_tick() -> void:
	var press_lvl: int = int(GameState.tactics.get("pressing", 1))
	var press_mult := 0.86 if press_lvl == 0 else (1.0 if press_lvl == 1 else 1.18)
	for team_idx: int in [0, 1]:
		var arr: Array = home_players if team_idx == 0 else away_players
		var is_my_team: bool = (team_idx == 0 and player_is_home) or (team_idx == 1 and not player_is_home)
		for p in arr:
			if bool(p.get("sent_off", false)):
				continue
			var role: String = str(p["slot_role"])
			if role == "GK":
				# GK stays >= 92% at 90'
				p["fitness"] = maxf(92.0, float(p["fitness"]) - 0.08)
				continue
			# Target: tired outfielders land in ~50-65% between 70'-85' (accounting for +10% HT recovery)
			var pos_mult := 1.12 if role in ["LW", "RW", "LM", "RM", "LWB", "RWB", "CM", "CAM"] else (0.96 if role in ["LB", "RB", "CDM"] else 0.78)
			var sprint_mult := 1.15 if bool(p.get("sprinting", false)) else 0.92
			var stam_factor := 1.24 - (float(p["stamina"]) / 165.0)
			var drain := 0.48 * pos_mult * sprint_mult * stam_factor * (press_mult if is_my_team else 1.0)
			p["fitness"] = maxf(35.0, float(p["fitness"]) - drain)


func _step_possession_ai(sim_dt: float) -> void:
	if ball_owner_team == 0:
		stats["home_poss_ticks"] = int(stats["home_poss_ticks"]) + 1
	else:
		stats["away_poss_ticks"] = int(stats["away_poss_ticks"]) + 1

	var att_team: Array = home_players if ball_owner_team == 0 else away_players
	var def_team: Array = away_players if ball_owner_team == 0 else home_players
	var carrier: Dictionary = att_team[ball_owner_idx]
	var cpos: Vector2 = carrier["pos_v"]
	if is_nan(cpos.x) or is_nan(cpos.y):
		cpos = Vector2(PITCH_L * 0.5, PITCH_W * 0.5)
		carrier["pos_v"] = cpos
	var attack_dir := 1.0 if ball_owner_team == 0 else -1.0
	var opp_goal := Vector2(PITCH_L if ball_owner_team == 0 else 0.0, PITCH_W * 0.5)

	# Carrier dribbles forward toward opponent goal
	var pace_spd := (6.4 + float(carrier["pace"]) * 0.055) * (0.65 + 0.35 * float(carrier["fitness"]) / 100.0)
	var to_goal := opp_goal - cpos
	var g_dist := to_goal.length()
	var move_dir := (to_goal / g_dist) if g_dist > 0.001 else Vector2(attack_dir, 0.0)
	var step_len := pace_spd * sim_dt
	carrier["pos_v"] = (cpos + move_dir * step_len).clamp(Vector2(2.0, 2.0), Vector2(PITCH_L - 2.0, PITCH_W - 2.0))
	carrier["sprinting"] = true
	carrier["move_speed"] = pace_spd
	carrier["yaw"] = atan2(move_dir.x, move_dir.y)
	carrier["anim_phase"] = float(carrier.get("anim_phase", 0.0)) + step_len * 1.55
	ball.set_carried(carrier["pos_v"], attack_dir)
	ball_pos = ball.pos_2d()
	ball_z = 0.0

	var dist_to_goal := (carrier["pos_v"] as Vector2).distance_to(opp_goal)
	_highlight_active = dist_to_goal < 34.0

	if _action_cooldown > 0.0:
		return

	# Check tackle / foul / card / penalty from nearest active defender
	var nearest_def_dist := 999.0
	var nearest_def_idx := -1
	for i in range(1, def_team.size()):
		if bool(def_team[i].get("sent_off", false)):
			continue
		var d := (def_team[i]["pos_v"] as Vector2).distance_to(carrier["pos_v"])
		if d < nearest_def_dist:
			nearest_def_dist = d
			nearest_def_idx = i

	if nearest_def_idx >= 0 and nearest_def_dist < 3.1 and kickoff_lock_timer <= 0.0 and randf() < 0.27:
		if _resolve_tackle_or_foul(ball_owner_team, ball_owner_idx, 1 - ball_owner_team, nearest_def_idx):
			return

	var is_my_team := (ball_owner_team == 0 and player_is_home) or (ball_owner_team == 1 and not player_is_home)
	var tac: Dictionary = GameState.tactics if is_my_team else {"mentality": 2, "passing": 1, "pressing": 1, "width": 1, "def_line": 1}
	var decision := PlayerAI.decide_carrier_action(att_team, def_team, ball_owner_idx, ball_owner_team, tac, kickoff_lock_timer > 0.0)

	match str(decision["action"]):
		"SHOOT":
			_take_curved_shot(ball_owner_team, ball_owner_idx, opp_goal)
			_action_cooldown = 1.15
		"PASS":
			var tgt := int(decision["target_idx"])
			if tgt >= 0:
				_make_pass(ball_owner_team, ball_owner_idx, tgt)
				kickoff_lock_timer = 0.0
				_action_cooldown = 0.60
		"DRIBBLE":
			_action_cooldown = 0.42


func _resolve_tackle_or_foul(att_t: int, att_idx: int, def_t: int, def_idx: int) -> bool:
	var att_team: Array = home_players if att_t == 0 else away_players
	var def_team: Array = home_players if def_t == 0 else away_players
	var defender: Dictionary = def_team[def_idx]
	var cpos: Vector2 = att_team[att_idx]["pos_v"]

	# 16% chance a tackle is a foul
	if randf() < 0.16:
		if def_t == 0:
			stats["home_fouls"] = int(stats["home_fouls"]) + 1
		else:
			stats["away_fouls"] = int(stats["away_fouls"]) + 1

		# Yellow / Second Yellow / Straight Red Card logic
		var card_roll := randf()
		if card_roll < 0.28:
			if int(defender["yellow"]) >= 1:
				defender["red"] = 1
				defender["sent_off"] = true
				defender["pos_v"] = Vector2(-5.0 if def_t == 0 else PITCH_L + 5.0, -5.0)
				defender["rating"] = maxf(3.5, float(defender["rating"]) - 1.4)
				if def_t == 0:
					stats["home_reds"] = int(stats["home_reds"]) + 1
				else:
					stats["away_reds"] = int(stats["away_reds"]) + 1
				last_event_sfx = "whistle"
				_log_event("%d' — KIRMIZI KART! %s ikinci sarı karttan oyun dışı kaldı!" % [int(minute), defender["name"]], "warn")
			else:
				defender["yellow"] = 1
				defender["rating"] = maxf(4.5, float(defender["rating"]) - 0.4)
				_log_event("%d' — Sarı Kart! %s sert müdahalede bulundu." % [int(minute), defender["name"]], "warn")
		elif card_roll < 0.31:
			defender["red"] = 1
			defender["sent_off"] = true
			defender["pos_v"] = Vector2(-5.0 if def_t == 0 else PITCH_L + 5.0, -5.0)
			defender["rating"] = maxf(3.0, float(defender["rating"]) - 1.8)
			if def_t == 0:
				stats["home_reds"] = int(stats["home_reds"]) + 1
			else:
				stats["away_reds"] = int(stats["away_reds"]) + 1
			last_event_sfx = "whistle"
			_log_event("%d' — DİREKT KIRMIZI KART! %s tehlikeli hareketle atıldı!" % [int(minute), defender["name"]], "warn")

		# Penalty kick if foul occurred inside opponent penalty box!
		var in_opp_box := (att_t == 0 and cpos.x > PITCH_L - 16.5 and absf(cpos.y - PITCH_W * 0.5) < 20.1) \
			or (att_t == 1 and cpos.x < 16.5 and absf(cpos.y - PITCH_W * 0.5) < 20.1)
		if in_opp_box:
			_execute_penalty_kick(att_t)
			return true

		# Free kick stays with attacking team
		_action_cooldown = 0.85
		last_event_sfx = "whistle"
		return true

	# Clean tackle wins possession
	ball_owner_team = def_t
	ball_owner_idx = def_idx
	_action_cooldown = 0.55
	last_event_sfx = "kick"
	return true


func _execute_penalty_kick(att_t: int) -> void:
	var att_team: Array = home_players if att_t == 0 else away_players
	var def_team: Array = away_players if att_t == 0 else home_players
	var taker_idx := _find_active_striker(att_team)
	var taker: Dictionary = att_team[taker_idx]
	var gk: Dictionary = def_team[0]
	var pen_x := PITCH_L - 11.0 if att_t == 0 else 11.0
	taker["pos_v"] = Vector2(pen_x, PITCH_W * 0.5)
	_log_event("%d' — PENALTI! Topun başında %s var!" % [int(minute), taker["name"]], "warn")

	var goal_x := PITCH_L if att_t == 0 else 0.0
	var target_z := GOAL_Y_MIN + 0.7 if randf() < 0.5 else GOAL_Y_MAX - 0.7
	ball.launch_shot(Vector2(pen_x, PITCH_W * 0.5), goal_x, randf_range(0.5, 1.8), target_z, 31.0, randf_range(-1.5, 1.5), att_t, taker_idx, 0.78)
	ball_owner_team = -1
	_shot_gk_checked = false
	if att_t == 0:
		stats["home_shots"] = int(stats["home_shots"]) + 1
		stats["home_xg"] = float(stats["home_xg"]) + 0.78
	else:
		stats["away_shots"] = int(stats["away_shots"]) + 1
		stats["away_xg"] = float(stats["away_xg"]) + 0.78
	last_event_sfx = "kick"
	_action_cooldown = 1.3


func _make_pass(team_idx: int, from_idx: int, to_idx: int) -> void:
	var att_team: Array = home_players if team_idx == 0 else away_players
	var def_team: Array = away_players if team_idx == 0 else home_players
	if team_idx == 0:
		stats["home_passes"] = int(stats["home_passes"]) + 1
	else:
		stats["away_passes"] = int(stats["away_passes"]) + 1

	var passer: Dictionary = att_team[from_idx]
	var receiver: Dictionary = att_team[to_idx]

	# Real geometric offside check
	if PlayerAI.is_offside(receiver, passer["pos_v"], def_team, team_idx):
		if team_idx == 0:
			stats["home_offsides"] = int(stats["home_offsides"]) + 1
		else:
			stats["away_offsides"] = int(stats["away_offsides"]) + 1
		ball_owner_team = 1 - team_idx
		ball_owner_idx = clampi(2, 0, def_team.size() - 1)
		last_event_sfx = "whistle"
		_log_event("%d' — Ofsayt! %s savunmanın arkasına erken sarktı." % [int(minute), receiver["name"]], "info")
		return

	var pass_ok := randf() < clampf(0.68 + float(passer["pas"]) * 0.0028, 0.72, 0.94)
	last_event_sfx = "kick"
	if pass_ok:
		if team_idx == 0:
			stats["home_passes_ok"] = int(stats["home_passes_ok"]) + 1
		else:
			stats["away_passes_ok"] = int(stats["away_passes_ok"]) + 1
		# Launch physical pass ball toward receiver
		ball.launch_pass(passer["pos_v"], receiver["pos_v"], 25.0, 0.8 if (passer["pos_v"] as Vector2).distance_to(receiver["pos_v"]) > 22.0 else 0.0)
		ball_owner_team = -1
		_pass_target_team = team_idx
		_pass_target_idx = to_idx
	else:
		ball_owner_team = 1 - team_idx
		ball_owner_idx = _find_active_striker(def_team)


func _take_curved_shot(team_idx: int, shooter_idx: int, opp_goal: Vector2) -> void:
	var att_team: Array = home_players if team_idx == 0 else away_players
	var def_team: Array = away_players if team_idx == 0 else home_players
	var shooter: Dictionary = att_team[shooter_idx]
	var gk: Dictionary = def_team[0]
	var spos: Vector2 = shooter["pos_v"]
	var dist := spos.distance_to(opp_goal)

	# Hard physics rule: NO goals from 35m+ or kickoff!
	if dist > 34.0 or kickoff_lock_timer > 0.0:
		return

	var is_my_team := (team_idx == 0 and player_is_home) or (team_idx == 1 and not player_is_home)
	var xg := clampf(0.46 - dist * 0.013 + (float(shooter["sho"]) - float(gk["ovr"])) * 0.004, 0.05, 0.56)
	if is_my_team:
		xg += team_talk_bonus * 0.5

	if team_idx == 0:
		stats["home_shots"] = int(stats["home_shots"]) + 1
		stats["home_xg"] = float(stats["home_xg"]) + xg
	else:
		stats["away_shots"] = int(stats["away_shots"]) + 1
		stats["away_xg"] = float(stats["away_xg"]) + xg

	var on_target := randf() < clampf(0.50 + float(shooter["sho"]) * 0.003, 0.48, 0.80)
	var target_z: float
	var target_y: float
	if on_target:
		target_z = randf_range(GOAL_Y_MIN + 0.35, GOAL_Y_MAX - 0.35)
		target_y = randf_range(0.35, 2.25)
		if team_idx == 0:
			stats["home_sot"] = int(stats["home_sot"]) + 1
		else:
			stats["away_sot"] = int(stats["away_sot"]) + 1
	else:
		# Wide or over the bar
		target_z = (GOAL_Y_MIN - randf_range(1.2, 3.8)) if randf() < 0.5 else (GOAL_Y_MAX + randf_range(1.2, 3.8))
		target_y = randf_range(1.2, 3.8)

	var shot_spd := randf_range(27.0, 34.0)
	var magnus_spin := randf_range(-4.5, 4.5)
	ball.launch_shot(spos, opp_goal.x, target_y, target_z, shot_spd, magnus_spin, team_idx, shooter_idx, xg)
	ball_owner_team = -1
	_pass_target_team = -1
	_shot_gk_checked = false
	crowd_excitement = maxf(crowd_excitement, 0.85)
	last_event_sfx = "kick"


func _step_loose_ball(sim_dt: float) -> void:
	# Sub-step ball physics for crisp 60 FPS collision accuracy
	var sub_steps := maxi(1, int(ceil(sim_dt / 0.016)))
	var sub_dt := sim_dt / float(sub_steps)
	for _s in range(sub_steps):
		var ev := ball.step(sub_dt)
		ball_pos = ball.pos_2d()
		ball_z = maxf(0.0, ball.pos.y - 0.22)

		# Check pass reception
		if not ball.in_flight_shot and _pass_target_team >= 0:
			var t_arr: Array = home_players if _pass_target_team == 0 else away_players
			if _pass_target_idx >= 0 and _pass_target_idx < t_arr.size():
				var rpos: Vector2 = t_arr[_pass_target_idx]["pos_v"]
				if ball_pos.distance_to(rpos) < 2.2:
					ball_owner_team = _pass_target_team
					ball_owner_idx = _pass_target_idx
					_pass_target_team = -1
					_pass_target_idx = -1
					return

		# Check GK dive/save as shot enters the 6-yard box
		if ball.in_flight_shot and not _shot_gk_checked:
			var def_t := 1 - ball.shot_team
			var goal_x := PITCH_L if ball.shot_team == 0 else 0.0
			var near_goal := (ball.shot_team == 0 and ball.pos.x >= PITCH_L - 7.5) or (ball.shot_team == 1 and ball.pos.x <= 7.5)
			if near_goal:
				_shot_gk_checked = true
				var def_team: Array = home_players if def_t == 0 else away_players
				var gk: Dictionary = def_team[0]
				var res := PlayerAI.evaluate_gk_save(gk, ball, goal_x)
				if bool(res["saved"]):
					gk["rating"] = minf(10.0, float(gk["rating"]) + 0.45)
					var dir_txt := "sağa" if int(res["dive_dir"]) > 0 else ("sola" if int(res["dive_dir"]) < 0 else "yerinde")
					if bool(res["parry_corner"]):
						if ball.shot_team == 0:
							stats["home_corners"] = int(stats["home_corners"]) + 1
						else:
							stats["away_corners"] = int(stats["away_corners"]) + 1
						_log_event("%d' — İnanılmaz kurtarış! %s %s uçarak topu kornere çeldi!" % [int(minute), gk["name"], dir_txt], "save")
						# Award corner possession to attacking team near corner flag
						ball_owner_team = ball.shot_team
						var att_arr: Array = home_players if ball.shot_team == 0 else away_players
						ball_owner_idx = clampi(7, 1, att_arr.size() - 1)
						att_arr[ball_owner_idx]["pos_v"] = Vector2(PITCH_L - 4.0 if ball.shot_team == 0 else 4.0, 4.0 if randf() < 0.5 else PITCH_W - 4.0)
						ball.set_carried(att_arr[ball_owner_idx]["pos_v"], 1.0 if ball.shot_team == 0 else -1.0)
					else:
						_log_event("%d' — %s %s uzanıp şutu kontrol etti!" % [int(minute), gk["name"], dir_txt], "save")
						ball_owner_team = def_t
						ball_owner_idx = 0
						ball.set_carried(gk["pos_v"], 1.0 if def_t == 0 else -1.0)
					last_event_sfx = "kick"
					ball_pos = ball.pos_2d()
					ball_z = 0.0
					return

		# Post / Crossbar metallic bounce!
		if bool(ev["post_hit"]):
			last_event_sfx = "kick"
			crowd_excitement = 0.92
			_log_event("%d' — DİREKTEN DÖNDÜ! Top direkten oyun alanına geri sekti!" % int(minute), "warn")
			return

		# GOAL!
		var goal_t := int(ev["goal"])
		if goal_t >= 0:
			var att_team: Array = home_players if goal_t == 0 else away_players
			var def_team: Array = away_players if goal_t == 0 else home_players
			var s_idx := clampi(ball.shot_shooter_idx, 0, att_team.size() - 1)
			var shooter: Dictionary = att_team[s_idx]
			if goal_t == 0:
				home_goals += 1
				last_goal_side = 0
			else:
				away_goals += 1
				last_goal_side = 1
			goal_net_ripple = 2.2 # Goal net ripples ONLY on goals!
			crowd_excitement = 1.0
			shooter["goals"] = int(shooter["goals"]) + 1
			shooter["rating"] = minf(10.0, float(shooter["rating"]) + 1.15)
			def_team[0]["rating"] = maxf(4.5, float(def_team[0]["rating"]) - 0.35)
			last_event_sfx = "goal_roar"
			_log_event("%d' — GOOOOL! %s falsolu vuruşla ağları havalandırdı! (%d-%d)" % [int(minute), shooter["name"], home_goals, away_goals], "goal")
			_reset_for_kickoff(1 - goal_t)
			return

		# Out of bounds
		if not str(ev["out"]).is_empty():
			if str(ev["out"]).begins_with("goal_line"):
				var gk_team := 1 if str(ev["out"]) == "goal_line_right" else 0
				ball_owner_team = gk_team
				ball_owner_idx = 0
				var gk_p: Dictionary = (home_players[0] if gk_team == 0 else away_players[0])
				ball.set_carried(gk_p["pos_v"], 1.0 if gk_team == 0 else -1.0)
				_log_event("%d' — Şut auta gitti, kale vuruşu kullanılıyor." % int(minute), "info")
			else:
				ball_owner_team = 1 - ball.last_touch_team
				ball_owner_idx = clampi(5, 1, 9)
				var arr: Array = home_players if ball_owner_team == 0 else away_players
				ball.set_carried(arr[ball_owner_idx]["pos_v"], 1.0 if ball_owner_team == 0 else -1.0)
			ball_pos = ball.pos_2d()
			ball_z = 0.0
			return

	# If loose ball slowed down without a pass target, nearest player picks it up
	if ball.vel.length() < 2.2:
		var best_t := 0
		var best_i := 5
		var best_d := 9999.0
		for t_idx: int in [0, 1]:
			var arr: Array = home_players if t_idx == 0 else away_players
			for i in range(arr.size()):
				if bool(arr[i].get("sent_off", false)):
					continue
				var d := (arr[i]["pos_v"] as Vector2).distance_to(ball_pos)
				if d < best_d:
					best_d = d; best_t = t_idx; best_i = i
		ball_owner_team = best_t
		ball_owner_idx = best_i


func _resolve_penalties() -> void:
	var hp := randi_range(3, 5)
	var ap := randi_range(3, 5)
	if hp == ap:
		if randf() < 0.5:
			hp += 1
		else:
			ap += 1
	pen_text = "%d-%d Pen" % [hp, ap]
	_log_event("120' — Seri Penaltılar sonucu: %s" % pen_text, "goal")


## Smart Substitution Suggestions: flags <62% fitness, yellow card, or rating <6.2, suggests best compatible bench player
func get_smart_sub_suggestions() -> Array:
	if subs_used_player >= 5:
		return []
	var my_xi: Array = home_players if player_is_home else away_players
	var my_bench: Array = home_bench if player_is_home else away_bench
	if my_bench.is_empty():
		return []
	var out: Array = []
	for i in range(1, my_xi.size()):
		var p: Dictionary = my_xi[i]
		if bool(p.get("sent_off", false)):
			continue
		var reason := ""
		if float(p["fitness"]) < 62.0:
			reason = "Yorgun (%%%d)" % int(p["fitness"])
		elif int(p["yellow"]) > 0:
			reason = "Sarı Kartlı"
		elif float(p["rating"]) < 6.2:
			reason = "Düşük Form (%.1f)" % float(p["rating"])
		if reason.is_empty():
			continue
		var best_b_idx := -1
		var best_score := -1.0
		for b_i in range(my_bench.size()):
			var bp: Dictionary = my_bench[b_i]
			if str(bp["pos"]) == "GK":
				continue
			var sc := DataGenerator.effective_ovr_for_role(bp, str(p["slot_role"]))
			if sc > best_score:
				best_score = sc
				best_b_idx = b_i
		if best_b_idx >= 0:
			out.append({
				"out_idx": i,
				"out_name": str(p["name"]),
				"reason": reason,
				"in_idx": best_b_idx,
				"in_name": str(my_bench[best_b_idx]["name"]),
				"in_ovr": int(my_bench[best_b_idx]["ovr"]),
				"role": str(p["slot_role"]),
			})
			if out.size() >= 2:
				break
	return out


func perform_substitution(out_idx: int, in_bench_idx: int) -> bool:
	if subs_used_player >= 5:
		return false
	var my_xi: Array = home_players if player_is_home else away_players
	var my_bench: Array = home_bench if player_is_home else away_bench
	if out_idx < 0 or out_idx >= my_xi.size() or in_bench_idx < 0 or in_bench_idx >= my_bench.size():
		return false
	var out_p: Dictionary = my_xi[out_idx]
	if bool(out_p.get("sent_off", false)):
		return false
	var in_base: Dictionary = my_bench[in_bench_idx]
	my_bench.remove_at(in_bench_idx)
	my_xi[out_idx] = {
		"id": str(in_base["id"]),
		"name": str(in_base["name"]),
		"pos": str(in_base["pos"]),
		"slot_role": str(out_p["slot_role"]),
		"ovr": int(in_base["ovr"]),
		"stamina": int(in_base["stamina"]),
		"pace": int(in_base["pace"]),
		"sho": int(in_base["sho"]),
		"pas": int(in_base["pas"]),
		"def": int(in_base["def"]),
		"shirt": int(in_base["shirt"]),
		"fitness": 100.0,
		"rating": 6.6,
		"goals": 0,
		"assists": 0,
		"yellow": 0,
		"red": 0,
		"sent_off": false,
		"sprinting": false,
		"dive_dir": 0,
		"dive_timer": 0.0,
		"move_speed": 0.0,
		"yaw": float(out_p.get("yaw", 0.0)),
		"anim_phase": 0.0,
		"home_x": float(out_p["home_x"]),
		"home_y": float(out_p["home_y"]),
		"pos_v": out_p["pos_v"],
	}
	subs_used_player += 1
	_log_event("%d' — Oyuncu Değişikliği: %s çıktı, %s oyuna girdi! (%d/5)" % [int(minute), out_p["name"], in_base["name"], subs_used_player], "info")
	return true


func get_motm() -> Dictionary:
	var best: Dictionary = {}
	var best_r := -1.0
	for p in home_players + away_players:
		if float(p["rating"]) > best_r:
			best_r = float(p["rating"])
			best = p
	return best


func get_possession_pct() -> Vector2i:
	var total := maxi(1, int(stats["home_poss_ticks"]) + int(stats["away_poss_ticks"]))
	var hp := int(round(float(stats["home_poss_ticks"]) * 100.0 / float(total)))
	return Vector2i(hp, 100 - hp)


func build_result_summary() -> Dictionary:
	var my_xi: Array = home_players if player_is_home else away_players
	var p_stats: Dictionary = {}
	for p in my_xi:
		p_stats[str(p["id"])] = {
			"fitness": float(p["fitness"]),
			"goals": int(p["goals"]),
			"assists": int(p["assists"]),
			"yellow": int(p["yellow"]),
			"red": int(p["red"]),
			"rating": float(p["rating"]),
		}
	return {
		"home_goals": home_goals,
		"away_goals": away_goals,
		"pen_text": pen_text,
		"motm": get_motm(),
		"stats": stats.duplicate(),
		"player_stats": p_stats,
	}


func _log_event(text: String, kind: String) -> void:
	commentary.push_front({"min": int(minute), "text": text, "kind": kind})
	if commentary.size() > 30:
		commentary.resize(30)
