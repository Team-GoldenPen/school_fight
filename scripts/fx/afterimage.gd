extends Sprite2D
class_name Afterimage


static func spawn_from_animated(parent: Node, source: AnimatedSprite2D, tint: Color = Color(0.55, 0.92, 1.0, 0.62), duration: float = 0.22) -> void:
	if parent == null or source == null or source.sprite_frames == null:
		return
	var anim := source.animation
	if not source.sprite_frames.has_animation(anim):
		return
	var tex := source.sprite_frames.get_frame_texture(anim, source.frame)
	if tex == null:
		return
	var ghost := Afterimage.new()
	ghost.texture = tex
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ghost.global_position = source.global_position
	ghost.flip_h = source.flip_h
	ghost.scale = source.scale
	ghost.z_index = source.z_index - 1
	ghost.modulate = tint
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	ghost.material = mat
	parent.add_child(ghost)
	var tw := ghost.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ghost, "modulate:a", 0.0, duration)
	tw.tween_property(ghost, "scale", source.scale * Vector2(1.06, 0.96), duration)
	tw.chain().tween_callback(ghost.queue_free)
