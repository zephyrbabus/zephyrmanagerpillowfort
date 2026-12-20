class_name NoDataDB
extends RefCounted

## ZEPHYR MANAGER 27 — 100% Fictional Database Module ("NO_DATA" Mode)
## Strictly isolated from ZEPHYR-FULL. Contains ONLY fictional leagues, clubs,
## stadiums, coaches, and player names. Zero real-world names may exist here.

const LEAGUE_DEFS: Array = [
	{"id": "tr_1", "country": "TR", "tier": 1, "clubs": 20, "rep": 75, "promote_to": "", "relegate_to": "tr_2", "name": "Anadolu Süper Ligi"},
	{"id": "tr_2", "country": "TR", "tier": 2, "clubs": 20, "rep": 64, "promote_to": "tr_1", "relegate_to": "tr_3w", "name": "Anadolu 1. Ligi"},
	{"id": "tr_3w", "country": "TR", "tier": 3, "clubs": 18, "rep": 58, "promote_to": "tr_2", "relegate_to": "tr_4a", "name": "Anadolu 2. Lig Beyaz"},
	{"id": "tr_3r", "country": "TR", "tier": 3, "clubs": 18, "rep": 58, "promote_to": "tr_2", "relegate_to": "tr_4b", "name": "Anadolu 2. Lig Kırmızı"},
	{"id": "tr_4a", "country": "TR", "tier": 4, "clubs": 16, "rep": 52, "promote_to": "tr_3w", "relegate_to": "", "name": "Anadolu 3. Lig 1. Grup"},
	{"id": "tr_4b", "country": "TR", "tier": 4, "clubs": 16, "rep": 52, "promote_to": "tr_3r", "relegate_to": "", "name": "Anadolu 3. Lig 2. Grup"},
	{"id": "tr_4c", "country": "TR", "tier": 4, "clubs": 16, "rep": 52, "promote_to": "tr_3w", "relegate_to": "", "name": "Anadolu 3. Lig 3. Grup"},
	{"id": "en_1", "country": "EN", "tier": 1, "clubs": 20, "rep": 84, "promote_to": "", "relegate_to": "en_2", "name": "Britanya Süper Ligi"},
	{"id": "en_2", "country": "EN", "tier": 2, "clubs": 24, "rep": 72, "promote_to": "en_1", "relegate_to": "", "name": "Britanya 2. Ligi"},
	{"id": "es_1", "country": "ES", "tier": 1, "clubs": 20, "rep": 82, "promote_to": "", "relegate_to": "", "name": "İberya 1. Ligi"},
	{"id": "it_1", "country": "IT", "tier": 1, "clubs": 20, "rep": 81, "promote_to": "", "relegate_to": "", "name": "Akdeniz Serie A"},
	{"id": "de_1", "country": "DE", "tier": 1, "clubs": 18, "rep": 81, "promote_to": "", "relegate_to": "", "name": "Cermen 1. Ligi"},
	{"id": "fr_1", "country": "FR", "tier": 1, "clubs": 18, "rep": 79, "promote_to": "", "relegate_to": "", "name": "Galya 1. Ligi"},
	{"id": "nl_1", "country": "NL", "tier": 1, "clubs": 18, "rep": 74, "promote_to": "", "relegate_to": "", "name": "Kuzey Onur Ligi"},
	{"id": "pt_1", "country": "PT", "tier": 1, "clubs": 18, "rep": 75, "promote_to": "", "relegate_to": "", "name": "Atlantik Süper Ligi"},
	{"id": "be_1", "country": "BE", "tier": 1, "clubs": 16, "rep": 72, "promote_to": "", "relegate_to": "", "name": "Flanders Pro Ligi"},
	{"id": "us_1", "country": "US", "tier": 1, "clubs": 26, "rep": 71, "promote_to": "", "relegate_to": "", "name": "Yeni Dünya Ligi"},
	{"id": "sa_1", "country": "SA", "tier": 1, "clubs": 18, "rep": 74, "promote_to": "", "relegate_to": "", "name": "Çöl Yıldızları Ligi"},
]

