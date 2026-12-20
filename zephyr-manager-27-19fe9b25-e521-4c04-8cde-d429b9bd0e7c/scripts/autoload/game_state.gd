extends Node

## ZEPHYR MANAGER 27 — Career State, Save Slots (PillowfortStorage + JSON/ZM27:),
## League/Cup Simulation, Transfers, Youth Academy, Facilities, Medical & Press.

signal state_changed

const SAVE_SLOT_COUNT := 5
const ARCHETYPES := ["Despot", "Cesaretlendirici", "Taktik Dehası", "Kurt Pazarlık"]

const ARCHETYPE_DESC: Dictionary = {
	"Despot": "Soyunma odasında sert disiplin (+%12 reaksiyon, düşük tahammül).",
	"Cesaretlendirici": "Genç ve morali düşük oyuncularda +%15 moral ve kondisyon direnci.",
	"Taktik Dehası": "Devre arası ve maç önü taktik konuşmalarda +%10 maç motoru sinerjisi.",
	"Kurt Pazarlık": "Tüm bonservis ve maaş görüşmelerinde otomatik -%7 indirim avantajı.",
}

const MENTALITIES := ["Çok Savunmacı", "Savunmacı", "Dengeli", "Hücumcu", "Çok Hücumcu"]
const PASS_STYLES := ["Kısa Pas", "Karışık", "Direkt Pas"]
const TEMPOS := ["Düşük", "Normal", "Yüksek"]
const WIDTHS := ["Dar", "Normal", "Geniş"]
const PRESS_LEVELS := ["Düşük Blok", "Orta Pres", "Gegenpress"]
const DEF_LINES := ["Derin", "Standart", "Önde"]

const TRAINING_DAYS := [
	{"day": "Pazartesi", "focus": "Kondisyon & Dayanıklılık"},
	{"day": "Salı", "focus": "Taktik & Diziliş"},
	{"day": "Çarşamba", "focus": "Bitiricilik & Hücum"},
	{"day": "Perşembe", "focus": "Savunma & Duran Top"},
	{"day": "Cuma", "focus": "Maç Öncesi Ter İdmanı"},
	{"day": "Cumartesi", "focus": "Maç Günü / Aktivasyon"},
	{"day": "Pazar", "focus": "Dinlenme (Toparlanma)"},
]

# Active world & career data
var career_active := false
var world_seed: int = 272027
var license_mode: String = "NO_DATA" # "NO_DATA" or "ZEPHYR-FULL"
var render_3d_enabled := true
var webgl_fallback_2d := false

var leagues: Array = []
var clubs: Dictionary = {}
var players: Dictionary = {}
var selected_league_ids: Array = ["tr_1", "tr_2", "en_1", "es_1", "it_1", "de_1"]

var season: int = 1
var week: int = 1
var max_weeks: int = 38
var player_club_id: String = ""

var manager: Dictionary = {
	"name": "Teknik Direktör",
	"archetype": "Taktik Dehası",
	"avatar_mode_3d": true,
	"suit_color": "#0e7490",
	"hair_color": "#1e293b",
	"skin_color": "#e2b89b",
	"photo_tag": "Varsayılan Stüdyo Portresi",
}

var board_confidence: int = 75
var fan_satisfaction: int = 72
var board_target_rank: int = 6
var fired := false
var job_offers: Array = []

var tactics: Dictionary = {
	"formation": "4-2-3-1",
	"mentality": 2, # 0..4
	"passing": 1, # 0..2
	"tempo": 1, # 0..2
	"width": 1, # 0..2
	"pressing": 1, # 0..2
	"def_line": 1, # 0..2
	"offside_trap": false,
	"counter_attack": true,
	"time_wasting": false,
	"captain_id": "",
	"penalty_id": "",
	"freekick_id": "",
	"corner_id": "",
}

var starting_11: Array = [] # 11 player IDs
var subs: Array = [] # up to 9 player IDs
var reserves: Array = [] # remaining player IDs

var standings: Dictionary = {} # league_id -> Array of {club_id, p, w, d, l, gf, ga, pts}
var fixtures: Dictionary = {} # league_id -> Array of rounds, each round Array of {home, away, hg, ag, played}
var cup_rounds: Array = [] # National Cup fixtures
var euro_rounds: Array = [] # European Cup fixtures

var inbox: Array = [] # {id, week, title, body, category, read}
var trophy_room: Array = [] # {season, title, club}
var shortlist: Array = [] # player IDs
var scout_reports: Dictionary = {} # player_id -> text
var youth_academy: Array = [] # Array of prospect player dicts
var regen_counter: int = 100

var training_intensity: int = 1 # 0 Hafif, 1 Dengeli, 2 Yoğun
var rehab_mode: String = "SAFE" # "SAFE" (0% relapse) or "HEAVY" (35% faster, 18% relapse)
var matches_since_injury: int = 0

var finances: Dictionary = {
	"sponsor_weekly": 180000,
	"ticket_weekly": 240000,
	"merch_weekly": 95000,
	"wage_weekly": 210000,
	"transfer_net": 0,
	"ffp_limit": 25000000,
}

var pending_match: Dictionary = {} # Set when launching match_screen
var last_match_summary: Dictionary = {}
var pending_press_event: Dictionary = {}
var _unsub_auto_save: Callable


func _ready() -> void:
	_detect_3d_safety()
	_load_global_settings()
	_register_autosave()


func _exit_tree() -> void:
	if _unsub_auto_save.is_valid():
		_unsub_auto_save.call()


func _detect_3d_safety() -> void:
	# Always safe in gl_compatibility; fallback cleanly if headless dummy renderer
	var drv := DisplayServer.get_name()
	if drv == "headless":
		webgl_fallback_2d = false
	render_3d_enabled = not webgl_fallback_2d


func _load_global_settings() -> void:
	var res: Dictionary = await PillowfortStorage.get_value("zm27_settings", null)
	if res.get("ok", false) and res.get("data") is Dictionary:
		var d: Dictionary = res["data"]
		license_mode = str(d.get("license_mode", "NO_DATA"))
		render_3d_enabled = bool(d.get("render_3d", true))
		AudioManager.set_muted(bool(d.get("muted", false)))


func save_global_settings() -> void:
	PillowfortStorage.set_value("zm27_settings", {
		"license_mode": license_mode,
		"render_3d": render_3d_enabled,
		"muted": AudioManager.muted,
	})


func _register_autosave() -> void:
	_unsub_auto_save = PillowfortStorage.on_auto_save(func(_reason: String) -> Dictionary:
		if not career_active:
			return {}
		return {"zm27_slot_1": _serialize_compact_save("Otomatik Kayıt")}
	, {"intervalMs": 15000})


func reset_world_for_license_switch() -> void:
	career_active = false
	player_club_id = ""
	season = 1
	week = 1
	max_weeks = 38
	fired = false
	leagues.clear()
	clubs.clear()
	players.clear()
	standings.clear()
	fixtures.clear()
	cup_rounds.clear()
	euro_rounds.clear()
	starting_11.clear()
	subs.clear()
	reserves.clear()
	inbox.clear()
	trophy_room.clear()
	shortlist.clear()
	scout_reports.clear()
	youth_academy.clear()
	pending_match.clear()
	last_match_summary.clear()
	pending_press_event.clear()
	job_offers.clear()
	matches_since_injury = 0
	state_changed.emit()


