extends Node

## ZEPHYR MANAGER 27 — Isolated World Data Router & Shared Tactical Helpers
## Strictly routes world generation and regen creation to two isolated modules:
##   - NoDataDB     ("NO_DATA" mode: 100% fictional leagues, clubs, stadiums, players)
##   - ZephyrFullDB ("ZEPHYR-FULL" mode: verified 18-league real-world database)
## Mixing data between the two modes is structurally impossible.

# 8 FM-level Formations: coordinates (x: 0..1 left-to-right, y: 0..1 top-opponent-goal to bottom-own-goal)
# GK at y=0.90 (closest to camera in 3D), Forwards at y=0.14..0.22 (furthest, facing opponent goal).
const FORMATIONS: Dictionary = {
	"4-2-3-1": [
		{"role": "GK", "x": 0.50, "y": 0.90},
		{"role": "LB", "x": 0.16, "y": 0.72},
		{"role": "CB", "x": 0.38, "y": 0.76},
		{"role": "CB", "x": 0.62, "y": 0.76},
		{"role": "RB", "x": 0.84, "y": 0.72},
		{"role": "CDM", "x": 0.38, "y": 0.56},
		{"role": "CDM", "x": 0.62, "y": 0.56},
		{"role": "LW", "x": 0.18, "y": 0.34},
		{"role": "CAM", "x": 0.50, "y": 0.36},
		{"role": "RW", "x": 0.82, "y": 0.34},
		{"role": "ST", "x": 0.50, "y": 0.15},
	],
	"4-3-3": [
		{"role": "GK", "x": 0.50, "y": 0.90},
		{"role": "LB", "x": 0.16, "y": 0.72},
		{"role": "CB", "x": 0.38, "y": 0.76},
		{"role": "CB", "x": 0.62, "y": 0.76},
		{"role": "RB", "x": 0.84, "y": 0.72},
		{"role": "CM", "x": 0.30, "y": 0.52},
		{"role": "CDM", "x": 0.50, "y": 0.57},
		{"role": "CM", "x": 0.70, "y": 0.52},
		{"role": "LW", "x": 0.18, "y": 0.24},
		{"role": "ST", "x": 0.50, "y": 0.15},
		{"role": "RW", "x": 0.82, "y": 0.24},
	],
	"4-4-2": [
		{"role": "GK", "x": 0.50, "y": 0.90},
		{"role": "LB", "x": 0.16, "y": 0.73},
		{"role": "CB", "x": 0.38, "y": 0.76},
		{"role": "CB", "x": 0.62, "y": 0.76},
		{"role": "RB", "x": 0.84, "y": 0.73},
		{"role": "LM", "x": 0.16, "y": 0.48},
		{"role": "CM", "x": 0.39, "y": 0.52},
		{"role": "CM", "x": 0.61, "y": 0.52},
		{"role": "RM", "x": 0.84, "y": 0.48},
		{"role": "ST", "x": 0.38, "y": 0.17},
		{"role": "ST", "x": 0.62, "y": 0.17},
	],
	"3-5-2": [
		{"role": "GK", "x": 0.50, "y": 0.90},
		{"role": "CB", "x": 0.28, "y": 0.76},
		{"role": "CB", "x": 0.50, "y": 0.78},
		{"role": "CB", "x": 0.72, "y": 0.76},
		{"role": "LWB", "x": 0.14, "y": 0.52},
		{"role": "CDM", "x": 0.36, "y": 0.56},
		{"role": "CM", "x": 0.50, "y": 0.44},
		{"role": "CDM", "x": 0.64, "y": 0.56},
		{"role": "RWB", "x": 0.86, "y": 0.52},
		{"role": "ST", "x": 0.38, "y": 0.17},
		{"role": "ST", "x": 0.62, "y": 0.17},
	],
	"3-4-3": [
		{"role": "GK", "x": 0.50, "y": 0.90},
		{"role": "CB", "x": 0.28, "y": 0.76},
		{"role": "CB", "x": 0.50, "y": 0.78},
		{"role": "CB", "x": 0.72, "y": 0.76},
		{"role": "LM", "x": 0.15, "y": 0.50},
		{"role": "CM", "x": 0.39, "y": 0.53},
		{"role": "CM", "x": 0.61, "y": 0.53},
		{"role": "RM", "x": 0.85, "y": 0.50},
		{"role": "LW", "x": 0.20, "y": 0.24},
		{"role": "ST", "x": 0.50, "y": 0.15},
		{"role": "RW", "x": 0.80, "y": 0.24},
	],
	"4-1-4-1": [
		{"role": "GK", "x": 0.50, "y": 0.90},
		{"role": "LB", "x": 0.16, "y": 0.73},
		{"role": "CB", "x": 0.38, "y": 0.76},
		{"role": "CB", "x": 0.62, "y": 0.76},
		{"role": "RB", "x": 0.84, "y": 0.73},
		{"role": "CDM", "x": 0.50, "y": 0.60},
		{"role": "LM", "x": 0.16, "y": 0.42},
		{"role": "CM", "x": 0.38, "y": 0.44},
		{"role": "CM", "x": 0.62, "y": 0.44},
		{"role": "RM", "x": 0.84, "y": 0.42},
		{"role": "ST", "x": 0.50, "y": 0.15},
	],
	"5-3-2": [
		{"role": "GK", "x": 0.50, "y": 0.90},
		{"role": "LWB", "x": 0.13, "y": 0.66},
		{"role": "CB", "x": 0.30, "y": 0.76},
		{"role": "CB", "x": 0.50, "y": 0.78},
		{"role": "CB", "x": 0.70, "y": 0.76},
		{"role": "RWB", "x": 0.87, "y": 0.66},
		{"role": "CM", "x": 0.32, "y": 0.49},
		{"role": "CDM", "x": 0.50, "y": 0.55},
		{"role": "CM", "x": 0.68, "y": 0.49},
		{"role": "ST", "x": 0.38, "y": 0.17},
		{"role": "ST", "x": 0.62, "y": 0.17},
	],
	"4-2-2-2": [
		{"role": "GK", "x": 0.50, "y": 0.90},
		{"role": "LB", "x": 0.16, "y": 0.73},
		{"role": "CB", "x": 0.38, "y": 0.76},
		{"role": "CB", "x": 0.62, "y": 0.76},
		{"role": "RB", "x": 0.84, "y": 0.73},
		{"role": "CDM", "x": 0.38, "y": 0.57},
		{"role": "CDM", "x": 0.62, "y": 0.57},
		{"role": "CAM", "x": 0.28, "y": 0.36},
		{"role": "CAM", "x": 0.72, "y": 0.36},
		{"role": "ST", "x": 0.38, "y": 0.16},
		{"role": "ST", "x": 0.62, "y": 0.16},
	],
}