# 100% Fictional club prefixes per region (no real club names)
const FICTIONAL_PREFIXES: Dictionary = {
	"TR": [
		"Boğaziçi", "Marmara", "Kızılırmak", "Toros", "Palandöken", "Gediz", "Yeşilırmak", "Seyhan",
		"Ceyhan", "Sakarya Vadisi", "Uludağ", "Erciyes", "Kaçkar", "Kazdağı", "Menderes", "Bozkır",
		"Fırat", "Dicle", "Aras", "Çoruh", "Bakırçay", "Susurluk", "Tuzgölü", "Van Gölü",
		"Haliç", "Körfez", "Yarımada", "Bozca", "Gökçe", "Kapadokya", "Pamukkale", "Truva",
		"Efes", "Bergama", "Likya", "Karya", "Frigya", "Lidya", "Hitit", "Urartu",
		"Kuzeydoğu", "Güneydoğu", "Orta Anadolu", "Batı Kıyı", "Doğu Yayla", "Aksu", "Göksu", "Karasu",
		"Altınova", "Yeşilova", "Akçay", "Kızılçay", "Demirtepe", "Taşköprü", "Güneşli", "Yıldıztepe",
		"Çamlıbel", "Söğütlü", "Pınarbaşı", "Kavaklık", "Boztepe", "Kartaltepe", "Şahinler", "Aslantepe",
		"Gölbaşı", "Dağyolu", "Kırkpınar", "Aladağ", "Bolkar", "Nemrut", "Süphan", "Ağrı Dağı",
		"Ilgaz", "Küre", "Canik", "Amanos", "Nurdağı", "Beydağ", "Spil", "Yamanlar",
		"Kordon", "Hisar", "Kaleiçi", "Surlariçi", "Çınaraltı", "Zeytinli", "Defne", "Lalezar",
		"Sümbül", "Menekşe", "Karanfil", "Papatya", "Nergis", "Gelincik", "Çiğdem", "Yakamoz",
		"Poyraz", "Lodos", "Karayel", "Yıldızel", "İmbat", "Meltem", "Fırtına Vadisi", "Şafak",
		"Tan Yeri", "Ufuk", "Zirve", "Doruk", "Vadi", "Yayla", "Ova", "Kıyı",
		"Liman", "Fenerli", "Rıhtım", "İskele", "Tersane", "Maden", "Çeliktepe", "Bakırtepe",
		"Altınkale", "Gümüşkale", "Demirkale", "Taşkale", "Akkale", "Karakale", "Kızılkale", "Bozkale",
	],
	"EN": [
		"Albion", "Northwind", "Westbrook", "Ironbridge", "Crownhaven", "Thameside", "Highmoor", "Redcliff",
		"Silvervale", "Oakshire", "Stormport", "Kingswell", "Ashford", "Brampton", "Coldwater", "Dunmore",
		"Eastgate", "Fairhaven", "Greenhollow", "Hartfield", "Ivydale", "Kestrel", "Larkspur", "Millstone",
		"Newbridge", "Oldhamstead", "Pinecrest", "Queensbay", "Ravenswood", "Stonehaven", "Thornbury", "Uplands",
		"Valemoor", "Whitecliff", "Yorkshire Vale", "Alderney", "Blackwater", "Cinderford", "Deepdale", "Elmwood",
		"Foxhollow", "Goldcrest", "Hawksmoor", "Inglewood",
	],
	"ES": [
		"Kastilya", "Endülüs", "Aragon", "Navarra", "Galiçya", "Asturya", "Kantabriya", "Solara",
		"Monteverde", "Costablanca", "Río Claro", "Sierra Alta", "Valledor", "Piedra Roja", "Estrella Sur", "Brisa Mar",
		"Alborada", "Mirador", "Cumbres", "Tierra Nueva",
	],
	"IT": [
		"Apenin", "Tiren", "Adriyatik", "Lombardiya", "Toskana", "Piyemonte", "Umbria", "Ligurya",
		"Val d'Oro", "Monte Azzurro", "Costa Chiara", "Fiume Verde", "Rocca Antica", "Stella Mare", "Borgo Nuovo", "Piazza Sole",
		"Campo Alto", "Torre Bianca", "Lago Blu", "Vento Sud",
	],
	"DE": [
		"Ren Vadisi", "Elbe", "Tuna Kuzey", "Kara Orman", "Bavyera Yayla", "Saksonya", "Vestfalya", "Hessen",
		"Nordstern", "Bergkraft", "Waldtal", "Eisenwerk", "Sonnenberg", "Blaufluss", "Greifenstein", "Adlerhorst",
		"Sturmwind", "Felsburg",
	],
	"FR": [
		"Provence", "Normandiya", "Bretanya", "Akitanya", "Burgonya", "Alsas", "Lorraine", "Savoya",
		"Côte d'Or", "Val Bleu", "Montclair", "Rive Gauche", "Soleil Sud", "Étoile Nord", "Château Vert", "Pont Neuf",
		"Mer Libre", "Vent d'Ouest",
	],
	"NL": [
		"Kuzey Kanal", "Yelken", "Lale Vadisi", "Polder", "Zuyder", "Rijnland", "Brabant", "Friesland",
		"Duinrand", "Waterpoort", "Molenstad", "Zilverzee", "Goudkust", "Noordlicht", "Oosthaven", "Westdijk",
		"Groenveld", "Vrijstad",
	],
	"PT": [
		"Lusitanya", "Algarve", "Minho", "Douro", "Tejo", "Alentejo", "Beira", "Azor",
		"Cabo Verde", "Mar Azul", "Sol Poente", "Serra Nova", "Praia Branca", "Farol Alto", "Vila Real", "Porto Claro",
		"Onda Forte", "Estrela Oeste",
	],
	"BE": [
		"Flanders", "Valonya", "Brabant", "Arden", "Scheldt", "Meuse", "Kuzey Liman", "Altın Meydan",
		"Zilverpoort", "Kroonstad", "Bosrand", "Veldster", "Rode Leeuw", "Blauwe Havik", "Nieuwland", "Oudburg",
	],
	"US": [
		"Pacific", "Atlantic", "Cascadia", "Heartland", "Sunbelt", "Great Lakes", "Bayfront", "Skyline",
		"Liberty", "Frontier", "Summit", "Canyon", "Harbor", "Prairie", "Redwood", "Sierra",
		"Evergreen", "Coastal", "Delta", "Keystone", "Empire", "Lone Star", "Blue Ridge", "Sound",
		"Metro Star", "Golden Gate",
	],
	"SA": [
		"Necid", "Hicaz", "Kızıldeniz", "Körfez", "Vaha", "Altın Kum", "Hilal Çölü", "Şahinler",
		"Kervan", "Hurma Vadisi", "Güneş Kalesi", "Yıldız Vaha", "Sıcak Rüzgar", "Ufuk Çölü", "Ak Sancak", "Zümrüt Vaha",
		"Doğu Kalesi", "Batı Sancak",
	],
}