func set_license_code(code: String) -> bool:
	var c := code.strip_edges().to_upper()
	if c == "ZEPHYR-FULL":
		license_mode = "ZEPHYR-FULL"
		reset_world_for_license_switch()
		save_global_settings()
		ThemeManager.show_toast("ZEPHYR-FULL Lisansı Aktif! 18 Lig, 350 Kulüp ve 6.300 Oyuncu sıfırdan yüklendi.", "success")
		AudioManager.play_sfx("save_chime")
		return true
	elif c == "NO DATA" or c == "NO_DATA" or c == "":
		license_mode = "NO_DATA"
		reset_world_for_license_switch()
		save_global_settings()
		ThemeManager.show_toast("No Data (Kurgusal Veritabanı) moduna geçildi. Tüm veriler sıfırlandı.", "info")
		return true
	ThemeManager.show_toast("Geçersiz lisans kodu! Geçerli kod: ZEPHYR-FULL", "error")
	return false


func preview_world_for_setup(seed_val: int = 272027) -> Dictionary:
	return DataGenerator.generate_world(seed_val, license_mode)


func start_new_career(club_id: String, chosen_leagues: Array, mgr_name: String, mgr_arch: String, seed_val: int = 272027, suit_hex: String = "#0e7490") -> void:
	# Clean full state reset without reloading scene tree
	career_active = true
	world_seed = seed_val
	season = 1
	week = 1
	fired = false
	leagues.clear()
	clubs.clear()
	players.clear()
	standings.clear()
	fixtures.clear()
	cup_rounds.clear()
	euro_rounds.clear()
	starting_11.clear()
	subs.clear()
	reserves.clear()
	job_offers.clear()
	inbox.clear()
	trophy_room.clear()
	shortlist.clear()
	scout_reports.clear()
	youth_academy.clear()
	pending_match.clear()
	last_match_summary.clear()
	pending_press_event.clear()
	matches_since_injury = 0

	var w := DataGenerator.generate_world(world_seed, license_mode)
	leagues = w["leagues"]
	clubs = w["clubs"]
	players = w["players"]

	selected_league_ids = chosen_leagues.duplicate()
	player_club_id = club_id
	var club: Dictionary = clubs.get(player_club_id, {})
	if club.is_empty() and clubs.size() > 0:
		player_club_id = str(clubs.keys()[0])
		club = clubs[player_club_id]

	var club_lid: String = str(club.get("league_id", "tr_1"))
	if not selected_league_ids.has(club_lid):
		selected_league_ids.append(club_lid)

	# Ensure 100% fitness & clean stats for all players
	for pid in players.keys():
		var p: Dictionary = players[pid]
		p["fitness"] = 100.0
		p["goals"] = 0
		p["assists"] = 0
		p["apps"] = 0
		p["yellow"] = 0
		p["red"] = 0
		p["injured_weeks"] = 0
		p["injury_type"] = ""
		p["morale"] = 78

	var clean_mgr_name := mgr_name.strip_edges()
	manager["name"] = clean_mgr_name if not clean_mgr_name.is_empty() else "Teknik Direktör"
	manager["archetype"] = mgr_arch if ARCHETYPES.has(mgr_arch) else "Taktik Dehası"
	manager["suit_color"] = suit_hex

	board_confidence = 76
	fan_satisfaction = 74
	var club_rep := int(club.get("rep", 70))
	board_target_rank = 2 if club_rep >= 80 else (5 if club_rep >= 72 else (10 if club_rep >= 62 else 14))

	_init_club_finances(club)
	_init_squad_slots(club)
	auto_pick_best_tactic_and_11(false)
	_generate_youth_intake(4)
	_init_season_competitions()

	add_inbox("Hoş Geldiniz, %s!" % manager["name"],
		"%s yönetimi yeni sezonda sizinle anlaşmaktan gurur duyuyor. Sezon hedefimiz ligi ilk %d içinde bitirmek. Başarılar dileriz!" % [club["name"], board_target_rank],
		"Yönetim")
	add_inbox("Sezon Öncesi Basın Toplantısı",
		"Medya mensupları yeni teknik direktör olarak hedeflerinizi ve oyun felsefenizi merak ediyor. Basın toplantısına katılabilirsiniz.",
		"Basın")
	_create_press_conference("Sezon Açılışı")

	save_to_slot(1, "Kariyer - %s (S%d H%d)" % [club["short"], season, week])
	state_changed.emit()


func _init_club_finances(club: Dictionary) -> void:
	var rep := float(club.get("rep", 68))
	var fac: Dictionary = club.get("facilities", {"stadium": 2, "training": 2, "youth": 2})
	var stad_lvl := int(fac.get("stadium", 2))
	finances["sponsor_weekly"] = int(pow(rep / 50.0, 2.8) * 65000.0)
	finances["ticket_weekly"] = int(int(club.get("capacity", 15000)) * (6.0 + stad_lvl * 1.8))
	finances["merch_weekly"] = int(pow(rep / 50.0, 2.6) * 35000.0)
	finances["wage_weekly"] = _calc_total_wages(player_club_id)
	finances["transfer_net"] = 0
	finances["ffp_limit"] = maxi(2000000, int(club.get("budget", 3000000)) * 2)


func _calc_total_wages(cid: String) -> int:
	var c: Dictionary = clubs.get(cid, {})
	var sq: Array = c.get("squad", [])
	var total := 0
	for pid in sq:
		if players.has(pid):
			total += int(players[pid].get("wage", 1000))
	return total


func _init_squad_slots(club: Dictionary) -> void:
	var sq: Array = club.get("squad", []).duplicate()
	starting_11.clear()
	subs.clear()
	reserves.clear()
	for i in range(sq.size()):
		if i < 11:
			starting_11.append(sq[i])
		elif i < 20:
			subs.append(sq[i])
		else:
			reserves.append(sq[i])
	_assign_default_set_pieces()


func _assign_default_set_pieces() -> void:
	if starting_11.is_empty():
		return
	var best_cap := str(starting_11[0])
	var best_pen := str(starting_11[0])
	var best_fk := str(starting_11[0])
	var best_cor := str(starting_11[0])
	var cap_sc := -1
	var pen_sc := -1
	var fk_sc := -1
	var cor_sc := -1
	for pid in starting_11:
		if not players.has(pid):
			continue
		var p: Dictionary = players[pid]
		var cs := int(p["ovr"]) + int(p["age"])
		if cs > cap_sc:
			cap_sc = cs; best_cap = pid
		if str(p["pos"]) != "GK":
			if int(p["sho"]) > pen_sc:
				pen_sc = int(p["sho"]); best_pen = pid
			if int(p["pas"]) + int(p["sho"]) > fk_sc:
				fk_sc = int(p["pas"]) + int(p["sho"]); best_fk = pid
			if int(p["pas"]) > cor_sc:
				cor_sc = int(p["pas"]); best_cor = pid
	tactics["captain_id"] = best_cap
	tactics["penalty_id"] = best_pen
	tactics["freekick_id"] = best_fk
	tactics["corner_id"] = best_cor


