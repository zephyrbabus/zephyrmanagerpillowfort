class_name StadiumAtmosphere
extends Control

## ZEPHYR MANAGER 27 — Atmospheric Stadium Floodlights, Mist & Floating Light Motes
## Supports both tactical grid mode (splash/hub) and AAA cinematic parallax mode (main menu).

var intensity: float = 1.0
var show_tactical_grid: bool = true
var show_pitch_blueprint: bool = false
var cinematic_mode: bool = false
var parallax_offset: Vector2 = Vector2.ZERO
var bg_texture: Texture2D = null

var _motes: Array = []
var _time: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 272027
	var mote_count := 42 if cinematic_mode else 26
	for i in range(mote_count):
		_motes.append({
			"x": rng.randf(),
			"y": rng.randf(),
			"r": rng.randf_range(0.9, 2.4),
			"spd": rng.randf_range(0.005, 0.018),
			"drift": rng.randf_range(-0.004, 0.005),
			"phase": rng.randf_range(0.0, TAU),
			"depth": rng.randf_range(0.30, 1.0),
			"cyan": rng.randf() < 0.72,
		})


func _process(delta: float) -> void:
	if not is_inside_tree():
		return
	_time += delta
	for m in _motes:
		m["y"] = fposmod(float(m["y"]) - float(m["spd"]) * delta, 1.0)
		m["x"] = fposmod(float(m["x"]) + float(m["drift"]) * delta, 1.0)
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 1.0 or h <= 1.0:
		return

	if cinematic_mode:
		_draw_cinematic(w, h)
		return

	# 1. Precision engineering coordinate grid + crosshair intersections
	if show_tactical_grid:
		var minor_col := Color(0.133, 0.827, 0.933, 0.032 * intensity)
		var major_col := Color(0.133, 0.827, 0.933, 0.068 * intensity)
		var cross_col := Color(0.28, 0.88, 1.0, 0.14 * intensity)
		var step := 48.0
		var gx := step
		var ix := 1
		while gx < w:
			draw_line(Vector2(gx, 0.0), Vector2(gx, h), major_col if ix % 3 == 0 else minor_col, 1.0)
			gx += step
			ix += 1
		var gy := step
		var iy := 1
		while gy < h:
			draw_line(Vector2(0.0, gy), Vector2(w, gy), major_col if iy % 3 == 0 else minor_col, 1.0)
			gy += step
			iy += 1

		# Subtle '+' crosshairs at major intersections
		var m_step := step * 3.0
		var cx := m_step
		while cx < w:
			var cy := m_step
			while cy < h:
				draw_line(Vector2(cx - 4.0, cy), Vector2(cx + 4.0, cy), cross_col, 1.0)
				draw_line(Vector2(cx, cy - 4.0), Vector2(cx, cy + 4.0), cross_col, 1.0)
				cy += m_step
			cx += m_step

		# Edge coordinate ruler ticks along top and bottom margins
		var tick_col := Color(0.22, 0.85, 0.96, 0.16 * intensity)
		var tx := 24.0
		var ti := 0
		while tx < w - 24.0:
			var tl := 6.0 if ti % 4 == 0 else 3.0
			draw_line(Vector2(tx, 2.0), Vector2(tx, 2.0 + tl), tick_col, 1.0)
			draw_line(Vector2(tx, h - 2.0), Vector2(tx, h - 2.0 - tl), tick_col, 1.0)
			tx += 24.0
			ti += 1

	# 2. Tactical Football Pitch Blueprint Overlay (center circle, boxes, formation vectors)
	if show_pitch_blueprint:
		var pulse := 0.85 + 0.15 * sin(_time * 1.1)
		var bp_line := Color(0.133, 0.85, 0.96, 0.095 * intensity * pulse)
		var bp_soft := Color(0.133, 0.85, 0.96, 0.048 * intensity * pulse)
		var pm_x := w * 0.06
		var pm_y := h * 0.08
		var pw := w - pm_x * 2.0
		var ph := h - pm_y * 2.0
		var pitch_rect := Rect2(pm_x, pm_y, pw, ph)
		var center := Vector2(pm_x + pw * 0.5, pm_y + ph * 0.5)

		draw_rect(pitch_rect, bp_line, false, 1.2)
		draw_line(Vector2(center.x, pm_y), Vector2(center.x, pm_y + ph), bp_line, 1.2)

		var c_rad := minf(pw, ph) * 0.16
		draw_arc(center, c_rad, 0.0, TAU, 64, bp_line, 1.2, true)
		draw_arc(center, c_rad * 1.45, 0.0, TAU, 64, bp_soft, 1.0, true)
		draw_circle(center, 3.2, Color(0.22, 0.90, 1.0, 0.22 * intensity))

		var pen_w := pw * 0.15
		var pen_h := ph * 0.48
		var six_w := pw * 0.055
		var six_h := ph * 0.22
		draw_rect(Rect2(pm_x, center.y - pen_h * 0.5, pen_w, pen_h), bp_line, false, 1.1)
		draw_rect(Rect2(pm_x, center.y - six_h * 0.5, six_w, six_h), bp_soft, false, 1.0)
		draw_rect(Rect2(pm_x + pw - pen_w, center.y - pen_h * 0.5, pen_w, pen_h), bp_line, false, 1.1)
		draw_rect(Rect2(pm_x + pw - six_w, center.y - six_h * 0.5, six_w, six_h), bp_soft, false, 1.0)

		draw_arc(Vector2(pm_x + pen_w * 0.72, center.y), c_rad * 0.62, -0.78, 0.78, 24, bp_soft, 1.0, true)
		draw_arc(Vector2(pm_x + pw - pen_w * 0.72, center.y), c_rad * 0.62, PI - 0.78, PI + 0.78, 24, bp_soft, 1.0, true)

		var scan_y := fposmod(_time * 28.0, h)
		draw_line(Vector2(0.0, scan_y), Vector2(w, scan_y), Color(0.22, 0.92, 1.0, 0.055 * intensity), 1.5)
		draw_rect(Rect2(0.0, maxf(0.0, scan_y - 24.0), w, 24.0), Color(0.133, 0.827, 0.933, 0.014 * intensity), true)

	# 3. Layered cinematic top and bottom vignette gradient bands
	for i in range(4):
		var frac := float(i + 1) / 4.0
		var band_h := h * 0.24 * frac
		var a_top := (1.0 - frac * 0.72) * 0.22 * intensity
		var a_bot := (1.0 - frac * 0.70) * 0.28 * intensity
		draw_rect(Rect2(0, 0, w, band_h), Color(0.006, 0.016, 0.030, a_top), true)
		draw_rect(Rect2(0, h - band_h, w, band_h), Color(0.006, 0.016, 0.030, a_bot), true)

	# 4. Soft multi-layered diffused stadium floodlight wash
	var sway_a := sin(_time * 0.38) * 0.04
	var sway_b := cos(_time * 0.31) * 0.04
	var l_origin := Vector2(w * 0.08, -40.0)
	var r_origin := Vector2(w * 0.92, -40.0)

	for layer_i in range(3):
		var spread := float(layer_i) * 0.09
		var alpha := (0.026 - float(layer_i) * 0.006) * intensity
		var l_pts := PackedVector2Array([
			l_origin,
			Vector2(w * (0.26 - spread + sway_a), h * 1.08),
			Vector2(w * (0.50 + spread + sway_a), h * 1.08),
		])
		draw_colored_polygon(l_pts, Color(0.133, 0.827, 0.933, alpha))

		var r_pts := PackedVector2Array([
			r_origin,
			Vector2(w * (0.50 - spread + sway_b), h * 1.08),
			Vector2(w * (0.74 + spread + sway_b), h * 1.08),
		])
		draw_colored_polygon(r_pts, Color(0.220, 0.741, 0.973, alpha * 0.92))

	# 5. Crisp double-line corner framing reticles
	if show_tactical_grid:
		var rc := Color(0.22, 0.90, 1.0, 0.34 * intensity)
		var pad := 8.0
		var arm := 18.0
		draw_line(Vector2(pad, pad), Vector2(pad + arm, pad), rc, 1.5)
		draw_line(Vector2(pad, pad), Vector2(pad, pad + arm), rc, 1.5)
		draw_line(Vector2(w - pad, pad), Vector2(w - pad - arm, pad), rc, 1.5)
		draw_line(Vector2(w - pad, pad), Vector2(w - pad, pad + arm), rc, 1.5)
		draw_line(Vector2(pad, h - pad), Vector2(pad + arm, h - pad), rc, 1.5)
		draw_line(Vector2(pad, h - pad), Vector2(pad, h - pad - arm), rc, 1.5)
		draw_line(Vector2(w - pad, h - pad), Vector2(w - pad - arm, h - pad), rc, 1.5)
		draw_line(Vector2(w - pad, h - pad), Vector2(w - pad, h - pad - arm), rc, 1.5)

	# 6. Subtle floating atmospheric light motes
	for m in _motes:
		var tw := 0.40 + 0.60 * sin(_time * 1.4 + float(m["phase"]))
		var pos := Vector2(float(m["x"]) * w, float(m["y"]) * h)
		var r := float(m["r"])
		var col := Color(0.133, 0.89, 1.0, 0.20 * tw * intensity) if bool(m["cyan"]) else Color(0.95, 0.98, 1.0, 0.14 * tw * intensity)
		draw_circle(pos, r, col)
		draw_circle(pos, r * 2.0, Color(col.r, col.g, col.b, col.a * 0.22))


