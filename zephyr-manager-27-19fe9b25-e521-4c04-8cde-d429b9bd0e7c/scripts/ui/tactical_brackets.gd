class_name TacticalBrackets
extends Control

## ZEPHYR MANAGER 27 — Precision 1px Corner Bracket & Specular Accent Overlay
## Draws crisp L-shaped metallic/cyan console framing brackets around any parent Control.

var accent_color: Color = Color(0.133, 0.827, 0.933, 0.72)
var arm_length: float = 10.0
var line_width: float = 1.5
var expand_x: float = 0.0
var expand_y: float = 0.0
var draw_top_specular: bool = true


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 8.0 or h <= 8.0:
		return
	var x0 := -expand_x
	var y0 := -expand_y
	var x1 := w + expand_x
	var y1 := h + expand_y
	var arm := minf(arm_length, minf(x1 - x0, y1 - y0) * 0.25)
	var c := accent_color

	# Top-left L bracket
	draw_line(Vector2(x0, y0), Vector2(x0 + arm, y0), c, line_width)
	draw_line(Vector2(x0, y0), Vector2(x0, y0 + arm), c, line_width)
	# Top-right L bracket
	draw_line(Vector2(x1, y0), Vector2(x1 - arm, y0), c, line_width)
	draw_line(Vector2(x1, y0), Vector2(x1, y0 + arm), c, line_width)
	# Bottom-left L bracket
	draw_line(Vector2(x0, y1), Vector2(x0 + arm, y1), c, line_width)
	draw_line(Vector2(x0, y1), Vector2(x0, y1 - arm), c, line_width)
	# Bottom-right L bracket
	draw_line(Vector2(x1, y1), Vector2(x1 - arm, y1), c, line_width)
	draw_line(Vector2(x1, y1), Vector2(x1, y1 - arm), c, line_width)

	# Subtle metallic specular hairline along the top center edge
	if draw_top_specular and (x1 - x0) > arm * 4.0:
		var spec := Color(c.r, c.g, c.b, c.a * 0.35)
		var span := x1 - x0
		draw_line(Vector2(x0 + span * 0.25, y0), Vector2(x0 + span * 0.75, y0), spec, 1.0)