## Auto-Pick Button 1: Keeps current formation and picks the best 11 + 9 subs
func auto_pick_best_11_current_formation(notify: bool = true) -> void:
	var form_name: String = str(tactics.get("formation", "4-2-3-1"))
	var result := _solve_best_11_for_formation(form_name)
	starting_11 = result["starting_11"]
	subs = result["subs"]
	reserves = result["reserves"]
	_assign_default_set_pieces()
	if notify:
		ThemeManager.show_toast("%s dizilişinde En İyi 11 seçildi (Güç: %.1f)" % [form_name, result["avg_ovr"]], "success")
	state_changed.emit()


## Auto-Pick Button 2: Tests all 8 formations and picks the highest-strength formation + best 11
func auto_pick_best_tactic_and_11(notify: bool = true) -> void:
	var best_form := "4-2-3-1"
	var best_score := -1.0
	var best_res: Dictionary = {}
	for fname in DataGenerator.FORMATIONS.keys():
		var res := _solve_best_11_for_formation(str(fname))
		if float(res["total_score"]) > best_score:
			best_score = float(res["total_score"])
			best_form = str(fname)
			best_res = res
	tactics["formation"] = best_form
	starting_11 = best_res["starting_11"]
	subs = best_res["subs"]
	reserves = best_res["reserves"]
	_assign_default_set_pieces()
	if notify:
		ThemeManager.show_toast("En İyi Taktik: %s (İlk 11 Gücü: %.1f ⭐)" % [best_form, best_res["avg_ovr"]], "success")
	state_changed.emit()


func _solve_best_11_for_formation(form_name: String) -> Dictionary:
	var club: Dictionary = clubs.get(player_club_id, {})
	var all_ids: Array = club.get("squad", []).duplicate()
	var slots: Array = DataGenerator.FORMATIONS.get(form_name, DataGenerator.FORMATIONS["4-2-3-1"])
	var available: Array = []
	var injured: Array = []
	for pid in all_ids:
		if not players.has(pid):
			continue
		if int(players[pid].get("injured_weeks", 0)) > 0:
			injured.append(pid)
		else:
			available.append(pid)

	var picked: Array = []
	picked.resize(11)
	var used: Dictionary = {}
	var total_score := 0.0

	# Pass 1: GK first so GK never sits on bench
	for s_idx in range(slots.size()):
		var role: String = str(slots[s_idx]["role"])
		var best_pid := ""
		var best_val := -999.0
		for pid in available:
			if used.has(pid):
				continue
			var p: Dictionary = players[pid]
			var val := DataGenerator.effective_ovr_for_role(p, role)
			if role == "GK" and str(p["pos"]) == "GK":
				val += 30.0
			elif role != "GK" and str(p["pos"]) == "GK":
				val -= 45.0
			if val > best_val:
				best_val = val
				best_pid = pid
		if best_pid.is_empty() and not injured.is_empty():
			for pid in injured:
				if not used.has(pid):
					best_pid = pid
					best_val = 40.0
					break
		if not best_pid.is_empty():
			picked[s_idx] = best_pid
			used[best_pid] = true
			total_score += DataGenerator.effective_ovr_for_role(players[best_pid], role)

	# Remaining healthy players sorted by OVR into subs (max 9), then reserves
	var rem: Array = []
	for pid in available:
		if not used.has(pid):
			rem.append(pid)
	rem.sort_custom(func(a: String, b: String) -> bool: return int(players[a]["ovr"]) > int(players[b]["ovr"]))
	for pid in injured:
		if not used.has(pid):
			rem.append(pid)

	var out_subs: Array = []
	var out_res: Array = []
	for i in range(rem.size()):
		if i < 9:
			out_subs.append(rem[i])
		else:
			out_res.append(rem[i])

	return {
		"starting_11": picked,
		"subs": out_subs,
		"reserves": out_res,
		"total_score": total_score,
		"avg_ovr": total_score / 11.0,
	}


func swap_squad_players(pid_a: String, pid_b: String) -> void:
	if pid_a == pid_b or pid_a.is_empty() or pid_b.is_empty():
		return
	var loc_a := _find_player_slot(pid_a)
	var loc_b := _find_player_slot(pid_b)
	if loc_a["list"] == "" or loc_b["list"] == "":
		return
	_set_slot_player(loc_a["list"], int(loc_a["idx"]), pid_b)
	_set_slot_player(loc_b["list"], int(loc_b["idx"]), pid_a)
	state_changed.emit()


func _find_player_slot(pid: String) -> Dictionary:
	var idx := starting_11.find(pid)
	if idx >= 0:
		return {"list": "s11", "idx": idx}
	idx = subs.find(pid)
	if idx >= 0:
		return {"list": "sub", "idx": idx}
	idx = reserves.find(pid)
	if idx >= 0:
		return {"list": "res", "idx": idx}
	return {"list": "", "idx": -1}


func _set_slot_player(list_name: String, idx: int, pid: String) -> void:
	if list_name == "s11" and idx < starting_11.size():
		starting_11[idx] = pid
	elif list_name == "sub" and idx < subs.size():
		subs[idx] = pid
	elif list_name == "res" and idx < reserves.size():
		reserves[idx] = pid


func get_player_club() -> Dictionary:
	return clubs.get(player_club_id, {})


func get_league_by_id(lid: String) -> Dictionary:
	for lg in leagues:
		if str(lg["id"]) == lid:
			return lg
	return {}


func _init_season_competitions() -> void:
	standings.clear()
	fixtures.clear()
	max_weeks = 34

	for lg in leagues:
		var lid: String = str(lg["id"])
		var cids: Array = lg["club_ids"].duplicate()
		var rows: Array = []
		for cid in cids:
			rows.append({"club_id": cid, "p": 0, "w": 0, "d": 0, "l": 0, "gf": 0, "ga": 0, "pts": 0})
		standings[lid] = rows

		# Generate round-robin fixtures (home & away)
		var rounds := _build_round_robin(cids)
		fixtures[lid] = rounds
		if lid == str(get_player_club().get("league_id", "tr_1")):
			max_weeks = rounds.size()

	_init_cups()


func _build_round_robin(cids: Array) -> Array:
	var list: Array = cids.duplicate()
	if list.size() % 2 == 1:
		list.append("BYE")
	var n := list.size()
	var half := n / 2
	var first_half: Array = []
	var rot: Array = list.slice(1)
	for r in range(n - 1):
		var matches: Array = []
		var top: Array = [list[0]] + rot.slice(0, half - 1)
		var bot: Array = rot.slice(half - 1)
		bot.reverse()
		for i in range(half):
			var h: String = str(top[i])
			var a: String = str(bot[i])
			if h != "BYE" and a != "BYE":
				if r % 2 == 1 and i == 0:
					matches.append({"home": a, "away": h, "hg": -1, "ag": -1, "played": false})
				else:
					matches.append({"home": h, "away": a, "hg": -1, "ag": -1, "played": false})
		first_half.append(matches)
		var last_v: Variant = rot.pop_back()
		rot.push_front(last_v)

	var all_rounds: Array = first_half.duplicate(true)
	for r_matches in first_half:
		var rev: Array = []
		for m in r_matches:
			rev.append({"home": m["away"], "away": m["home"], "hg": -1, "ag": -1, "played": false})
		all_rounds.append(rev)
	return all_rounds


