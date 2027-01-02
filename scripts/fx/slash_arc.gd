extends Node2D
class_name SlashArc

var _radius: float = 20.0
var _arc_span: float = 1.9
var _facing: int = 1
var _color: Color = Color(0.95, 0.98, 1.0, 0.92)
var _progress: float = 0.0
var _tilt: float = 0.0


static func spawn(parent: Node, world_pos: Vector2, facing_dir: int, color: Color = Color(0.95, 0.98, 1.0, 0.95), radius: float = 20.0, tilt: float = -0.25, duration: float = 0.14) -> void:
	if parent == null:
		return
	var arc := SlashArc.new()
	arc.position = world_pos
	arc.z_index = 14
	arc._facing = 1 if facing_dir >= 0 else -1
	arc._color = color
	arc._radius = radius
	arc._tilt = tilt
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	arc.material = mat
	parent.add_child(arc)
	var tw := arc.create_tween()
	tw.tween_method(arc._set_progress, 0.0, 1.0, duration)
	tw.tween_callback(arc.queue_free)


func _set_progress(v: float) -> void:
	_progress = v
	queue_redraw()


func _draw() -> void:
	var fade := 1.0 - _progress
	if fade <= 0.01:
		return
	var segs := 14
	var start_angle := -_arc_span * 0.55 + _tilt + _progress * 0.45
	var end_angle := _arc_span * 0.55 + _tilt + _progress * 0.45
	var outer_pts := PackedVector2Array()
	var inner_pts := PackedVector2Array()
	var max_thick := lerpf(7.5, 1.5, _progress)
	var r := _radius + _progress * 4.0

	for i in range(segs + 1):
		var t := float(i) / float(segs)
		var ang := lerpf(start_angle, end_angle, t)
		var taper := sin(t * PI)
		var thick := max_thick * taper
		var dir := Vector2(cos(ang) * _facing, sin(ang))
		outer_pts.append(dir * (r + thick * 0.45))
		inner_pts.append(dir * maxf(2.0, r - thick * 0.65))

	inner_pts.reverse()
	var poly := PackedVector2Array()
	poly.append_array(outer_pts)
	poly.append_array(inner_pts)
	if poly.size() >= 3:
		var glow_col := Color(_color.r, _color.g, _color.b, _color.a * fade * 0.65)
		draw_colored_polygon(poly, glow_col)

	# Crisp white core line
	var core_pts := PackedVector2Array()
	for i in range(segs + 1):
		var t := float(i) / float(segs)
		var ang := lerpf(start_angle, end_angle, t)
		var dir := Vector2(cos(ang) * _facing, sin(ang))
		core_pts.append(dir * r)
	draw_polyline(core_pts, Color(1.0, 1.0, 1.0, fade * 0.95), maxf(1.0, 2.2 * fade), false)
