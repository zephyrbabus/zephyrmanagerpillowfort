extends Node

## ZEPHYR MANAGER 27 — Audio Manager (Menu Music, Reactive Stadium Crowd Ambience, Procedural SFX)

var music_player: AudioStreamPlayer
var crowd_player: AudioStreamPlayer
var sfx_players: Array[AudioStreamPlayer] = []
var sfx_streams: Dictionary = {}

var muted := false
var music_volume_db := -10.0
var sfx_volume_db := -4.0
var _crowd_excitement: float = 0.2
var _want_menu_music := false
var _want_crowd := false
var _audio_unlocked := false


func _ready() -> void:
	music_player = AudioStreamPlayer.new()
	music_player.autoplay = false
	music_player.volume_db = music_volume_db
	if ResourceLoader.exists("res://assets/audio/menu_theme.mp3"):
		var s: AudioStream = load("res://assets/audio/menu_theme.mp3")
		if s is AudioStreamMP3:
			(s as AudioStreamMP3).loop = true
		music_player.stream = s
	add_child(music_player)

	crowd_player = AudioStreamPlayer.new()
	crowd_player.autoplay = false
	crowd_player.volume_db = -14.0
	if ResourceLoader.exists("res://assets/audio/stadium_crowd.mp3"):
		var cs: AudioStream = load("res://assets/audio/stadium_crowd.mp3")
		if cs is AudioStreamMP3:
			(cs as AudioStreamMP3).loop = true
		crowd_player.stream = cs
	add_child(crowd_player)

	for i in range(6):
		var p := AudioStreamPlayer.new()
		p.autoplay = false
		p.volume_db = sfx_volume_db
		add_child(p)
		sfx_players.append(p)

	var names := ["whistle", "kick", "goal_roar", "ui_click", "save_chime"]
	for n in names:
		var path := "res://assets/audio/%s.wav" % n
		if ResourceLoader.exists(path):
			sfx_streams[n] = load(path)

	# Procedural luxury console UI SFX (zero external files, instant playback)
	sfx_streams["ui_hover"] = _synth_ui_hover()
	sfx_streams["ui_confirm"] = _synth_ui_confirm()
	sfx_streams["ui_back"] = _synth_ui_back()


func _input(event: InputEvent) -> void:
	if _audio_unlocked:
		return
	if event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventKey:
		if event.is_pressed():
			_audio_unlocked = true
			_sync_loops()


func play_menu_music() -> void:
	_want_menu_music = true
	_want_crowd = false
	_sync_loops_deferred()


func play_match_crowd() -> void:
	_want_menu_music = false
	_want_crowd = true
	_crowd_excitement = 0.25
	_sync_loops_deferred()


## Dynamically surges stadium crowd volume & subtle pitch during goals and dangerous attacks
func set_crowd_excitement(level: float) -> void:
	_crowd_excitement = clampf(level, 0.0, 1.0)
	if not muted and crowd_player != null and crowd_player.playing:
		crowd_player.volume_db = lerpf(-15.0, -2.5, _crowd_excitement)
		crowd_player.pitch_scale = lerpf(0.98, 1.08, _crowd_excitement)


func stop_all_loops() -> void:
	_want_menu_music = false
	_want_crowd = false
	if music_player != null and music_player.playing:
		music_player.stop()
	if crowd_player != null and crowd_player.playing:
		crowd_player.stop()


func set_muted(m: bool) -> void:
	muted = m
	if muted:
		if music_player != null and music_player.playing:
			music_player.stop()
		if crowd_player != null and crowd_player.playing:
			crowd_player.stop()
	else:
		_sync_loops()


func play_sfx(sfx_name: String, vol_offset_db: float = 0.0) -> void:
	if muted or not sfx_streams.has(sfx_name) or not is_inside_tree():
		return
	var target_db := sfx_volume_db + vol_offset_db
	for p in sfx_players:
		if not p.playing:
			p.stream = sfx_streams[sfx_name]
			p.volume_db = target_db
			p.play()
			return
	sfx_players[0].stream = sfx_streams[sfx_name]
	sfx_players[0].volume_db = target_db
	sfx_players[0].play()


func play_ui_hover() -> void:
	play_sfx("ui_hover", -10.0)


func play_ui_confirm() -> void:
	play_sfx("ui_confirm", -2.0)


func play_ui_back() -> void:
	play_sfx("ui_back", -6.0)


func _synth_ui_hover() -> AudioStreamWAV:
	# Ultra-crisp, refined 24ms soft tactile tick
	var mix_rate := 22050
	var count := int(mix_rate * 0.024)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		var t := float(i) / float(mix_rate)
		var env := minf(1.0, t / 0.002) * exp(-t * 145.0)
		var freq := lerpf(1260.0, 860.0, t / 0.024)
		var sample := (sin(TAU * freq * t) * 0.72 + sin(TAU * freq * 2.0 * t) * 0.22) * env * 0.42
		data.encode_s16(i * 2, clampi(int(sample * 32767.0), -32767, 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.stereo = false
	wav.data = data
	return wav


func _synth_ui_confirm() -> AudioStreamWAV:
	# Deep, weighty console confirm thud + clean crystalline click
	var mix_rate := 22050
	var count := int(mix_rate * 0.095)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase_sub := 0.0
	for i in range(count):
		var t := float(i) / float(mix_rate)
		var attack := minf(1.0, t / 0.003)
		var sub_freq := lerpf(155.0, 68.0, minf(1.0, t / 0.075))
		phase_sub += TAU * sub_freq / float(mix_rate)
		var sub := sin(phase_sub) * exp(-t * 34.0) * 0.72
		var chime := sin(TAU * 680.0 * t) * exp(-t * 68.0) * 0.24
		var sample := (sub + chime) * attack * 0.65
		data.encode_s16(i * 2, clampi(int(sample * 32767.0), -32767, 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.stereo = false
	wav.data = data
	return wav


func _synth_ui_back() -> AudioStreamWAV:
	# Subtle downward console return tone
	var mix_rate := 22050
	var count := int(mix_rate * 0.055)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(mix_rate)
		var freq := lerpf(540.0, 290.0, t / 0.055)
		phase += TAU * freq / float(mix_rate)
		var env := minf(1.0, t / 0.003) * exp(-t * 58.0)
		var sample := sin(phase) * env * 0.45
		data.encode_s16(i * 2, clampi(int(sample * 32767.0), -32767, 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.stereo = false
	wav.data = data
	return wav


func _sync_loops_deferred() -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_inside_tree():
		return
	_sync_loops()


func _sync_loops() -> void:
	if muted or not is_inside_tree():
		return
	if _want_menu_music and music_player.stream != null:
		if crowd_player.playing:
			crowd_player.stop()
		if not music_player.playing:
			music_player.volume_db = music_volume_db
			music_player.play()
	elif _want_crowd and crowd_player.stream != null:
		if music_player.playing:
			music_player.stop()
		if not crowd_player.playing:
			crowd_player.volume_db = lerpf(-15.0, -2.5, _crowd_excitement)
			crowd_player.play()