func _init_cups() -> void:
	cup_rounds.clear()
	euro_rounds.clear()
	var pclub: Dictionary = get_player_club()
	var country: String = str(pclub.get("country", "TR"))

	# National Cup: 16 teams from same country including player club
	var pool: Array = [player_club_id]
	for cid in clubs.keys():
		if cid != player_club_id and str(clubs[cid]["country"]) == country:
			pool.append(cid)
			if pool.size() >= 16:
				break
	pool.shuffle()
	var r16: Array = []
	for i in range(0, mini(16, pool.size() - 1), 2):
		r16.append({"home": pool[i], "away": pool[i + 1], "hg": -1, "ag": -1, "played": false, "pen": ""})
	cup_rounds.append({"name": "Ulusal Kupa Son 16", "week": 8, "matches": r16})

	# European Cup: 8 elite clubs (include player if tier 1)
	var epool: Array = []
	if int(pclub.get("tier", 1)) == 1:
		epool.append(player_club_id)
	for cid in clubs.keys():
		if cid != player_club_id and int(clubs[cid]["rep"]) >= 82:
			epool.append(cid)
			if epool.size() >= 8:
				break
	epool.shuffle()
	var qf: Array = []
	for i in range(0, mini(8, epool.size() - 1), 2):
		qf.append({"home": epool[i], "away": epool[i + 1], "hg": -1, "ag": -1, "played": false, "pen": ""})
	euro_rounds.append({"name": "Avrupa Kupası Çeyrek Final", "week": 14, "matches": qf})


func get_next_player_fixture() -> Dictionary:
	# Check National Cup first on cup weeks
	for cr in cup_rounds:
		if int(cr["week"]) == week:
			for m in cr["matches"]:
				if not bool(m["played"]) and (str(m["home"]) == player_club_id or str(m["away"]) == player_club_id):
					return {"type": "CUP", "comp": str(cr["name"]), "home": m["home"], "away": m["away"], "knockout": true, "ref": m}
	# Check European Cup
	for er in euro_rounds:
		if int(er["week"]) == week:
			for m in er["matches"]:
				if not bool(m["played"]) and (str(m["home"]) == player_club_id or str(m["away"]) == player_club_id):
					return {"type": "EURO", "comp": str(er["name"]), "home": m["home"], "away": m["away"], "knockout": true, "ref": m}

	# League fixture
	var lid: String = str(get_player_club().get("league_id", "tr_1"))
	var rounds: Array = fixtures.get(lid, [])
	var r_idx := week - 1
	if r_idx >= 0 and r_idx < rounds.size():
		for m in rounds[r_idx]:
			if str(m["home"]) == player_club_id or str(m["away"]) == player_club_id:
				var lg := get_league_by_id(lid)
				return {"type": "LEAGUE", "comp": str(lg.get("name", "Lig")), "league_id": lid, "home": m["home"], "away": m["away"], "knockout": false, "ref": m}
	return {}


func prepare_next_match() -> bool:
	var fx := get_next_player_fixture()
	if fx.is_empty():
		return false
	pending_match = fx
	return true


func complete_player_match(result: Dictionary) -> void:
	# Apply player match result, simulate rest of the world for this week, advance week
	var fx: Dictionary = pending_match
	if fx.is_empty():
		return
	var ref_m: Dictionary = fx["ref"]
	var hg: int = int(result.get("home_goals", 0))
	var ag: int = int(result.get("away_goals", 0))
	ref_m["hg"] = hg
	ref_m["ag"] = ag
	ref_m["played"] = true
	if result.has("pen_text"):
		ref_m["pen"] = str(result["pen_text"])

	if fx["type"] == "LEAGUE":
		_apply_result_to_standings(str(fx["league_id"]), str(fx["home"]), str(fx["away"]), hg, ag)
	elif fx["type"] == "CUP":
		_advance_cup_bracket(cup_rounds, "Ulusal Kupa")
	elif fx["type"] == "EURO":
		_advance_cup_bracket(euro_rounds, "Avrupa Kupası")

	# Update player fitness & stats from match
	var p_stats: Dictionary = result.get("player_stats", {})
	for pid in p_stats.keys():
		if players.has(pid):
			var p: Dictionary = players[pid]
			var st: Dictionary = p_stats[pid]
			p["fitness"] = clampf(float(st.get("fitness", 72.0)), 35.0, 100.0)
			p["goals"] = int(p["goals"]) + int(st.get("goals", 0))
			p["assists"] = int(p["assists"]) + int(st.get("assists", 0))
			p["apps"] = int(p["apps"]) + 1
			p["yellow"] = int(p["yellow"]) + int(st.get("yellow", 0))

	# Simulate all other matches in this week
	_simulate_ai_week(fx["type"] == "LEAGUE")

	# Board confidence & fan satisfaction
	var is_home := str(fx["home"]) == player_club_id
	var my_g := hg if is_home else ag
	var opp_g := ag if is_home else hg
	if my_g > opp_g:
		board_confidence = clampi(board_confidence + 3, 0, 100)
		fan_satisfaction = clampi(fan_satisfaction + 4, 0, 100)
	elif my_g == opp_g:
		board_confidence = clampi(board_confidence + 0, 0, 100)
		fan_satisfaction = clampi(fan_satisfaction + 1, 0, 100)
	else:
		board_confidence = clampi(board_confidence - 4, 0, 100)
		fan_satisfaction = clampi(fan_satisfaction - 5, 0, 100)

	# Weekly finances, recovery, youth growth, realistic injuries
	_process_weekly_tick()

	last_match_summary = result
	var opp_id: String = str(fx["away"]) if is_home else str(fx["home"])
	var opp_name: String = str(clubs.get(opp_id, {}).get("name", "Rakip"))
	_create_press_conference("%s Maçı Sonrası (%d-%d)" % [opp_name, my_g, opp_g])

	if fx["type"] == "LEAGUE":
		week += 1
		if week > max_weeks:
			_conclude_season()

	pending_match.clear()
	save_to_slot(1, "Kariyer - %s (S%d H%d)" % [get_player_club().get("short", "ZPH"), season, week])
	state_changed.emit()


func _simulate_ai_week(include_league: bool) -> void:
	if include_league:
		var r_idx := week - 1
		for lg in leagues:
			var lid: String = str(lg["id"])
			var rounds: Array = fixtures.get(lid, [])
			if r_idx < 0 or r_idx >= rounds.size():
				continue
			for m in rounds[r_idx]:
				if bool(m["played"]):
					continue
				var h_rep := int(clubs[m["home"]].get("rep", 68))
				var a_rep := int(clubs[m["away"]].get("rep", 68))
				var res := _quick_sim_score(h_rep + 3, a_rep)
				m["hg"] = res[0]
				m["ag"] = res[1]
				m["played"] = true
				_apply_result_to_standings(lid, str(m["home"]), str(m["away"]), res[0], res[1])
				_assign_ai_scorers(str(m["home"]), res[0])
				_assign_ai_scorers(str(m["away"]), res[1])


func _quick_sim_score(h_str: int, a_str: int) -> Array:
	var diff := float(h_str - a_str) * 0.045
	var h_xg := clampf(1.35 + diff, 0.35, 3.2)
	var a_xg := clampf(1.05 - diff, 0.25, 2.8)
	var hg := 0
	var ag := 0
	for _i in range(6):
		if randf() < h_xg / 6.0:
			hg += 1
		if randf() < a_xg / 6.0:
			ag += 1
	return [hg, ag]


