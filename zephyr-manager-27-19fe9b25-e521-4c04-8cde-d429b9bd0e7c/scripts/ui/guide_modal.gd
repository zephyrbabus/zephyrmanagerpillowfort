class_name GuideModal
extends CanvasLayer

## ZEPHYR MANAGER 27 — 7-Category Searchable Game Guide (F Key) & Release Notes Modal

const CATEGORIES: Array = [
	{
		"title": "1. Başlangıç, 18 Lig & Lisans",
		"body": "ZEPHYR MANAGER 27 tamamen çevrimdışı çalışan, 18 lig, 350 kulüp ve 6.300+ oyuncuyu deterministik motorla üreten eksiksiz bir futbol menajerliği simülasyonudur.\n\n• Lisans Sistemi: 'No Data' modunda kurgusal kulüp/lig isimleri; 'ZEPHYR-FULL' lisans koduyla genişletilmiş 18 lig, 350 kulüp, stadyumlar ve gerçekçi piyasa değerleri aktifleşir.\n• Türkiye (4 Kademe) ve İngiltere (2 Kademe) ligleri arasında otomatik yükselme, düşme ve Play-Off uygulanır.\n• Ulusal Kupa ve Avrupa Kupaları eleme maçları berabere biterse Uzatmalar ve Seri Penaltılar oynanır.",
	},
	{
		"title": "2. Menajer Stüdyosu & Karakterler",
		"body": "Kariyer kurulumunda veya Menajer sekmesinde 4 farklı Menajer Karakteri seçebilirsiniz:\n\n• Despot: Soyunma odasında sert disiplin (+%12 reaksiyon).\n• Cesaretlendirici: Genç ve düşük moralli kadrolarda yüksek direnç.\n• Taktik Dehası: Maç önü ve devre arası taktik konuşmalarda +%10 sinerji.\n• Kurt Pazarlık: Tüm transfer bonservis ve maaş görüşmelerinde otomatik -%7 indirim sağlar.",
	},
	{
		"title": "3. 3D/2D Taktik Sahası & Kadro",
		"body": "• Doğru 3D Perspektif: Kamera kendi kalemizin arkasından rakip kaleye bakar. Kaleci en önde (altta), forvetler en ileride (üstte) dizilir.\n• 8 Diziliş: 4-2-3-1, 4-3-3, 4-4-2, 3-5-2 (LWB/RWB), 3-4-3, 4-1-4-1, 5-3-2, 4-2-2-2.\n• Mevki Uyum Halkası: Yeşil (Doğal Mevki), Sarı (Yan Mevki), Kırmızı '!' (Mevki Dışı).\n• İki Otomatik Seçim: 'Mevcut Dizilişte En İyi 11' dizilişi korur; 'En İyi Taktik & 11 (⭐)' kadronuza en yüksek gücü veren dizilişi bulur.\n• Dokunmatik Seç & Yerleştir: Bir oyuncuya dokunup diğerine dokunarak İlk 11, 9 Yedek ve Kadro Dışı arası anında yer değiştirin.",
	},
	{
		"title": "4. Canlı 3D/2D Maç Motoru (60 FPS Fizik)",
		"body": "• 3D Top Fiziği (Ball.gd): 3D hız vektörü, yer çekimi, çim sürtünmesi, şutlarda Magnus falso (kavis), direk/üst direkten sekme ve yalnızca gol olduğunda dalgalanan kale ağı shader'ı.\n• 22 Oyuncu Steering AI (PlayerAI.gd): Dinamik çapa bölgeleri (top bizdeyken genişle ve hücuma çık, rakipteyken kompakt daral ve pres yap). Son üçüncü bölgede forvet ve kanatlar anlamsız geri pas yapmaz: (1) Şut, (2) Dripling, (3) Ara Pas.\n• Kaleci Uçuş Mekaniği: Şutun yön ve yüksekliğini hesaplayarak sağ/sol uçuş (dive) animasyonuyla kurtarış veya kornere çelme. 35m+ ve santradan asla gol yenmez.\n• Santra & Kurallar: 1' ve 45' santralarında 22 oyuncu kendi yarı sahasına sıfırlanır. Ofsayt, faul, sarı/kırmızı kart, korner, penaltı (kupalarda Uzatma + Seri Penaltı).\n• Kameralar & Ses: 3D Yayın, Taktik, Kale Arkası, Drone kameraları + anlık 2D Taktik Radar (2D'de 3D kamera tuşları gizlenir) ve gollerde yükselen tribün sesi (sessize alma tuşlu).",
	},
	{
		"title": "5. Transfer, FFP & Sözleşmeler",
		"body": "• Kendi aktif oyuncularınız transfer marketinde asla listelenmez.\n• Serbest (€0) ve Kiralık filtreleri, inatçı karşı teklifler, Kurt Pazarlık (-%7), Takip Listesi (⭐) ve Gözlemci Raporu (🔭) ile akıllı transfer yapın.\n• Kadro sekmesinden mevcut oyuncularınızla maaş, süre ve serbest kalma bedeli içeren yeni sözleşmeler imzalayabilirsiniz.",
	},
	{
		"title": "6. Altyapı, Tesisler & Sağlık",
		"body": "• Altyapı Akademisi: 17-21 yaş gençler idman ve maçla gelişir; her sezon yeni regen wonderkid gençler çıkar.\n• Tesisler: Stadyum, Antrenman ve Altyapı seviyelerini (1-5) yükselterek gelir ve gelişimi artırın.\n• Sağlık: Gerçekçi düşük sıklıkta futbol sakatlıkları. Güvenli Rehabilitasyon (%0 nüksetme) veya Riskli Ağır Antrenman (%35 hızlı, ~%18 nüksetme) seçebilirsiniz.",
	},
	{
		"title": "7. Kayıt Yuvaları, Yedek & Sürüm Notları",
		"body": "• 5 Kayıt Yuvası + Otomatik Kayıt: Tüm ilerlemeniz çevrimdışı kalıcı depolamaya (ve Android'de user:// dizinine) kaydedilir.\n• Yedekleme: Ayarlar'dan JSON veya 'ZM27:...' metin koduyla dışa/içe aktarabilir, harici JSON kadro paketi yükleyebilirsiniz.\n\n=== SÜRÜM NOTLARI (v27.2 — AAA C++ KONSOL ARAYÜZÜ & 3D STADYUM) ===\n• YENİ: Keskin pahlı (chamfered) koyu petrol/slate paneller, 1px metalik cyan çizgiler ve sabit genişlikli (tabular) telemetri tipografisi\n• YENİ: 22 adet çok parçalı, eklemli 3D futbolcu (kafa, saç, forma, sırt numarası, şort, hareketli kol-bacak koşu animasyonu ve kaleci eldiveni/uçuşu)\n• YENİ: 4 taraflı kademeli taraftarlı 3D stadyum, LED reklam panoları, 4 köşe gece projektörü, köşe bayrakları ve tam saha çizgileri\n• YENİ: Döndürülebilir 3D/2D Menajer Stüdyosu + gerçek Takım Elbise Rengi seçici\n• YENİ: 60 FPS maç motorunda canlı TV yayın skorboard'u, takım renkli topa sahip olma çubuğu ve Oyuncu Puanları (1.0–10.0) sekmesi",
	},
]

