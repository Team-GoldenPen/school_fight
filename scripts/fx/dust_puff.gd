extends CPUParticles2D
class_name DustPuff


static func spawn(parent: Node, world_pos: Vector2, direction_x: float = 0.0, count: int = 7, dust_color: Color = Color(0.88, 0.85, 0.78, 0.72)) -> void:
	if parent == null:
		return
	var puff := DustPuff.new()
	puff.position = world_pos
	puff.z_index = 9
	puff.one_shot = true
	puff.explosiveness = 0.95
	puff.amount = count
	puff.lifetime = 0.28
	if absf(direction_x) > 0.1:
		puff.direction = Vector2(signf(direction_x), -0.45).normalized()
		puff.spread = 38.0
		puff.initial_velocity_min = 24.0
		puff.initial_velocity_max = 62.0
	else:
		puff.direction = Vector2(0.0, -1.0)
		puff.spread = 78.0
		puff.initial_velocity_min = 14.0
		puff.initial_velocity_max = 42.0
	puff.gravity = Vector2(0.0, 70.0)
	puff.scale_amount_min = 1.5
	puff.scale_amount_max = 3.0
	puff.color = dust_color
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 0.95))
	grad.set_color(1, Color(1, 1, 1, 0.0))
	puff.color_ramp = grad
	parent.add_child(puff)
	puff.emitting = true
	puff.get_tree().create_timer(0.38).timeout.connect(puff.queue_free)