func _assign_ai_scorers(cid: String, goals: int) -> void:
	if goals <= 0 or not clubs.has(cid):
		return
	var sq: Array = clubs[cid]["squad"]
	var attackers: Array = []
	for pid in sq:
		if players.has(pid) and str(players[pid]["pos"]) in ["ST", "LW", "RW", "CAM", "CM"]:
			attackers.append(pid)
	if attackers.is_empty():
		return
	for _g in range(goals):
		var scorer: String = str(attackers[randi() % attackers.size()])
		players[scorer]["goals"] = int(players[scorer]["goals"]) + 1
		players[scorer]["apps"] = int(players[scorer]["apps"]) + 1


func _apply_result_to_standings(lid: String, home: String, away: String, hg: int, ag: int) -> void:
	var rows: Array = standings.get(lid, [])
	for r in rows:
		if str(r["club_id"]) == home:
			r["p"] = int(r["p"]) + 1
			r["gf"] = int(r["gf"]) + hg
			r["ga"] = int(r["ga"]) + ag
			if hg > ag:
				r["w"] = int(r["w"]) + 1; r["pts"] = int(r["pts"]) + 3
			elif hg == ag:
				r["d"] = int(r["d"]) + 1; r["pts"] = int(r["pts"]) + 1
			else:
				r["l"] = int(r["l"]) + 1
		elif str(r["club_id"]) == away:
			r["p"] = int(r["p"]) + 1
			r["gf"] = int(r["gf"]) + ag
			r["ga"] = int(r["ga"]) + hg
			if ag > hg:
				r["w"] = int(r["w"]) + 1; r["pts"] = int(r["pts"]) + 3
			elif hg == ag:
				r["d"] = int(r["d"]) + 1; r["pts"] = int(r["pts"]) + 1
			else:
				r["l"] = int(r["l"]) + 1
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["pts"]) != int(b["pts"]):
			return int(a["pts"]) > int(b["pts"])
		var gd_a := int(a["gf"]) - int(a["ga"])
		var gd_b := int(b["gf"]) - int(b["ga"])
		if gd_a != gd_b:
			return gd_a > gd_b
		return int(a["gf"]) > int(b["gf"])
	)


func _advance_cup_bracket(rounds_arr: Array, cup_title: String) -> void:
	if rounds_arr.is_empty():
		return
	var cur: Dictionary = rounds_arr[rounds_arr.size() - 1]
	var winners: Array = []
	for m in cur["matches"]:
		if not bool(m["played"]):
			var r := _quick_sim_score(int(clubs[m["home"]].get("rep", 70)), int(clubs[m["away"]].get("rep", 70)))
			m["hg"] = r[0]; m["ag"] = r[1]; m["played"] = true
			if r[0] == r[1]:
				m["pen"] = "5-4 Pen" if randf() < 0.5 else "3-4 Pen"
		var h_won := int(m["hg"]) > int(m["ag"])
		if int(m["hg"]) == int(m["ag"]):
			h_won = str(m.get("pen", "")).begins_with("5") or str(m.get("pen", "")).begins_with("4")
		winners.append(m["home"] if h_won else m["away"])

	if winners.size() == 1:
		var champ_id: String = str(winners[0])
		if champ_id == player_club_id:
			trophy_room.append({"season": season, "title": cup_title, "club": str(clubs[champ_id]["name"])})
			add_inbox("🏆 %s ŞAMPİYONU!" % cup_title, "Büyük zafer! %s, %s kupasını müzesine götürdü!" % [clubs[champ_id]["name"], cup_title], "Kupa")
			board_confidence = clampi(board_confidence + 15, 0, 100)
		return

	var next_matches: Array = []
	for i in range(0, winners.size() - 1, 2):
		next_matches.append({"home": winners[i], "away": winners[i + 1], "hg": -1, "ag": -1, "played": false, "pen": ""})
	var stage := "Final" if next_matches.size() == 1 else ("Yarı Final" if next_matches.size() == 2 else "Çeyrek Final")
	rounds_arr.append({"name": "%s %s" % [cup_title, stage], "week": week + 4, "matches": next_matches})


func _process_weekly_tick() -> void:
	var club: Dictionary = get_player_club()
	if club.is_empty():
		return

	# Finances
	finances["wage_weekly"] = _calc_total_wages(player_club_id)
	var net := int(finances["sponsor_weekly"]) + int(finances["ticket_weekly"]) + int(finances["merch_weekly"]) - int(finances["wage_weekly"])
	club["budget"] = int(club["budget"]) + net

	# Recovery, Youth Development, and Realistic Low-Frequency Injuries
	var sq: Array = club["squad"]
	var active_injuries := 0
	for pid in sq:
		var p: Dictionary = players[pid]
		# Sunday rest + weekly recovery
		var rec := 24.0 if training_intensity == 0 else (18.0 if training_intensity == 1 else 13.0)
		p["fitness"] = minf(100.0, float(p["fitness"]) + rec)

		# 17-21yo youth growth from playing & training
		if int(p["age"]) <= 21 and int(p["ovr"]) < int(p["pot"]):
			var train_lvl := int(club["facilities"]["training"])
			var chance := 0.08 + train_lvl * 0.03 + training_intensity * 0.03
			if randf() < chance:
				p["ovr"] = int(p["ovr"]) + 1
				p["value"] = DataGenerator._calc_market_value(int(p["ovr"]), int(p["pot"]), int(p["age"]), int(club["tier"]), int(club["rep"]))

		# Injury rehab progression
		if int(p["injured_weeks"]) > 0:
			active_injuries += 1
			var step := 1
			if rehab_mode == "HEAVY":
				if randf() < 0.35:
					step = 2 # 35% faster recovery
				if randf() < 0.18:
					p["injured_weeks"] = int(p["injured_weeks"]) + 2
					add_inbox("Sakatlık Nüksetti: %s" % p["name"], "Riskli ağır rehabilitasyon programı nedeniyle %s oyuncusunun sakatlığı 2 hafta uzadı." % p["name"], "Sağlık")
					continue
			p["injured_weeks"] = maxi(0, int(p["injured_weeks"]) - step)
			if int(p["injured_weeks"]) == 0:
				p["injury_type"] = ""
				add_inbox("İyileşti: %s" % p["name"], "%s tamamen iyileşti ve kadroya döndü." % p["name"], "Sağlık")

	# Realistic low-frequency injury (avg 1 per 3-4 matches, max 2-3 simultaneously)
	matches_since_injury += 1
	if active_injuries < 3 and matches_since_injury >= 3:
		var inj_chance := 0.22 + (0.10 if training_intensity == 2 else 0.0)
		if randf() < inj_chance and starting_11.size() > 0:
			var victim_id: String = str(starting_11[randi() % starting_11.size()])
			if players.has(victim_id) and int(players[victim_id]["injured_weeks"]) == 0:
				var types := ["Arka Adale Gerilmesi", "Ayak Bileği Burkulması", "Kasık Zorlanması", "Diz Ödemi"]
				var wks := randi_range(1, 3)
				players[victim_id]["injured_weeks"] = wks
				players[victim_id]["injury_type"] = types[randi() % types.size()]
				matches_since_injury = 0
				add_inbox("Sağlık Raporu: %s" % players[victim_id]["name"],
					"%s (%s) yaklaşık %d hafta sahalardan uzak kalacak." % [players[victim_id]["name"], players[victim_id]["injury_type"], wks], "Sağlık")

	# Monthly awards every 4 weeks
	if week % 4 == 0:
		var best_p := _get_club_top_player(player_club_id)
		add_inbox("Ayın Ödülleri (Hafta %d)" % week,
			"Ayın Menajeri adayları açıklandı! Kulübünüzde bu ayın öne çıkan ismi: %s (OVR %d, %d Gol)." % [best_p.get("name", "-"), int(best_p.get("ovr", 70)), int(best_p.get("goals", 0))],
			"Ödül")

	# Firing check
	if board_confidence <= 15 and not fired:
		fired = true
		_generate_job_offers()
		add_inbox("Yönetim Kurulu Kararı: Sözleşme Feshi",
			"Son dönemdeki sonuçlar nedeniyle yönetim görevine son verdi. Menajer & Yönetim sekmesinden yeni kulüp tekliflerini değerlendirebilirsin.",
			"Yönetim")


