extends Node2D
class_name ContactShadow

var tracked: Node2D = null
var floor_y: float = 238.0
var base_width: float = 13.0
var base_height: float = 3.4
var base_alpha: float = 0.42
var _height_scale: float = 1.0


static func attach(level_root: Node, target_node: Node2D, ground_y: float = 238.0, width: float = 13.0) -> ContactShadow:
	if level_root == null or target_node == null:
		return null
	var shadow := ContactShadow.new()
	shadow.tracked = target_node
	shadow.floor_y = ground_y
	shadow.base_width = width
	shadow.z_index = -1
	shadow.global_position = Vector2(target_node.global_position.x, ground_y)
	level_root.add_child(shadow)
	return shadow


func _process(_delta: float) -> void:
	if not is_instance_valid(tracked):
		queue_free()
		return
	visible = tracked.visible
	if not visible:
		return
	var foot_y := tracked.global_position.y
	if tracked is Sprite2D:
		foot_y += 24.0
	var height_above := maxf(0.0, floor_y - foot_y)
	var new_scale := clampf(1.0 - height_above / 120.0, 0.35, 1.0)
	global_position = Vector2(tracked.global_position.x, floor_y + 0.5)
	if absf(new_scale - _height_scale) > 0.01:
		_height_scale = new_scale
		queue_redraw()


func _ready() -> void:
	queue_redraw()


func _draw() -> void:
	var rx := base_width * _height_scale
	var ry := base_height * _height_scale
	var alpha := base_alpha * _height_scale
	var pts := PackedVector2Array()
	var segs := 18
	for i in range(segs):
		var a := float(i) / float(segs) * TAU
		pts.append(Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, Color(0.02, 0.01, 0.04, alpha))
	var inner := PackedVector2Array()
	for i in range(segs):
		var a := float(i) / float(segs) * TAU
		inner.append(Vector2(cos(a) * rx * 0.58, sin(a) * ry * 0.58))
	draw_colored_polygon(inner, Color(0.02, 0.01, 0.04, alpha * 0.7))
