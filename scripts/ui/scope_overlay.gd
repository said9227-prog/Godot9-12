extends Control
## ScopeOverlay — the actual scope optic drawn in code.
## Circular mask with a black vignette, mil-dot reticle, stadia lines and a live
## readout (magnification + bearing). It is bound to sniper_scope.gd, which drives
## the real camera FOV, so the reticle always matches the live view.

var zoom_level: int = 4
var bearing_deg: float = 0.0
var _tick: float = 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func update_readout(zoom: int, basis: Basis) -> void:
	zoom_level = zoom
	bearing_deg = fposmod(rad_to_deg(atan2(-basis.z.x, -basis.z.z)) + 360.0, 360.0)
	queue_redraw()


func _process(delta: float) -> void:
	_tick += delta
	if visible:
		queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.42

	# Everything outside the optic is blacked out.
	var mask := PackedVector2Array()
	var steps := 96
	for i in steps + 1:
		var angle := TAU * float(i) / float(steps)
		mask.append(center + Vector2(cos(angle), sin(angle)) * radius)
	draw_colored_polygon(_full_rect_points(), Color(0.02, 0.02, 0.02, 0.96))
	draw_circle(center, radius, Color(0.06, 0.08, 0.06, 0.30))

	# Reticle: crosshair with mil dots and stadia bars.
	var line := Color(0.05, 0.06, 0.05, 0.92)
	draw_line(center + Vector2(-radius, 0), center + Vector2(-radius * 0.12, 0), line, 2.0)
	draw_line(center + Vector2(radius * 0.12, 0), center + Vector2(radius, 0), line, 2.0)
	draw_line(center + Vector2(0, -radius), center + Vector2(0, -radius * 0.12), line, 2.0)
	draw_line(center + Vector2(0, radius * 0.12), center + Vector2(0, radius), line, 2.0)
	draw_arc(center, 1.5, 0, TAU, 16, line, 1.5)

	for i in range(1, 6):
		var offset := radius * 0.14 * float(i)
		var dot_size := 2.0 if i % 2 == 0 else 3.0
		draw_circle(center + Vector2(0, offset), dot_size, line)
		draw_circle(center + Vector2(0, -offset), dot_size, line)
		draw_circle(center + Vector2(offset, 0), dot_size, line)
		draw_circle(center + Vector2(-offset, 0), dot_size, line)

	# Stadia range bars on the lower half.
	for i in range(1, 4):
		var y := center.y + radius * 0.14 * float(i)
		var width := radius * (0.08 + 0.04 * float(i))
		draw_line(Vector2(center.x - width, y), Vector2(center.x + width, y), line, 1.5)

	draw_arc(center, radius, 0, TAU, 96, Color(0.9, 0.87, 0.78, 0.55), 2.0)

	# Readout.
	var font := ThemeDB.fallback_font
	var text := "%dx   %03d" % [zoom_level, int(bearing_deg)]
	draw_string(font, center + Vector2(-radius * 0.62, radius * 0.82), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.88, 0.86, 0.76, 0.85))


func _full_rect_points() -> PackedVector2Array:
	return PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)])