func _get_club_top_player(cid: String) -> Dictionary:
	var best: Dictionary = {}
	var best_sc := -1
	for pid in clubs.get(cid, {}).get("squad", []):
		if players.has(pid):
			var p: Dictionary = players[pid]
			var sc := int(p["goals"]) * 5 + int(p["ovr"])
			if sc > best_sc:
				best_sc = sc
				best = p
	return best


func _generate_job_offers() -> void:
	job_offers.clear()
	var cids := clubs.keys()
	cids.shuffle()
	for cid in cids:
		if str(cid) != player_club_id:
			job_offers.append(str(cid))
			if job_offers.size() >= 3:
				break


func accept_job_offer(new_cid: String) -> void:
	if not clubs.has(new_cid):
		return
	player_club_id = new_cid
	fired = false
	board_confidence = 75
	fan_satisfaction = 72
	_init_club_finances(clubs[new_cid])
	_init_squad_slots(clubs[new_cid])
	auto_pick_best_tactic_and_11(false)
	add_inbox("Yeni Görev: %s" % clubs[new_cid]["name"], "Yeni kulübünde başarılar dileriz!", "Yönetim")
	ThemeManager.show_toast("%s kulübü ile anlaşıldı!" % clubs[new_cid]["name"], "success")
	state_changed.emit()


func _conclude_season() -> void:
	# Check champion & apply promotion/relegation for TR (4 tiers) & EN (2 tiers)
	var pclub: Dictionary = get_player_club()
	var plid: String = str(pclub["league_id"])
	var p_rows: Array = standings.get(plid, [])
	if p_rows.size() > 0 and str(p_rows[0]["club_id"]) == player_club_id:
		var lg_name := str(get_league_by_id(plid).get("name", "Lig"))
		trophy_room.append({"season": season, "title": "%s Şampiyonluğu" % lg_name, "club": str(pclub["name"])})
		add_inbox("🏆 %s ŞAMPİYONUSUNUZ!" % lg_name, "Muhteşem bir sezon! %s kupayı kaldırdı!" % pclub["name"], "Kupa")

	# Automatic Promotion / Relegation / Play-Off swaps
	_apply_pyramid_promo_releg("tr_1", "tr_2", 3)
	_apply_pyramid_promo_releg("tr_2", "tr_3w", 2)
	_apply_pyramid_promo_releg("tr_3w", "tr_4a", 2)
	_apply_pyramid_promo_releg("tr_3r", "tr_4b", 2)
	_apply_pyramid_promo_releg("en_1", "en_2", 3)

	# Age players + seasonal regen wonderkids
	for pid in players.keys():
		var p: Dictionary = players[pid]
		p["age"] = int(p["age"]) + 1
		p["goals"] = 0
		p["assists"] = 0
		p["apps"] = 0
		p["yellow"] = 0
		p["red"] = 0
		p["fitness"] = 100.0
		p["contract"] = maxi(1, int(p["contract"]) - 1)

	season += 1
	week = 1
	_generate_youth_intake(3)
	_init_season_competitions()
	add_inbox("Yeni Sezon Başlıyor: Sezon %d" % season, "Yükselme/düşme ve Play-Off sonuçları uygulandı, yeni altyapı regen yetenekleri akademiye katıldı!", "Yönetim")


func _apply_pyramid_promo_releg(upper_id: String, lower_id: String, count: int) -> void:
	var up_lg := get_league_by_id(upper_id)
	var lo_lg := get_league_by_id(lower_id)
	if up_lg.is_empty() or lo_lg.is_empty():
		return
	var up_rows: Array = standings.get(upper_id, [])
	var lo_rows: Array = standings.get(lower_id, [])
	if up_rows.size() < count or lo_rows.size() < count + 2:
		return

	# Top (count-1) automatic + 1 Play-Off winner from ranks count..count+2
	var promoted: Array = []
	for i in range(count - 1):
		promoted.append(str(lo_rows[i]["club_id"]))
	var playoff_idx := randi_range(count - 1, mini(lo_rows.size() - 1, count + 2))
	promoted.append(str(lo_rows[playoff_idx]["club_id"]))

	var relegated: Array = []
	for i in range(count):
		relegated.append(str(up_rows[up_rows.size() - 1 - i]["club_id"]))

	for cid in relegated:
		up_lg["club_ids"].erase(cid)
		lo_lg["club_ids"].append(cid)
		clubs[cid]["league_id"] = lower_id
		clubs[cid]["tier"] = int(lo_lg["tier"])
	for cid in promoted:
		lo_lg["club_ids"].erase(cid)
		up_lg["club_ids"].append(cid)
		clubs[cid]["league_id"] = upper_id
		clubs[cid]["tier"] = int(up_lg["tier"])


func _generate_youth_intake(count: int) -> void:
	var club: Dictionary = get_player_club()
	var y_lvl := int(club.get("facilities", {}).get("youth", 2))
	var rep := int(club.get("rep", 70))
	var country := str(club.get("country", "TR"))
	var tier := int(club.get("tier", 1))
	for _i in range(count):
		regen_counter += 1
		youth_academy.append(DataGenerator.generate_regen_wonderkid(player_club_id, rep, y_lvl, regen_counter, license_mode, country, tier))


func promote_youth_player(idx: int) -> void:
	if idx < 0 or idx >= youth_academy.size():
		return
	var p: Dictionary = youth_academy[idx]
	youth_academy.remove_at(idx)
	players[p["id"]] = p
	clubs[player_club_id]["squad"].append(p["id"])
	reserves.append(p["id"])
	ThemeManager.show_toast("%s (OVR %d / POT %d) A Takıma yükseltildi!" % [p["name"], int(p["ovr"]), int(p["pot"])], "success")
	AudioManager.play_sfx("save_chime")
	state_changed.emit()


func upgrade_facility(fac_key: String) -> void:
	var club: Dictionary = get_player_club()
	var fac: Dictionary = club["facilities"]
	var cur := int(fac.get(fac_key, 1))
	if cur >= 5:
		ThemeManager.show_toast("Bu tesis zaten maksimum seviyede (Seviye 5)!", "warn")
		return
	var cost := cur * 1800000
	if int(club["budget"]) < cost:
		ThemeManager.show_toast("Yetersiz bütçe! Gereken: %s" % ThemeManager.format_money(cost), "error")
		return
	club["budget"] = int(club["budget"]) - cost
	fac[fac_key] = cur + 1
	if fac_key == "stadium":
		club["capacity"] = int(club["capacity"]) + 4500
	_init_club_finances(club)
	ThemeManager.show_toast("Tesis Seviye %d'e yükseltildi!" % (cur + 1), "success")
	AudioManager.play_sfx("save_chime")
	state_changed.emit()


