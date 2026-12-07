extends Label
class_name DamagePopup


static func spawn(parent: Node, world_pos: Vector2, amount: int, color: Color = Color.WHITE) -> void:
	var popup := DamagePopup.new()
	popup.text = str(amount)
	popup.modulate = color
	popup.add_theme_font_size_override("font_size", 10)
	popup.position = world_pos + Vector2(randf_range(-6.0, 6.0), -34.0)
	popup.z_index = 20
	parent.add_child(popup)

	var tween := popup.create_tween()
	tween.set_parallel(true)
	tween.tween_property(popup, "position:y", popup.position.y - 18.0, 0.45).set_ease(Tween.EASE_OUT)
	tween.tween_property(popup, "modulate:a", 0.0, 0.45).set_delay(0.12)
	tween.chain().tween_callback(popup.queue_free)