const FICTIONAL_SUFFIXES_TR := ["Kartalları", "Aslanları", "Fırtına", "Yıldızları", "Atletik", "Birlik", "Gücü", "Kuzey"]
const FICTIONAL_SUFFIXES_INTL := ["Yıldızları", "Atletik", "Birlik", "Fırtına", "Kartal", "Kuzey", "Gücü", "SK"]

const STADIUM_SUFFIXES := ["Arena", "Park", "Stadyumu", "Sahası", "Kompleksi", "Meydanı"]

# 100% Fictional player & coach name pools (zero famous real footballer names)
const FICTIONAL_FIRST_TR := [
	"Boran", "Tamer", "Levent", "Kıvanç", "Cemil", "Orhan", "Selim", "Tarık", "Metin", "Koray",
	"Çağrı", "Onur", "Tolga", "Sinan", "Murat", "Serkan", "Volkan", "Alper", "Yalçın", "Erhan",
	"Furkan", "Batu", "Ege", "Kaan", "Doruk", "Alp", "Tuna", "Rüzgar", "Yaman", "Sarp",
	"Cihan", "Harun", "Zafer", "İlker", "Oğuz", "Uğur", "Engin", "Haluk", "Nuri", "Kemal",
]
const FICTIONAL_LAST_TR := [
	"Karahan", "Bozkurt", "Yalçınkaya", "Demirtaş", "Akıncı", "Soylu", "Albayrak", "Öztan", "Gündüz", "Korkut",
	"Sancak", "Atabey", "Kayaalp", "Çolak", "Bayraktar", "Yücel", "Aydoğan", "Ertürk", "Sönmez", "Kıran",
	"Tanyeri", "Bozdağ", "Karaca", "Duman", "Şenel", "Uysal", "Taşkın", "Özcan", "Gürbüz", "Çevik",
	"Durmaz", "Ersoy", "Peker", "Sezer", "Işık", "Başar", "Yılmazer", "Kocaman", "Önal", "Bilgin",
]