# Position compatibility map: primary -> compatible secondary roles
const SECONDARY_COMPAT: Dictionary = {
	"GK": [],
	"CB": ["CDM", "LB", "RB"],
	"LB": ["LWB", "CB", "LM"],
	"RB": ["RWB", "CB", "RM"],
	"LWB": ["LB", "LM", "LW"],
	"RWB": ["RB", "RM", "RW"],
	"CDM": ["CM", "CB"],
	"CM": ["CDM", "CAM", "LM", "RM"],
	"CAM": ["CM", "LW", "RW", "ST"],
	"LM": ["LW", "LWB", "CM", "RM"],
	"RM": ["RW", "RWB", "CM", "LM"],
	"LW": ["LM", "RW", "CAM", "ST"],
	"RW": ["RM", "LW", "CAM", "ST"],
	"ST": ["CAM", "LW", "RW"],
}


const _NO_DATA_DB := preload("res://scripts/data/no_data_db.gd")
const _ZEPHYR_FULL_DB := preload("res://scripts/data/zephyr_full_db.gd")


func get_league_defs(license_mode: String = "NO_DATA") -> Array:
	if license_mode == "ZEPHYR-FULL":
		return _ZEPHYR_FULL_DB.get_league_defs()
	return _NO_DATA_DB.get_league_defs()