var _search_edit: LineEdit
var _cat_list: VBoxContainer
var _title_lbl: Label
var _body_lbl: RichTextLabel
var _selected_idx: int = 0


func _ready() -> void:
	layer = 50
	visible = false
	_build_ui()


func open_guide() -> void:
	visible = true
	AudioManager.play_sfx("ui_click")
	_refresh_categories("")
	_select_category(_selected_idx)


func close_guide() -> void:
	visible = false
	AudioManager.play_sfx("ui_click")


func _unhandled_input(event: InputEvent) -> void:
	if not is_inside_tree():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var focus_owner := get_viewport().gui_get_focus_owner()
		if focus_owner is LineEdit or focus_owner is TextEdit or focus_owner is CodeEdit:
			if event.keycode == KEY_ESCAPE and visible and focus_owner == _search_edit:
				_search_edit.release_focus()
				close_guide()
				get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_F:
			if visible:
				close_guide()
			else:
				open_guide()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE and visible:
			close_guide()
			get_viewport().set_input_as_handled()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.012, 0.025, 0.045, 0.86)
	add_child(dim)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 44)
	margin.add_theme_constant_override("margin_right", 44)
	margin.add_theme_constant_override("margin_top", 32)
	margin.add_theme_constant_override("margin_bottom", 32)
	add_child(margin)

	var card := PanelContainer.new()
	card.theme = ThemeManager.app_theme
	var csb := ThemeManager.make_hero_card(ThemeManager.COL_CYAN, 4)
	csb.bg_color = Color(0.024, 0.051, 0.082, 0.99)
	card.add_theme_stylebox_override("panel", csb)
	margin.add_child(card)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 10)
	card.add_child(root_vb)

	# Header
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	root_vb.add_child(hdr)

	var title_vb := VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.add_theme_constant_override("separation", 1)
	hdr.add_child(title_vb)

	title_vb.add_child(ThemeManager.make_header_label("ZEPHYR MANAGER 27 — OYUN KILAVUZU & SÜRÜM NOTLARI", 18, Color.WHITE))
	title_vb.add_child(ThemeManager.make_mono_label("DOKÜMANTASYON KONSOLU  //  KISAYOL: [F] AÇ/KAPAT  •  [ESC] ÇIKIŞ", 10, ThemeManager.COL_CYAN))

	_search_edit = LineEdit.new()
	_search_edit.placeholder_text = "Kılavuzda ara..."
	_search_edit.custom_minimum_size = Vector2(240, 40)
	ThemeManager.configure_text_input(_search_edit)
	_search_edit.text_changed.connect(_on_search_changed)
	hdr.add_child(_search_edit)

	var close_btn := Button.new()
	close_btn.text = "KAPAT ✕"
	close_btn.custom_minimum_size = Vector2(104, 40)
	ThemeManager.style_danger_button(close_btn)
	close_btn.pressed.connect(close_guide)
	hdr.add_child(close_btn)

	root_vb.add_child(ThemeManager.make_accent_divider(Color(0.133, 0.827, 0.933, 0.28)))

	# Body split
	var body_hb := HBoxContainer.new()
	body_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hb.add_theme_constant_override("separation", 12)
	root_vb.add_child(body_hb)

	var left_scroll := ScrollContainer.new()
	left_scroll.custom_minimum_size.x = 290
	left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hb.add_child(left_scroll)

	_cat_list = VBoxContainer.new()
	_cat_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cat_list.add_theme_constant_override("separation", 6)
	left_scroll.add_child(_cat_list)

	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.add_theme_stylebox_override("panel", ThemeManager.make_glass_card(ThemeManager.COL_BORDER, true, false, 3, Color(0.020, 0.044, 0.074, 0.98)))
	body_hb.add_child(right_panel)

	var r_vb := VBoxContainer.new()
	r_vb.add_theme_constant_override("separation", 8)
	right_panel.add_child(r_vb)

	_title_lbl = ThemeManager.make_header_label("", 18, ThemeManager.COL_CYAN_BRIGHT)
	r_vb.add_child(_title_lbl)
	r_vb.add_child(ThemeManager.make_accent_divider(Color(0.133, 0.827, 0.933, 0.22)))

	_body_lbl = RichTextLabel.new()
	_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_lbl.bbcode_enabled = false
	_body_lbl.scroll_active = true
	_body_lbl.add_theme_font_size_override("normal_font_size", 15)
	r_vb.add_child(_body_lbl)