const FICTIONAL_FIRST_INTL := [
	"Adrian", "Bram", "Caleb", "Dorian", "Elias", "Fabian", "Gideon", "Henrik", "Iker", "Joris",
	"Kasper", "Lukas", "Matteo", "Nils", "Oskar", "Pascal", "Quentin", "Roman", "Stefan", "Tomas",
	"Ulrich", "Valentin", "Willem", "Xavier", "Yannick", "Zander", "Arthur", "Bastian", "Cedric", "Damien",
	"Emil", "Floris", "Gael", "Hector", "Ivan", "Jonas", "Kieran", "Léon", "Milo", "Nolan",
]
const FICTIONAL_LAST_INTL := [
	"Almeida", "Bergman", "Carvalho", "Delgado", "Eriksen", "Fontaine", "Gerritsen", "Halvorsen", "Ibarra", "Janssen",
	"Keller", "Lindqvist", "Marchetti", "Niemann", "Oliveira", "Pellegrini", "Quintero", "Rousseau", "Sorensen", "Teixeira",
	"Urbano", "Vermeer", "Westergaard", "Ximenez", "Ybarra", "Zimmermann", "Bauer", "Castillo", "De Groot", "Esposito",
	"Ferreira", "Gauthier", "Hofmann", "Kowalski", "Lambert", "Morel", "Navarro", "Peeters", "Richter", "Santoro",
]

const SQUAD_POSITIONS := [
	"GK", "GK",
	"CB", "CB", "CB", "LB", "RB",
	"CDM", "CDM", "CM", "CM", "CAM",
	"LW", "RW", "LM", "RM",
	"ST", "ST",
]

const KIT_PALETTES := [
	[Color("#b91c1c"), Color("#fbbf24")],
	[Color("#1d4ed8"), Color("#facc15")],
	[Color("#111827"), Color("#f8fafc")],
	[Color("#7f1d1d"), Color("#38bdf8")],
	[Color("#15803d"), Color("#ffffff")],
	[Color("#ea580c"), Color("#1e293b")],
	[Color("#6d28d9"), Color("#f8fafc")],
	[Color("#0e7490"), Color("#fef08a")],
	[Color("#be123c"), Color("#ffffff")],
	[Color("#0f172a"), Color("#22d3ee")],
	[Color("#047857"), Color("#fbbf24")],
	[Color("#9a3412"), Color("#fed7aa")],
]


static func get_league_defs() -> Array:
	return LEAGUE_DEFS


