extends CanvasLayer
class_name CombatHUD

signal choice_made(spared: bool)
signal dialogue_finished(sequence_id: String)
signal next_tier_requested
signal replay_requested

enum EndAction { NONE, NEXT_TIER, REPLAY }

@onready var tier_label: Label = $TopBar/TierLabel
@onready var memory_overlay: ColorRect = $MemoryOverlay
@onready var player_hp_bar: ProgressBar = $TopBar/PlayerBars/PlayerHP
@onready var player_stamina_bar: ProgressBar = $TopBar/PlayerBars/PlayerStamina
@onready var opponent_bars: VBoxContainer = $TopBar/OpponentBars
@onready var opponent_name_label: Label = $TopBar/OpponentBars/OpponentName
@onready var opponent_hp_bar: ProgressBar = $TopBar/OpponentBars/OpponentHP
@onready var mercy_prompt: Label = $TopBar/OpponentBars/MercyPrompt
@onready var choice_panel: PanelContainer = $ChoicePanel
@onready var choice_title: Label = $ChoicePanel/VBox/Title
@onready var spare_button: Button = $ChoicePanel/VBox/Buttons/SpareButton
@onready var kill_button: Button = $ChoicePanel/VBox/Buttons/KillButton
@onready var dialogue_panel: PanelContainer = $DialoguePanel
@onready var speaker_label: Label = $DialoguePanel/VBox/SpeakerLabel
@onready var body_label: Label = $DialoguePanel/VBox/BodyLabel
@onready var next_button: Button = $DialoguePanel/VBox/Buttons/NextButton
@onready var continue_button: Button = $DialoguePanel/VBox/Buttons/ContinueButton
@onready var replay_button: Button = $DialoguePanel/VBox/Buttons/ReplayButton
@onready var status_label: Label = $StatusLabel

var _dialogue_queue: Array[Dictionary] = []
var _current_sequence_id: String = ""
var _end_action: EndAction = EndAction.NONE
var _typing_tween: Tween = null
var _is_typing: bool = false
var _last_blip_char: int = 0


func _ready() -> void:
	choice_panel.visible = false
	dialogue_panel.visible = false
	mercy_prompt.visible = false
	status_label.text = "A/D: Move | W/Space: Jump | Shift: Dash | J/K/U: Attack | L: Parry | E: Interact | M: Mercy"
	update_tier_label(GameState.current_tier)
	spare_button.pressed.connect(_on_spare_pressed)
	kill_button.pressed.connect(_on_kill_pressed)
	next_button.pressed.connect(_advance_dialogue)
	continue_button.pressed.connect(func() -> void:
		dialogue_panel.visible = false
		next_tier_requested.emit()
	)
	replay_button.pressed.connect(func() -> void:
		dialogue_panel.visible = false
		replay_requested.emit()
	)


func update_tier_label(tier: int) -> void:
	tier_label.text = "Tier %d" % tier


func update_player_hp(current: int, max_hp: int) -> void:
	player_hp_bar.max_value = max_hp
	player_hp_bar.value = current


func update_player_stamina(current: float, max_stamina: float) -> void:
	player_stamina_bar.max_value = max_stamina
	player_stamina_bar.value = current


func set_mercy_available(available: bool) -> void:
	mercy_prompt.visible = available


func set_opponent_visible(is_visible: bool) -> void:
	opponent_bars.visible = is_visible


func set_opponent_info(display_name: String, current: int, max_hp: int) -> void:
	opponent_name_label.text = display_name
	opponent_hp_bar.max_value = max_hp
	opponent_hp_bar.value = current


func update_opponent_hp(current: int, max_hp: int) -> void:
	opponent_hp_bar.max_value = max_hp
	opponent_hp_bar.value = current


func start_dialogue(sequence_id: String, lines: Array[Dictionary], end_action: EndAction = EndAction.NONE) -> void:
	_current_sequence_id = sequence_id
	_dialogue_queue = lines.duplicate()
	_end_action = end_action
	continue_button.visible = false
	replay_button.visible = false
	next_button.visible = true
	dialogue_panel.visible = true
	next_button.grab_focus()
	_advance_dialogue()


func _process(_delta: float) -> void:
	if _is_typing and body_label.visible_characters > _last_blip_char:
		_last_blip_char = body_label.visible_characters
		if _last_blip_char % 3 == 0:
			SfxManager.play_blip()

func _unhandled_input(event: InputEvent) -> void:
	if not dialogue_panel.visible:
		return
		
	if event.is_action_pressed("ui_accept") and not event.is_echo():
		if _is_typing or next_button.visible:
			_advance_dialogue()
		elif continue_button.visible:
			continue_button.pressed.emit()
		elif replay_button.visible:
			replay_button.pressed.emit()
		
		get_viewport().set_input_as_handled()

func _advance_dialogue() -> void:
	if _is_typing:
		if _typing_tween:
			_typing_tween.kill()
		body_label.visible_characters = -1
		_is_typing = false
		return

	if _dialogue_queue.is_empty():
		if _end_action == EndAction.NONE:
			dialogue_panel.visible = false
		dialogue_finished.emit(_current_sequence_id)
		return

	var entry: Dictionary = _dialogue_queue.pop_front()
	var speaker: String = entry.get("speaker", "Narrator")
	speaker_label.text = speaker
	if speaker.begins_with("Memory Fragment"):
		_trigger_memory_vignette()
	var full_text: String = entry.get("text", "")
	body_label.text = full_text
	body_label.visible_characters = 0
	_last_blip_char = 0
	_is_typing = true
	if _typing_tween:
		_typing_tween.kill()
	_typing_tween = create_tween()
	_typing_tween.tween_property(body_label, "visible_characters", full_text.length(), maxf(0.25, full_text.length() * 0.018))
	_typing_tween.tween_callback(func() -> void: _is_typing = false)

	if _dialogue_queue.is_empty() and _end_action != EndAction.NONE:
		next_button.visible = false
		continue_button.visible = (_end_action == EndAction.NEXT_TIER)
		replay_button.visible = (_end_action == EndAction.REPLAY)


func show_morality_choice(display_name: String) -> void:
	choice_title.text = "%s is defeated. Decide their fate:" % display_name
	choice_panel.visible = true
	get_tree().paused = true


func _on_spare_pressed() -> void:
	_finish_choice(true)


func _on_kill_pressed() -> void:
	_finish_choice(false)


func _finish_choice(spared: bool) -> void:
	choice_panel.visible = false
	get_tree().paused = false
	SfxManager.play_choice(spared)
	choice_made.emit(spared)


func _trigger_memory_vignette() -> void:
	SfxManager.play_memory_flash()
	memory_overlay.color = Color(0.45, 0.85, 1.0, 0.42)
	memory_overlay.visible = true
	var tween := create_tween()
	tween.tween_property(memory_overlay, "color:a", 0.14, 0.35)
	tween.tween_property(memory_overlay, "color:a", 0.0, 0.55)
	tween.tween_callback(func() -> void: memory_overlay.visible = false)