func _on_search_changed(q: String) -> void:
	_refresh_categories(q)


func _refresh_categories(query: String) -> void:
	for c in _cat_list.get_children():
		c.queue_free()
	var q := query.strip_edges().to_lower()
	var first_match := -1
	for i in range(CATEGORIES.size()):
		var cat: Dictionary = CATEGORIES[i]
		if not q.is_empty():
			var t := str(cat["title"]).to_lower()
			var b := str(cat["body"]).to_lower()
			if not t.contains(q) and not b.contains(q):
				continue
		if first_match < 0:
			first_match = i
		var btn := Button.new()
		btn.text = str(cat["title"])
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.custom_minimum_size.y = 42
		btn.focus_mode = Control.FOCUS_NONE
		if i == _selected_idx:
			ThemeManager.style_nav_active(btn)
		else:
			ThemeManager.attach_button_fx(btn)
		btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_click")
			_select_category(i)
			_refresh_categories(_search_edit.text)
		)
		_cat_list.add_child(btn)
	if first_match >= 0 and not q.is_empty():
		_select_category(first_match)


func _select_category(idx: int) -> void:
	if idx < 0 or idx >= CATEGORIES.size():
		return
	_selected_idx = idx
	_title_lbl.text = str(CATEGORIES[idx]["title"])
	_body_lbl.text = str(CATEGORIES[idx]["body"])