func generate_world(seed_val: int, license_mode: String = "NO_DATA") -> Dictionary:
	if license_mode == "ZEPHYR-FULL":
		return _ZEPHYR_FULL_DB.generate_world(seed_val, self)
	return _NO_DATA_DB.generate_world(seed_val, self)


func generate_regen_wonderkid(
	cid: String, club_rep: int, youth_level: int, next_id_num: int,
	license_mode: String = "NO_DATA", country: String = "TR", tier: int = 1
) -> Dictionary:
	if license_mode == "ZEPHYR-FULL":
		return _ZEPHYR_FULL_DB.generate_regen_wonderkid(cid, country, club_rep, tier, youth_level, next_id_num, self)
	return _NO_DATA_DB.generate_regen_wonderkid(cid, country, club_rep, tier, youth_level, next_id_num, self)


func get_position_fit(player: Dictionary, slot_role: String) -> int:
	var p_pos: String = str(player.get("pos", "CM"))
	if p_pos == slot_role:
		return 2 # Green Natural
	var sec: String = str(player.get("sec_pos", ""))
	if sec == slot_role:
		return 1 # Yellow Secondary
	var compat: Array = SECONDARY_COMPAT.get(p_pos, [])
	if compat.has(slot_role):
		return 1
	return 0 # Red Out of position


func effective_ovr_for_role(player: Dictionary, slot_role: String) -> float:
	var base := float(player.get("ovr", 65))
	var fit := get_position_fit(player, slot_role)
	var fit_mult := 1.0 if fit == 2 else (0.91 if fit == 1 else 0.72)
	var stam_mult := clampf(float(player.get("fitness", 100.0)) / 100.0, 0.55, 1.0)
	return base * fit_mult * (0.85 + 0.15 * stam_mult)


func make_short_code(club_name: String) -> String:
	var clean := club_name.replace("İ", "I").replace("Ş", "S").replace("Ğ", "G").replace("Ü", "U").replace("Ö", "O").replace("Ç", "C")
	var parts := clean.split(" ")
	if parts.size() >= 2 and parts[0].length() >= 2 and parts[1].length() >= 1:
		return (parts[0].substr(0, 2) + parts[1].substr(0, 1)).to_upper()
	return clean.substr(0, 3).to_upper()


func calc_club_budget(rep: int, tier: int, rng: RandomNumberGenerator) -> int:
	if tier == 4:
		return rng.randi_range(150000, 550000)
	if tier == 3:
		return rng.randi_range(350000, 1400000)
	if tier == 2:
		if rep >= 70:
			return rng.randi_range(4000000, 14000000) # EFL Championship
		return rng.randi_range(1200000, 4500000) # Trendyol 1. Lig
	# Tier 1 scaled strictly by club reputation
	if rep >= 85:
		return rng.randi_range(42000000, 98000000)
	elif rep >= 79:
		return rng.randi_range(14000000, 36000000)
	elif rep >= 74:
		return rng.randi_range(5500000, 13000000)
	elif rep >= 70:
		return rng.randi_range(2200000, 5200000)
	return rng.randi_range(1200000, 2800000)


