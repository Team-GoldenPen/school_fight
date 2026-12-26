extends Sprite2D
class_name NpcVisual

@export var frame_duration: float = 0.45

var _elapsed: float = 0.0


func _process(delta: float) -> void:
	if hframes <= 1:
		return
	_elapsed += delta
	if _elapsed >= frame_duration:
		_elapsed -= frame_duration
		frame = (frame + 1) % hframes