## Transfer Market: strictly NEVER lists own club's active players!
func get_transfer_market_players(search_text: String = "", pos_filter: String = "HEPSİ", free_only: bool = false, max_count: int = 45) -> Array:
	var out: Array = []
	var q := search_text.strip_edges().to_lower()
	for pid in players.keys():
		var p: Dictionary = players[pid]
		if str(p["club_id"]) == player_club_id:
			continue # Own active players NEVER listed
		if pos_filter != "HEPSİ" and str(p["pos"]) != pos_filter:
			continue
		var is_free := int(p["contract"]) <= 1 and int(p["ovr"]) <= 77
		if free_only and not is_free:
			continue
		if not q.is_empty():
			var pname := str(p["name"]).to_lower()
			var cname := str(clubs.get(p["club_id"], {}).get("name", "")).to_lower()
			if not pname.contains(q) and not cname.contains(q):
				continue
		var item: Dictionary = p.duplicate()
		item["ask_price"] = 0 if is_free else int(p["value"])
		item["is_free"] = is_free
		out.append(item)
		if out.size() >= max_count:
			break
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["ovr"]) > int(b["ovr"]))
	return out


func negotiate_transfer(pid: String, offer_amount: int, is_loan: bool = false) -> Dictionary:
	if not players.has(pid):
		return {"ok": false, "msg": "Oyuncu bulunamadı."}
	var p: Dictionary = players[pid]
	if str(p["club_id"]) == player_club_id:
		return {"ok": false, "msg": "Kendi oyuncunuzu transfer edemezsiniz."}
	var club: Dictionary = get_player_club()
	var discount := 0.93 if str(manager["archetype"]) == "Kurt Pazarlık" else 1.0
	var is_free := int(p["contract"]) <= 1 and int(p["ovr"]) <= 77
	var base_ask := 0 if is_free else int(float(p["value"]) * (0.20 if is_loan else 1.08) * discount)

	if offer_amount < base_ask:
		var counter := int(base_ask * 1.06)
		return {"ok": false, "counter": counter, "msg": "Kulüp teklifi reddetti! İnatçı karşı teklif: %s" % ThemeManager.format_money(counter)}

	if int(club["budget"]) < offer_amount:
		return {"ok": false, "msg": "Transfer bütçesi yetersiz!"}

	# Complete transfer
	var old_cid: String = str(p["club_id"])
	if clubs.has(old_cid):
		clubs[old_cid]["squad"].erase(pid)
	p["club_id"] = player_club_id
	p["is_loan"] = is_loan
	p["wage"] = int(float(p["wage"]) * discount)
	p["contract"] = 1 if is_loan else 4
	club["squad"].append(pid)
	reserves.append(pid)
	club["budget"] = int(club["budget"]) - offer_amount
	finances["transfer_net"] = int(finances["transfer_net"]) - offer_amount
	add_inbox("Transfer Tamamlandı: %s" % p["name"],
		"%s (%s, OVR %d) %s bedelle kadromuza katıldı!" % [p["name"], p["pos"], int(p["ovr"]), "Kiralık" if is_loan else ThemeManager.format_money(offer_amount)],
		"Transfer")
	AudioManager.play_sfx("save_chime")
	state_changed.emit()
	return {"ok": true, "msg": "%s transferi başarıyla tamamlandı!" % p["name"]}


func renew_contract(pid: String, new_wage: int, new_years: int, new_clause: int) -> void:
	if not players.has(pid):
		return
	var p: Dictionary = players[pid]
	var discount := 0.93 if str(manager["archetype"]) == "Kurt Pazarlık" else 1.0
	var min_wage := int(float(p["wage"]) * 1.05 * discount)
	if new_wage < min_wage:
		ThemeManager.show_toast("%s maaş teklifini düşük buldu (Min: %s/hf)." % [p["name"], ThemeManager.format_money(min_wage)], "warn")
		return
	p["wage"] = new_wage
	p["contract"] = clampi(new_years, 1, 5)
	p["release_clause"] = new_clause
	p["morale"] = clampi(int(p["morale"]) + 10, 0, 100)
	ThemeManager.show_toast("%s ile %d yıllık yeni sözleşme imzalandı!" % [p["name"], new_years], "success")
	AudioManager.play_sfx("save_chime")
	state_changed.emit()


func toggle_shortlist(pid: String) -> void:
	if shortlist.has(pid):
		shortlist.erase(pid)
		ThemeManager.show_toast("Takip listesinden çıkarıldı.", "info")
	else:
		shortlist.append(pid)
		ThemeManager.show_toast("Takip listesine (⭐) eklendi!", "success")
	state_changed.emit()


func generate_scout_report(pid: String) -> String:
	if not players.has(pid):
		return ""
	var p: Dictionary = players[pid]
	var rep := "🔭 %s (%s, %d yaş) — OVR: %d | Potansiyel: %d | Hız: %d | Şut: %d | Pas: %d | Sav: %d | Değer: %s" % [
		p["name"], p["pos"], int(p["age"]), int(p["ovr"]), int(p["pot"]),
		int(p["pace"]), int(p["sho"]), int(p["pas"]), int(p["def"]), ThemeManager.format_money(int(p["value"]))
	]
	scout_reports[pid] = rep
	ThemeManager.show_toast("Gözlemci raporu hazırlandı!", "info")
	return rep


func add_inbox(title: String, body: String, category: String = "Genel") -> void:
	inbox.push_front({
		"id": randi(),
		"week": week,
		"season": season,
		"title": title,
		"body": body,
		"category": category,
		"read": false,
	})
	if inbox.size() > 40:
		inbox.resize(40)


func _create_press_conference(context_title: String) -> void:
	pending_press_event = {
		"title": "Basın Toplantısı: %s" % context_title,
		"question": "Takımınızın mevcut formu, hakem yönetimi ve şampiyonluk yarışı hakkında basına ne söyleyeceksiniz?",
		"options": [
			{"tone": "DİPLOMATİK", "label": "🤝 [Diplomatik] Sadece kendi oyunumuza odaklanıyoruz, rakiplere saygımız sonsuz. (+Moral, +Yönetim)", "morale": 4, "board": 4, "fans": 3},
			{"tone": "AGRESİF", "label": "🔥 [Agresif] Sahada bizi kimse durduramaz, hakemler de adil olmalı! (+Taraftar, +Moral, -Yönetim)", "morale": 5, "board": -4, "fans": 6},
			{"tone": "REDDET", "label": "🚫 [Reddet] Basın toplantısına katılmayı reddet ve soyunma odasına dön. (-Taraftar, -Yönetim)", "morale": 0, "board": -3, "fans": -4},
		],
	}


func answer_press_conference(opt_idx: int) -> void:
	if pending_press_event.is_empty():
		return
	var opts: Array = pending_press_event.get("options", [])
	if opt_idx < 0 or opt_idx >= opts.size():
		return
	var ch: Dictionary = opts[opt_idx]
	board_confidence = clampi(board_confidence + int(ch["board"]), 0, 100)
	fan_satisfaction = clampi(fan_satisfaction + int(ch["fans"]), 0, 100)
	for pid in starting_11:
		if players.has(pid):
			players[pid]["morale"] = clampi(int(players[pid]["morale"]) + int(ch["morale"]), 0, 100)
	var tone_s := str(ch.get("tone", "BASIN"))
	add_inbox("Basın Açıklaması (%s)" % tone_s, "\"%s\" — Yönetim ve taraftar tepkileri güncellendi." % str(ch["label"]), "Basın")
	pending_press_event.clear()
	ThemeManager.show_toast("Basın toplantısı (%s) tamamlandı!" % tone_s, "success")
	state_changed.emit()


