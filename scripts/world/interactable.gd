extends Area2D
class_name Interactable

signal interacted(speaker: String, lines: Array[String])

@export var speaker_name: String = "Notice"
@export_multiline var dialogue_text: String = "Press E to inspect."
@export var prompt_text: String = "[E]"

var _player_in_range: Player = null

@onready var prompt_label: Label = $PromptLabel


func _ready() -> void:
	prompt_label.text = prompt_text
	prompt_label.visible = false
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _unhandled_input(event: InputEvent) -> void:
	if _player_in_range and _player_in_range.can_move and event.is_action_pressed("interact"):
		var lines: Array[String] = []
		for raw_line in dialogue_text.split("\n", false):
			lines.append(raw_line)
		interacted.emit(speaker_name, lines)
		get_viewport().set_input_as_handled()


func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		_player_in_range = body as Player
		prompt_label.visible = true


func _on_body_exited(body: Node2D) -> void:
	if body == _player_in_range:
		_player_in_range = null
		prompt_label.visible = false