static func generate_world(seed_val: int, data_gen: Node) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = maxi(1, abs(seed_val) + 10007)

	var leagues: Array = []
	var clubs: Dictionary = {}
	var players: Dictionary = {}

	var club_counter := 1
	var player_counter := 1
	var tr_offset := 0
	var en_offset := 0

	for l_idx in range(LEAGUE_DEFS.size()):
		var ld: Dictionary = LEAGUE_DEFS[l_idx]
		var league_id: String = str(ld["id"])
		var club_ids: Array = []
		var num_clubs: int = int(ld["clubs"])
		var country: String = str(ld["country"])
		var base_rep: int = int(ld["rep"])
		var tier: int = int(ld["tier"])

		var prefixes: Array = FICTIONAL_PREFIXES.get(country, ["Kuzey"])
		var suf_list: Array = FICTIONAL_SUFFIXES_TR if country == "TR" else FICTIONAL_SUFFIXES_INTL

		for c_idx in range(num_clubs):
			var cid := "c_%03d" % club_counter
			club_counter += 1
			club_ids.append(cid)

			var rank_bonus := 0
			if c_idx == 0:
				rank_bonus = 6
			elif c_idx <= 2:
				rank_bonus = 4
			elif c_idx <= 5:
				rank_bonus = 2
			elif c_idx >= num_clubs - 4:
				rank_bonus = -4
			var max_rep := 90 if tier == 1 else (75 if (tier == 2 and country == "EN") else (68 if tier == 2 else (62 if tier == 3 else 56)))
			var club_rep := clampi(base_rep + rank_bonus + rng.randi_range(-2, 2), 45, max_rep)

			var p_idx_name := c_idx
			if country == "TR":
				p_idx_name = tr_offset % prefixes.size()
				tr_offset += 1
			elif country == "EN":
				p_idx_name = en_offset % prefixes.size()
				en_offset += 1
			else:
				p_idx_name = c_idx % prefixes.size()

			var prefix: String = str(prefixes[p_idx_name])
			var suf: String = str(suf_list[(c_idx + l_idx) % suf_list.size()])
			var club_name := "%s %s" % [prefix, suf]
			var short_code: String = data_gen.make_short_code(club_name)
			var pal: Array = KIT_PALETTES[(club_counter + l_idx * 3) % KIT_PALETTES.size()]

			var stad_suf: String = STADIUM_SUFFIXES[(c_idx + l_idx) % STADIUM_SUFFIXES.size()]
			var stadium_name := "%s %s" % [prefix, stad_suf]
			var stadium_cap := clampi(int(pow(float(club_rep) / 50.0, 3.1) * 8200.0), 3000, 68000)

			var budget: int = data_gen.calc_club_budget(club_rep, tier, rng)
			var wage_budget := int(budget * 0.45)
			var coach_name := _make_fictional_name(country, rng)

			var squad_ids: Array = []
			for p_idx in range(SQUAD_POSITIONS.size()):
				var pid := "p_%05d" % player_counter
				player_counter += 1
				squad_ids.append(pid)
				var pos: String = SQUAD_POSITIONS[p_idx]
				var is_starter := p_idx < 11
				var player := _make_fictional_player(pid, cid, country, pos, club_rep, tier, is_starter, p_idx + 1, rng, data_gen)
				players[pid] = player

			clubs[cid] = {
				"id": cid,
				"league_id": league_id,
				"name": club_name,
				"short": short_code,
				"country": country,
				"rep": club_rep,
				"tier": tier,
				"primary": (pal[0] as Color).to_html(false),
				"secondary": (pal[1] as Color).to_html(false),
				"stadium": stadium_name,
				"capacity": stadium_cap,
				"coach": coach_name,
				"budget": budget,
				"wage_budget": wage_budget,
				"squad": squad_ids,
				"formation": "4-2-3-1",
				"facilities": {
					"stadium": clampi((club_rep - 45) / 10 + 1, 1, 5),
					"training": clampi((club_rep - 48) / 10 + 1, 1, 5),
					"youth": clampi((club_rep - 46) / 10 + 1, 1, 5),
				},
			}

		leagues.append({
			"id": league_id,
			"name": str(ld["name"]),
			"country": country,
			"tier": tier,
			"rep": base_rep,
			"promote_to": str(ld["promote_to"]),
			"relegate_to": str(ld["relegate_to"]),
			"club_ids": club_ids,
		})

	return {
		"seed": seed_val,
		"license_mode": "NO_DATA",
		"leagues": leagues,
		"clubs": clubs,
		"players": players,
		"total_clubs": clubs.size(),
		"total_players": players.size(),
	}