## Save & Load System (5 Slots in PillowfortStorage + native user:// mirror for Android APK + JSON/ZM27:)
func _serialize_compact_save(slot_label: String) -> Dictionary:
	var pclub: Dictionary = get_player_club()
	var my_players: Array = []
	for pid in pclub.get("squad", []):
		if players.has(pid):
			my_players.append(players[pid])
	return {
		"v": 2,
		"label": slot_label,
		"seed": world_seed,
		"license_mode": license_mode,
		"season": season,
		"week": week,
		"player_club_id": player_club_id,
		"selected_leagues": selected_league_ids,
		"manager": manager,
		"board_confidence": board_confidence,
		"fan_satisfaction": fan_satisfaction,
		"tactics": tactics,
		"starting_11": starting_11,
		"subs": subs,
		"reserves": reserves,
		"budget": int(pclub.get("budget", 0)),
		"facilities": pclub.get("facilities", {}),
		"my_players": my_players,
		"youth": youth_academy,
		"trophies": trophy_room,
		"shortlist": shortlist,
		"rehab_mode": rehab_mode,
		"training_intensity": training_intensity,
		"player_league_standings": standings.get(str(pclub.get("league_id", "tr_1")), []),
	}


func save_to_slot(slot_idx: int, label_override: String = "") -> void:
	if not career_active:
		return
	var lbl := label_override if not label_override.is_empty() else "%s - Sezon %d Hafta %d" % [get_player_club().get("name", "Kulüp"), season, week]
	var data := _serialize_compact_save(lbl)
	PillowfortStorage.set_value("zm27_slot_%d" % slot_idx, data)
	# Mirror to user:// on native Android/Desktop builds
	if not OS.has_feature("web"):
		var f := FileAccess.open("user://zm27_slot_%d.json" % slot_idx, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(data))
			f.close()
	ThemeManager.show_toast("Kayıt Yuvası %d kaydedildi!" % slot_idx, "success")
	AudioManager.play_sfx("save_chime")


func get_slot_summary(slot_idx: int) -> Dictionary:
	var res: Dictionary = await PillowfortStorage.get_value("zm27_slot_%d" % slot_idx, null)
	if res.get("ok", false) and res.get("data") is Dictionary:
		return res["data"]
	if not OS.has_feature("web"):
		var path := "user://zm27_slot_%d.json" % slot_idx
		if FileAccess.file_exists(path):
			var raw := FileAccess.get_file_as_string(path)
			var parsed: Variant = JSON.parse_string(raw)
			if parsed is Dictionary:
				return parsed
	return {}


func load_from_slot(slot_idx: int) -> bool:
	var data := await get_slot_summary(slot_idx)
	if data.is_empty():
		return false
	return hydrate_from_save_dict(data)


func hydrate_from_save_dict(data: Dictionary) -> bool:
	if not data.has("player_club_id"):
		return false
	reset_world_for_license_switch()
	world_seed = int(data.get("seed", 272027))
	license_mode = str(data.get("license_mode", license_mode))
	var w := DataGenerator.generate_world(world_seed, license_mode)
	leagues = w["leagues"]
	clubs = w["clubs"]
	players = w["players"]

	career_active = true
	season = int(data.get("season", 1))
	week = int(data.get("week", 1))
	player_club_id = str(data.get("player_club_id", "c_001"))
	selected_league_ids = data.get("selected_leagues", ["tr_1"]).duplicate()
	if data.get("manager") is Dictionary:
		manager = data["manager"].duplicate(true)
	board_confidence = int(data.get("board_confidence", 75))
	fan_satisfaction = int(data.get("fan_satisfaction", 72))
	if data.get("tactics") is Dictionary:
		tactics = data["tactics"].duplicate(true)

	var pclub: Dictionary = get_player_club()
	if not pclub.is_empty():
		pclub["budget"] = int(data.get("budget", pclub["budget"]))
		if data.get("facilities") is Dictionary:
			pclub["facilities"] = data["facilities"].duplicate(true)
		var my_ps: Array = data.get("my_players", [])
		if not my_ps.is_empty():
			var new_sq: Array = []
			for mp in my_ps:
				if mp is Dictionary and mp.has("id"):
					players[str(mp["id"])] = mp.duplicate(true)
					new_sq.append(str(mp["id"]))
			pclub["squad"] = new_sq

	starting_11 = data.get("starting_11", []).duplicate()
	subs = data.get("subs", []).duplicate()
	reserves = data.get("reserves", []).duplicate()
	youth_academy = data.get("youth", []).duplicate(true)
	trophy_room = data.get("trophies", []).duplicate(true)
	shortlist = data.get("shortlist", []).duplicate()
	rehab_mode = str(data.get("rehab_mode", "SAFE"))
	training_intensity = int(data.get("training_intensity", 1))

	_init_club_finances(pclub)
	_init_season_competitions()
	var saved_st: Array = data.get("player_league_standings", [])
	if not saved_st.is_empty() and not pclub.is_empty():
		standings[str(pclub["league_id"])] = saved_st.duplicate(true)

	ThemeManager.show_toast("Kariyer yüklendi: %s (S%d H%d)" % [pclub.get("name", ""), season, week], "success")
	state_changed.emit()
	return true


func export_save_json() -> String:
	if not career_active:
		return "{}"
	return JSON.stringify(_serialize_compact_save("Dışa Aktarım"))


func export_save_zm27_code() -> String:
	var j := export_save_json()
	return "ZM27:" + Marshalls.utf8_to_base64(j)


func import_save_string(raw: String) -> bool:
	var s := raw.strip_edges()
	if s.begins_with("ZM27:"):
		s = Marshalls.base64_to_utf8(s.substr(5))
	var parsed: Variant = JSON.parse_string(s)
	if parsed is Dictionary:
		return hydrate_from_save_dict(parsed)
	ThemeManager.show_toast("Geçersiz kayıt JSON / ZM27 kodu!", "error")
	return false


func import_external_squad_pack(raw_json: String) -> bool:
	var parsed: Variant = JSON.parse_string(raw_json.strip_edges())
	if not (parsed is Dictionary):
		ThemeManager.show_toast("Geçersiz JSON kadro paketi formatı!", "error")
		return false
	var count := 0
	if parsed.has("clubs") and parsed["clubs"] is Dictionary:
		for cid in parsed["clubs"].keys():
			if clubs.has(cid) and parsed["clubs"][cid] is Dictionary:
				for k in parsed["clubs"][cid].keys():
					clubs[cid][k] = parsed["clubs"][cid][k]
				count += 1
	if parsed.has("players") and parsed["players"] is Dictionary:
		for pid in parsed["players"].keys():
			if players.has(pid) and parsed["players"][pid] is Dictionary:
				for k in parsed["players"][pid].keys():
					players[pid][k] = parsed["players"][pid][k]
				count += 1
	ThemeManager.show_toast("Kadro paketi uygulandı (%d kayıt güncellendi)." % count, "success")
	state_changed.emit()
	return true