func _draw_cinematic(w: float, h: float) -> void:
	var px := parallax_offset.x
	var py := parallax_offset.y

	# 0. Aspect-covered night stadium backdrop with smooth sub-pixel GPU parallax
	if bg_texture != null:
		var t_sz := bg_texture.get_size()
		if t_sz.x > 0.0 and t_sz.y > 0.0:
			var overscan := 1.06
			var scale_f := maxf(w / t_sz.x, h / t_sz.y) * overscan
			var draw_w := t_sz.x * scale_f
			var draw_h := t_sz.y * scale_f
			var draw_x := (w - draw_w) * 0.5 + px * 0.42
			var draw_y := (h - draw_h) * 0.5 + py * 0.42
			draw_texture_rect(bg_texture, Rect2(draw_x, draw_y, draw_w, draw_h), false, Color(0.76, 0.86, 0.96, 0.64))

	# 1. Silky GPU vertex-colored directional left vignette (zero banding)
	var deep_navy := Color(0.012, 0.028, 0.052, 0.82 * intensity)
	var mid_navy := Color(0.012, 0.028, 0.052, 0.34 * intensity)
	var clear_navy := Color(0.012, 0.028, 0.052, 0.0)
	draw_polygon(
		PackedVector2Array([Vector2(0.0, 0.0), Vector2(w * 0.34, 0.0), Vector2(w * 0.34, h), Vector2(0.0, h)]),
		PackedColorArray([deep_navy, mid_navy, mid_navy, deep_navy])
	)
	draw_polygon(
		PackedVector2Array([Vector2(w * 0.34, 0.0), Vector2(w * 0.68, 0.0), Vector2(w * 0.68, h), Vector2(w * 0.34, h)]),
		PackedColorArray([mid_navy, clear_navy, clear_navy, mid_navy])
	)

	# Smooth GPU vertex-colored top & bottom cinematic framing vignette
	var top_dark := Color(0.008, 0.020, 0.038, 0.56 * intensity)
	var bot_dark := Color(0.006, 0.016, 0.030, 0.72 * intensity)
	draw_polygon(
		PackedVector2Array([Vector2(0.0, 0.0), Vector2(w, 0.0), Vector2(w, h * 0.24), Vector2(0.0, h * 0.24)]),
		PackedColorArray([top_dark, top_dark, clear_navy, clear_navy])
	)
	draw_polygon(
		PackedVector2Array([Vector2(0.0, h * 0.72), Vector2(w, h * 0.72), Vector2(w, h), Vector2(0.0, h)]),
		PackedColorArray([clear_navy, clear_navy, bot_dark, bot_dark])
	)

	# 2. Slowly sweeping volumetric stadium floodlight beams (soft GPU vertex-fade cones)
	var sway_1 := sin(_time * 0.26) * 0.065
	var sway_2 := cos(_time * 0.21 + 0.9) * 0.055
	var sway_3 := sin(_time * 0.18 + 2.2) * 0.050

	var beam_origins := [
		Vector2(w * 0.14 + px * 0.35, -60.0 + py * 0.20),
		Vector2(w * 0.68 + px * 0.45, -65.0 + py * 0.20),
		Vector2(w * 0.94 + px * 0.50, -50.0 + py * 0.20),
	]
	var beam_targets := [
		Vector2(w * (0.44 + sway_1) + px * 0.70, h * 1.12),
		Vector2(w * (0.58 + sway_2) + px * 0.85, h * 1.12),
		Vector2(w * (0.76 + sway_3) + px * 0.95, h * 1.12),
	]
	var beam_colors := [
		Color(0.133, 0.827, 0.933, 1.0),
		Color(0.68, 0.92, 1.0, 1.0),
		Color(0.22, 0.78, 0.98, 1.0),
	]

	for bi in range(3):
		var orig: Vector2 = beam_origins[bi]
		var tgt: Vector2 = beam_targets[bi]
		var col: Color = beam_colors[bi]
		for layer_i in range(3):
			var half_w := w * (0.055 + float(layer_i) * 0.065)
			var alpha_top := (0.048 - float(layer_i) * 0.012) * intensity
			if alpha_top <= 0.002:
				continue
			var c_top := Color(col.r, col.g, col.b, alpha_top)
			var c_bot := Color(col.r, col.g, col.b, 0.0)
			draw_polygon(
				PackedVector2Array([orig, Vector2(tgt.x - half_w, tgt.y), Vector2(tgt.x + half_w, tgt.y)]),
				PackedColorArray([c_top, c_bot, c_bot])
			)

	# 3. Drifting atmospheric stadium mist/fog ribbons along lower & midground pitch
	var mist_layers := 3
	for ml in range(mist_layers):
		var base_y := h * (0.68 + float(ml) * 0.10) + py * (0.45 + float(ml) * 0.25)
		var drift_x := sin(_time * (0.14 + float(ml) * 0.04) + float(ml) * 1.8) * 90.0 + px * (0.55 + float(ml) * 0.25)
		var band_alpha := (0.024 + float(ml) * 0.010) * intensity
		var mist_col := Color(0.16, 0.56, 0.72, band_alpha) if ml % 2 == 0 else Color(0.32, 0.68, 0.84, band_alpha * 0.82)
		var segs := 14
		var pts := PackedVector2Array()
		for si in range(segs + 1):
			var frac := float(si) / float(segs)
			var mx := -120.0 + frac * (w + 240.0)
			var wave := sin(frac * TAU * 1.5 + _time * (0.22 + float(ml) * 0.07) + float(ml)) * (18.0 + float(ml) * 8.0)
			pts.append(Vector2(mx + drift_x * 0.35, base_y + wave))
		pts.append(Vector2(w + 120.0, h + 40.0))
		pts.append(Vector2(-120.0, h + 40.0))
		draw_colored_polygon(pts, mist_col)

	# 4. Fine multi-depth floating light/dust motes with smooth parallax
	for m in _motes:
		var depth := float(m.get("depth", 0.6))
		var tw := 0.35 + 0.65 * sin(_time * (1.1 + depth * 0.6) + float(m["phase"]))
		var pos := Vector2(
			fposmod(float(m["x"]) * w + px * depth * 1.35, w),
			fposmod(float(m["y"]) * h + py * depth * 1.35, h)
		)
		var r := float(m["r"]) * (0.65 + depth * 0.55)
		var alpha := (0.12 + depth * 0.18) * tw * intensity
		var col := Color(0.22, 0.88, 1.0, alpha) if bool(m["cyan"]) else Color(0.92, 0.97, 1.0, alpha * 0.80)
		draw_circle(pos, r, col)
		draw_circle(pos, r * 2.4, Color(col.r, col.g, col.b, col.a * 0.18))
