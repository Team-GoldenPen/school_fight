extends CPUParticles2D
class_name HitSparks


static func spawn(parent: Node, world_pos: Vector2, spark_color: Color = Color(1.0, 0.9, 0.45), count: int = 10) -> void:
	var sparks := HitSparks.new()
	sparks.position = world_pos
	sparks.z_index = 15
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	sparks.amount = count
	sparks.lifetime = 0.25
	sparks.spread = 180.0
	sparks.initial_velocity_min = 45.0
	sparks.initial_velocity_max = 115.0
	sparks.gravity = Vector2(0, 260.0)
	sparks.scale_amount_min = 1.5
	sparks.scale_amount_max = 2.5
	sparks.color = spark_color
	parent.add_child(sparks)
	sparks.emitting = true
	sparks.get_tree().create_timer(0.35).timeout.connect(sparks.queue_free)