func build_player_dict(
	pid: String, cid: String, pname: String, age: int, pos: String,
	ovr: int, pot: int, tier: int, club_rep: int, shirt_no: int,
	nat: String, rng: RandomNumberGenerator
) -> Dictionary:
	var compat: Array = SECONDARY_COMPAT.get(pos, [])
	var sec_pos: String = str(compat[rng.randi_range(0, compat.size() - 1)]) if compat.size() > 0 else ""

	var val := _calc_market_value(ovr, pot, age, tier, club_rep)
	var wage := maxi(250, int(val * 0.0021))

	var stamina_attr := clampi(ovr + rng.randi_range(-8, 10), 48, 96)
	var pace := clampi(ovr + rng.randi_range(-10, 10), 42, 97)
	var shooting := clampi(ovr + (rng.randi_range(0, 10) if pos in ["ST", "LW", "RW", "CAM"] else rng.randi_range(-18, -2)), 30, 96)
	var passing := clampi(ovr + (rng.randi_range(0, 10) if pos in ["CM", "CAM", "CDM"] else rng.randi_range(-8, 4)), 40, 96)
	var defending := clampi(ovr + (rng.randi_range(2, 10) if pos in ["CB", "LB", "RB", "CDM", "LWB", "RWB"] else rng.randi_range(-22, -6)), 25, 96)

	return {
		"id": pid,
		"club_id": cid,
		"name": pname,
		"age": age,
		"pos": pos,
		"sec_pos": sec_pos,
		"ovr": ovr,
		"pot": pot,
		"fitness": 100.0,
		"morale": 75,
		"value": val,
		"wage": wage,
		"contract": rng.randi_range(1, 5),
		"release_clause": int(val * 1.65),
		"shirt": shirt_no,
		"nat": nat,
		"goals": 0,
		"assists": 0,
		"apps": 0,
		"yellow": 0,
		"red": 0,
		"injured_weeks": 0,
		"injury_type": "",
		"is_loan": false,
		"stamina": stamina_attr,
		"pace": pace,
		"sho": shooting,
		"pas": passing,
		"def": defending,
		"role": _default_role_for_pos(pos),
	}


func _calc_market_value(ovr: int, pot: int, age: int, tier: int, club_rep: int = 75) -> int:
	var eff := float(ovr) + maxf(0.0, float(pot - ovr) * 0.30)
	var base := 75000.0
	if eff >= 86.0:
		base = 34000000.0 + (eff - 86.0) * 14000000.0
	elif eff >= 80.0:
		base = 10500000.0 + (eff - 80.0) * 3800000.0
	elif eff >= 74.0:
		base = 3200000.0 + (eff - 74.0) * 1200000.0
	elif eff >= 68.0:
		base = 850000.0 + (eff - 68.0) * 380000.0
	elif eff >= 60.0:
		base = 200000.0 + (eff - 60.0) * 80000.0
	else:
		base = 45000.0 + maxf(0.0, eff - 45.0) * 10000.0

	var age_mult := 1.15 if age <= 22 else (1.0 if age <= 28 else (0.68 if age <= 31 else (0.38 if age <= 34 else 0.20)))

	# Strict tier + club reputation cap so lower tiers / low-budget clubs NEVER get absurd €20M-€30M players
	var cap := 135000000.0
	if tier == 4:
		cap = 320000.0
	elif tier == 3:
		cap = 850000.0
	elif tier == 2:
		cap = 8500000.0 if club_rep >= 70 else 2400000.0
	else:
		if club_rep < 71:
			cap = 4500000.0
		elif club_rep < 76:
			cap = 11000000.0
		elif club_rep < 81:
			cap = 32000000.0
		elif club_rep < 85:
			cap = 65000000.0

	return int(clampf(base * age_mult, 35000.0, cap))


func _default_role_for_pos(pos: String) -> String:
	match pos:
		"GK": return "Libero Kaleci"
		"CB": return "Pasör Stoper"
		"LB", "RB", "LWB", "RWB": return "Hücumcu Bek"
		"CDM": return "Çapa"
		"CM": return "İki Yönlü Orta Saha"
		"CAM": return "Oyun Kurucu"
		"LW", "RW", "LM", "RM": return "Ters Ayaklı Kanat"
		"ST": return "Komple Forvet"
	return "Standart"