static func _make_fictional_name(country: String, rng: RandomNumberGenerator) -> String:
	var use_tr := (country == "TR" and rng.randi_range(0, 99) < 82) or (country != "TR" and rng.randi_range(0, 99) < 3)
	if use_tr:
		return "%s %s" % [
			FICTIONAL_FIRST_TR[rng.randi_range(0, FICTIONAL_FIRST_TR.size() - 1)],
			FICTIONAL_LAST_TR[rng.randi_range(0, FICTIONAL_LAST_TR.size() - 1)],
		]
	return "%s %s" % [
		FICTIONAL_FIRST_INTL[rng.randi_range(0, FICTIONAL_FIRST_INTL.size() - 1)],
		FICTIONAL_LAST_INTL[rng.randi_range(0, FICTIONAL_LAST_INTL.size() - 1)],
	]


static func _make_fictional_player(
	pid: String, cid: String, country: String, pos: String,
	club_rep: int, tier: int, is_starter: bool, shirt_no: int,
	rng: RandomNumberGenerator, data_gen: Node
) -> Dictionary:
	var pname := _make_fictional_name(country, rng)
	var use_tr := (country == "TR" and rng.randi_range(0, 99) < 80)
	var age := rng.randi_range(17, 34)
	var ovr_delta := rng.randi_range(-3, 3) if is_starter else rng.randi_range(-8, -2)
	var tier_max_ovr := 91 if tier == 1 else (77 if (tier == 2 and club_rep >= 70) else (72 if tier == 2 else (65 if tier == 3 else 60)))
	var ovr := clampi(club_rep + ovr_delta, 45, tier_max_ovr)
	var pot := ovr
	if age <= 21:
		pot = clampi(ovr + rng.randi_range(4, 12), ovr, mini(93, tier_max_ovr + 6))
	elif age <= 24:
		pot = clampi(ovr + rng.randi_range(2, 5), ovr, mini(91, tier_max_ovr + 4))

	return data_gen.build_player_dict(pid, cid, pname, age, pos, ovr, pot, tier, club_rep, shirt_no, "TR" if use_tr else country, rng)


static func generate_regen_wonderkid(cid: String, country: String, club_rep: int, tier: int, youth_level: int, next_id_num: int, data_gen: Node) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = maxi(1, next_id_num * 7919 + club_rep * 31 + 503)
	var positions := ["ST", "CAM", "LW", "RW", "CM", "CDM", "CB", "LB", "RB", "GK"]
	var pos: String = positions[rng.randi_range(0, positions.size() - 1)]
	var age := rng.randi_range(16, 19)
	var tier_max_ovr := 84 if tier == 1 else (72 if tier == 2 else (64 if tier == 3 else 58))
	var ovr := clampi(club_rep - 8 + youth_level * 2 + rng.randi_range(-3, 3), 46, tier_max_ovr)
	var pot := clampi(ovr + rng.randi_range(10, 17) + youth_level * 2, ovr + 6, mini(95, club_rep + 16))
	var pname := _make_fictional_name(country, rng)
	var p: Dictionary = data_gen.build_player_dict("p_reg_%d" % next_id_num, cid, pname, age, pos, ovr, pot, tier, club_rep, rng.randi_range(22, 99), country, rng)
	p["wage"] = maxi(250, int(int(p["value"]) * 0.0012))
	p["contract"] = 4
	p["is_regen"] = true
	return p
