extends CanvasLayer
class_name CombatHUD

signal choice_made(spared: bool)
signal dialogue_finished(sequence_id: String)
signal dialogue_choice_selected(sequence_id: String, flag_key: String, flag_value: String)
signal next_tier_requested
signal replay_requested
signal restart_stage_requested
signal title_requested

enum EndAction { NONE, NEXT_TIER, REPLAY }

@onready var post_fx_overlay: ColorRect = $PostFXOverlay
@onready var letterbox_top: ColorRect = $LetterboxTop
@onready var letterbox_bottom: ColorRect = $LetterboxBottom
@onready var top_bar: HBoxContainer = $TopBar
@onready var player_bars: VBoxContainer = $TopBar/PlayerBars
@onready var player_hp_text: Label = $TopBar/PlayerBars/PlayerHeader/PlayerHPText
@onready var tier_label: Label = $TopBar/TierLabel
@onready var memory_overlay: ColorRect = $MemoryOverlay
@onready var player_hp_lag: ProgressBar = $TopBar/PlayerBars/PlayerHPStack/PlayerHPLag
@onready var player_hp_bar: ProgressBar = $TopBar/PlayerBars/PlayerHPStack/PlayerHP
@onready var player_stamina_bar: ProgressBar = $TopBar/PlayerBars/PlayerStamina
@onready var combo_label: Label = $TopBar/PlayerBars/ComboLabel
@onready var opponent_bars: VBoxContainer = $TopBar/OpponentBars
@onready var opponent_hp_text: Label = $TopBar/OpponentBars/OpponentHeader/OpponentHPText
@onready var opponent_name_label: Label = $TopBar/OpponentBars/OpponentHeader/OpponentName
@onready var opponent_hp_lag: ProgressBar = $TopBar/OpponentBars/OpponentHPStack/OpponentHPLag
@onready var opponent_hp_bar: ProgressBar = $TopBar/OpponentBars/OpponentHPStack/OpponentHP
@onready var mercy_prompt: Label = $TopBar/OpponentBars/MercyPrompt
@onready var choice_panel: PanelContainer = $ChoicePanel
@onready var choice_title: Label = $ChoicePanel/VBox/Title
@onready var spare_button: Button = $ChoicePanel/VBox/Buttons/SpareButton
@onready var kill_button: Button = $ChoicePanel/VBox/Buttons/KillButton
@onready var dialogue_panel: PanelContainer = $DialoguePanel
@onready var speaker_label: Label = $DialoguePanel/VBox/SpeakerLabel
@onready var body_label: Label = $DialoguePanel/VBox/BodyLabel
@onready var choices_box: VBoxContainer = $DialoguePanel/VBox/ChoicesBox
@onready var next_button: Button = $DialoguePanel/VBox/Buttons/NextButton
@onready var continue_button: Button = $DialoguePanel/VBox/Buttons/ContinueButton
@onready var replay_button: Button = $DialoguePanel/VBox/Buttons/ReplayButton
@onready var status_label: Label = $StatusLabel
@onready var cutscene_overlay: ColorRect = $CutsceneOverlay
@onready var cutscene_label: Label = $CutsceneOverlay/CutsceneLabel
@onready var cutscene_hint: Label = $CutsceneOverlay/CutsceneHint
@onready var pause_dim: ColorRect = $PauseDim
@onready var pause_panel: PanelContainer = $PausePanel
@onready var pause_main_box: VBoxContainer = $PausePanel/MainBox
@onready var pause_controls_box: VBoxContainer = $PausePanel/ControlsBox
@onready var resume_button: Button = $PausePanel/MainBox/ResumeButton
@onready var restart_button: Button = $PausePanel/MainBox/RestartButton
@onready var bgm_slider: HSlider = $PausePanel/MainBox/BgmRow/BgmSlider
@onready var sfx_slider: HSlider = $PausePanel/MainBox/SfxRow/SfxSlider
@onready var pause_controls_button: Button = $PausePanel/MainBox/ControlsButton
@onready var title_button: Button = $PausePanel/MainBox/TitleButton
@onready var pause_back_button: Button = $PausePanel/ControlsBox/BackButton
@onready var fade_overlay: ColorRect = $FadeOverlay

var _dialogue_queue: Array[Dictionary] = []
var _current_sequence_id: String = ""
var _end_action: EndAction = EndAction.NONE
var _typing_tween: Tween = null
var _fade_tween: Tween = null
var _shockwave_tween: Tween = null
var _impact_tween: Tween = null
var _letterbox_tween: Tween = null
var _player_lag_tween: Tween = null
var _opp_lag_tween: Tween = null
var _player_hp_fill: StyleBoxFlat = null
var _is_typing: bool = false
var _is_cutscene: bool = false
var _awaiting_choice: bool = false
var _pending_choices: Array = []
var _is_paused: bool = false


func _ready() -> void:
	_apply_pixel_theme()
	choice_panel.visible = false
	dialogue_panel.visible = false
	cutscene_overlay.visible = false
	pause_dim.visible = false
	pause_panel.visible = false
	pause_controls_box.visible = false
	fade_overlay.visible = false
	choices_box.visible = false
	mercy_prompt.visible = false
	status_label.text = "A/D: Move | W/Space: Jump | Shift: Dash | J/K/U: Attack | L: Parry | E: Interact | M: Mercy | Esc: Pause"
	update_tier_label(GameState.current_tier)

	spare_button.pressed.connect(_on_spare_pressed)
	kill_button.pressed.connect(_on_kill_pressed)
	next_button.pressed.connect(_advance_dialogue)
	continue_button.pressed.connect(func() -> void:
		SfxManager.play_ui_confirm()
		dialogue_panel.visible = false
		next_tier_requested.emit()
	)
	replay_button.pressed.connect(func() -> void:
		SfxManager.play_ui_confirm()
		dialogue_panel.visible = false
		replay_requested.emit()
	)

	bgm_slider.value = GameState.bgm_volume
	sfx_slider.value = GameState.sfx_volume
	bgm_slider.value_changed.connect(func(v: float) -> void: SfxManager.set_bgm_volume(v))
	sfx_slider.value_changed.connect(func(v: float) -> void: SfxManager.set_sfx_volume(v))
	resume_button.pressed.connect(func() -> void:
		SfxManager.play_ui_confirm()
		set_paused(false)
	)
	restart_button.pressed.connect(func() -> void:
		SfxManager.play_ui_confirm()
		set_paused(false)
		restart_stage_requested.emit()
	)
	pause_controls_button.pressed.connect(func() -> void:
		SfxManager.play_ui_confirm()
		pause_main_box.visible = false
		pause_controls_box.visible = true
		pause_back_button.grab_focus()
	)
	pause_back_button.pressed.connect(func() -> void:
		SfxManager.play_ui_cancel()
		pause_controls_box.visible = false
		pause_main_box.visible = true
		pause_controls_button.grab_focus()
	)
	title_button.pressed.connect(func() -> void:
		SfxManager.play_ui_cancel()
		set_paused(false)
		title_requested.emit()
	)


func _apply_pixel_theme() -> void:
	dialogue_panel.add_theme_stylebox_override("panel", UiTheme.make_panel_style())
	choice_panel.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.06, 0.05, 0.09, 0.96), Color(0.9, 0.72, 0.42, 0.95), 10, 8))
	pause_panel.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.05, 0.05, 0.1, 0.96), Color(0.84, 0.74, 0.48, 0.95), 10, 8))

	# Player HP bar + trailing damage lag
	player_hp_lag.add_theme_stylebox_override("background", UiTheme.make_bar_bg(Color(0.68, 0.84, 0.96, 0.85)))
	player_hp_lag.add_theme_stylebox_override("fill", UiTheme.make_bar_fill(Color(1.0, 0.92, 0.72, 0.95)))
	var transparent_bg := StyleBoxEmpty.new()
	player_hp_bar.add_theme_stylebox_override("background", transparent_bg)
	_player_hp_fill = UiTheme.make_bar_fill(Color(0.22, 0.82, 0.48, 1.0))
	player_hp_bar.add_theme_stylebox_override("fill", _player_hp_fill)

	# Player Stamina bar
	player_stamina_bar.add_theme_stylebox_override("background", UiTheme.make_bar_bg(Color(0.75, 0.65, 0.36, 0.75)))
	player_stamina_bar.add_theme_stylebox_override("fill", UiTheme.make_bar_fill(Color(0.96, 0.76, 0.24, 1.0)))

	# Opponent HP bar + trailing damage lag
	opponent_hp_lag.add_theme_stylebox_override("background", UiTheme.make_bar_bg(Color(0.92, 0.52, 0.52, 0.85)))
	opponent_hp_lag.add_theme_stylebox_override("fill", UiTheme.make_bar_fill(Color(1.0, 0.88, 0.62, 0.95)))
	opponent_hp_bar.add_theme_stylebox_override("background", transparent_bg)
	opponent_hp_bar.add_theme_stylebox_override("fill", UiTheme.make_bar_fill(Color(0.88, 0.2, 0.26, 1.0)))

	# Buttons
	UiTheme.style_button(next_button)
	UiTheme.style_button(continue_button, Color(0.55, 0.92, 0.72, 1.0))
	UiTheme.style_button(replay_button)
	UiTheme.style_button(spare_button, Color(0.45, 0.92, 0.78, 1.0))
	UiTheme.style_button(kill_button, Color(0.96, 0.32, 0.36, 1.0))
	UiTheme.style_button(resume_button, Color(0.55, 0.92, 0.72, 1.0))
	UiTheme.style_button(restart_button)
	UiTheme.style_button(pause_controls_button)
	UiTheme.style_button(title_button, Color(0.92, 0.52, 0.48, 1.0))
	UiTheme.style_button(pause_back_button)


func set_paused(paused: bool) -> void:
	if paused and choice_panel.visible:
		return
	_is_paused = paused
	pause_dim.visible = paused
	pause_panel.visible = paused
	pause_main_box.visible = true
	pause_controls_box.visible = false
	get_tree().paused = paused
	if paused:
		bgm_slider.set_value_no_signal(GameState.bgm_volume)
		sfx_slider.set_value_no_signal(GameState.sfx_volume)
		resume_button.grab_focus()


func is_pause_open() -> bool:
	return _is_paused


func update_tier_label(tier: int) -> void:
	tier_label.text = "Tier %d" % tier


func update_tier_label_text(text: String) -> void:
	tier_label.text = text


func set_hud_bars_visible(is_visible: bool) -> void:
	player_bars.visible = is_visible
	opponent_bars.visible = is_visible if is_visible else false


func set_status_text(text: String) -> void:
	status_label.text = text


func update_player_hp(current: int, max_hp: int) -> void:
	var prev_val := player_hp_bar.value
	player_hp_bar.max_value = max_hp
	player_hp_bar.value = current
	player_hp_lag.max_value = max_hp
	player_hp_text.text = "%d/%d" % [current, max_hp]
	if _player_hp_fill:
		var ratio := float(current) / maxf(1.0, float(max_hp))
		if ratio <= 0.25:
			_player_hp_fill.bg_color = Color(0.92, 0.24, 0.28, 1.0)
		elif ratio <= 0.5:
			_player_hp_fill.bg_color = Color(0.95, 0.68, 0.22, 1.0)
		else:
			_player_hp_fill.bg_color = Color(0.22, 0.82, 0.48, 1.0)
	if current < int(prev_val) and player_hp_lag.value > float(current):
		if _player_lag_tween:
			_player_lag_tween.kill()
		_player_lag_tween = create_tween()
		_player_lag_tween.tween_interval(0.14)
		_player_lag_tween.tween_property(player_hp_lag, "value", float(current), 0.36).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	else:
		player_hp_lag.value = current


func update_player_stamina(current: float, max_stamina: float) -> void:
	player_stamina_bar.max_value = max_stamina
	player_stamina_bar.value = current


func update_combo(count: int) -> void:
	if count >= 2:
		combo_label.text = "COMBO x%d" % count
		combo_label.visible = true
	else:
		combo_label.visible = false


func set_mercy_available(available: bool) -> void:
	mercy_prompt.visible = available


func set_opponent_visible(is_visible: bool) -> void:
	opponent_bars.visible = is_visible


func set_opponent_info(display_name: String, current: int, max_hp: int) -> void:
	var name_changed := opponent_name_label.text != display_name
	var prev_val := opponent_hp_bar.value
	opponent_name_label.text = display_name
	opponent_hp_bar.max_value = max_hp
	opponent_hp_bar.value = current
	opponent_hp_lag.max_value = max_hp
	opponent_hp_text.text = "%d/%d" % [current, max_hp]
	if not name_changed and current < int(prev_val) and opponent_hp_lag.value > float(current):
		if _opp_lag_tween:
			_opp_lag_tween.kill()
		_opp_lag_tween = create_tween()
		_opp_lag_tween.tween_interval(0.14)
		_opp_lag_tween.tween_property(opponent_hp_lag, "value", float(current), 0.38).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	else:
		opponent_hp_lag.value = current


func update_opponent_hp(current: int, max_hp: int) -> void:
	set_opponent_info(opponent_name_label.text, current, max_hp)


func start_dialogue(sequence_id: String, lines: Array[Dictionary], end_action: EndAction = EndAction.NONE) -> void:
	_clear_choices()
	_is_cutscene = false
	cutscene_overlay.visible = false
	_current_sequence_id = sequence_id
	_dialogue_queue = lines.duplicate()
	_end_action = end_action
	continue_button.visible = false
	replay_button.visible = false
	next_button.visible = true
	dialogue_panel.offset_top = 170.0
	dialogue_panel.visible = true
	next_button.grab_focus()
	_advance_dialogue()


func start_cutscene(sequence_id: String, lines: Array[Dictionary], end_action: EndAction = EndAction.NONE) -> void:
	_clear_choices()
	_is_cutscene = true
	dialogue_panel.visible = false
	_current_sequence_id = sequence_id
	_dialogue_queue = lines.duplicate()
	_end_action = end_action
	cutscene_overlay.visible = true
	cutscene_hint.text = "[Enter] Next"
	_advance_cutscene()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		if _is_paused:
			if pause_controls_box.visible:
				pause_controls_box.visible = false
				pause_main_box.visible = true
				pause_controls_button.grab_focus()
			else:
				SfxManager.play_ui_cancel()
				set_paused(false)
			get_viewport().set_input_as_handled()
			return
		elif not choice_panel.visible:
			SfxManager.play_ui_confirm()
			set_paused(true)
			get_viewport().set_input_as_handled()
			return

	if _is_paused:
		return

	if _is_cutscene and cutscene_overlay.visible:
		if event.is_action_pressed("ui_accept") and not event.is_echo():
			_advance_cutscene()
			get_viewport().set_input_as_handled()
		return

	if not dialogue_panel.visible:
		return

	if _awaiting_choice:
		if _is_typing and event.is_action_pressed("ui_accept") and not event.is_echo():
			_finish_typing_now()
			get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("ui_accept") and not event.is_echo():
		if _is_typing or next_button.visible:
			_advance_dialogue()
		elif continue_button.visible:
			continue_button.pressed.emit()
		elif replay_button.visible:
			replay_button.pressed.emit()

		get_viewport().set_input_as_handled()


func _advance_cutscene() -> void:
	if _is_typing:
		if _typing_tween:
			_typing_tween.kill()
		cutscene_label.visible_characters = -1
		_is_typing = false
		return

	if _dialogue_queue.is_empty():
		cutscene_overlay.visible = false
		_is_cutscene = false
		dialogue_finished.emit(_current_sequence_id)
		return

	var entry: Dictionary = _dialogue_queue.pop_front()
	var full_text: String = str(entry.get("text", ""))
	cutscene_label.text = full_text
	cutscene_label.visible_characters = 0
	_is_typing = true
	if _typing_tween:
		_typing_tween.kill()
	_typing_tween = create_tween()
	_typing_tween.tween_property(cutscene_label, "visible_characters", full_text.length(), maxf(0.3, full_text.length() * 0.022))
	_typing_tween.tween_callback(func() -> void: _is_typing = false)
	cutscene_hint.text = "[Enter] Continue" if _dialogue_queue.is_empty() else "[Enter] Next"


func _finish_typing_now() -> void:
	if _typing_tween:
		_typing_tween.kill()
	if _is_cutscene:
		cutscene_label.visible_characters = -1
	else:
		body_label.visible_characters = -1
	_is_typing = false
	if _awaiting_choice:
		_present_choices()


func _clear_choices() -> void:
	_awaiting_choice = false
	_pending_choices.clear()
	for child in choices_box.get_children():
		child.queue_free()
	choices_box.visible = false
	dialogue_panel.offset_top = 170.0


func _present_choices() -> void:
	if _pending_choices.is_empty():
		return
	for child in choices_box.get_children():
		child.queue_free()
	dialogue_panel.offset_top = 126.0
	choices_box.visible = true
	next_button.visible = false
	var first_btn: Button = null
	for choice_var in _pending_choices:
		var choice: Dictionary = choice_var
		var btn := Button.new()
		btn.text = str(choice.get("text", "..."))
		btn.add_theme_font_size_override("font_size", 9)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		UiTheme.style_button(btn)
		btn.pressed.connect(_on_dialogue_choice_pressed.bind(choice))
		choices_box.add_child(btn)
		if first_btn == null:
			first_btn = btn
	if first_btn:
		first_btn.grab_focus()


func _on_dialogue_choice_pressed(choice: Dictionary) -> void:
	SfxManager.play_ui_confirm()
	var flag_key := str(choice.get("flag_key", ""))
	var flag_value := str(choice.get("flag_value", ""))
	if not flag_key.is_empty():
		GameState.set_story_flag(flag_key, flag_value)
		dialogue_choice_selected.emit(_current_sequence_id, flag_key, flag_value)

	var reply_lines: Array = choice.get("reply", [])
	for i in range(reply_lines.size() - 1, -1, -1):
		_dialogue_queue.push_front(reply_lines[i])

	_clear_choices()
	next_button.visible = true
	next_button.grab_focus()
	_advance_dialogue()


func _advance_dialogue() -> void:
	if _is_typing:
		_finish_typing_now()
		return

	if _awaiting_choice:
		return

	if _dialogue_queue.is_empty():
		if _end_action == EndAction.NONE:
			dialogue_panel.visible = false
		dialogue_finished.emit(_current_sequence_id)
		return

	var entry: Dictionary = _dialogue_queue.pop_front()
	var speaker: String = str(entry.get("speaker", "Narrator"))
	speaker_label.text = speaker
	speaker_label.visible = not speaker.is_empty()
	speaker_label.add_theme_color_override("font_color", _get_speaker_color(speaker))
	if speaker.begins_with("Memory Fragment"):
		_trigger_memory_vignette()
	var full_text: String = str(entry.get("text", ""))
	body_label.text = full_text
	body_label.visible_characters = 0
	var choices_val = entry.get("choices", [])
	if choices_val is Array and not choices_val.is_empty():
		_awaiting_choice = true
		_pending_choices = choices_val.duplicate()
		next_button.visible = false
	else:
		_awaiting_choice = false
		_pending_choices.clear()
		choices_box.visible = false
		dialogue_panel.offset_top = 170.0
		next_button.visible = true

	_is_typing = true
	if _typing_tween:
		_typing_tween.kill()
	_typing_tween = create_tween()
	_typing_tween.tween_property(body_label, "visible_characters", full_text.length(), maxf(0.25, full_text.length() * 0.018))
	_typing_tween.tween_callback(func() -> void:
		_is_typing = false
		if _awaiting_choice:
			_present_choices()
	)

	if not _awaiting_choice and _dialogue_queue.is_empty() and _end_action != EndAction.NONE:
		next_button.visible = false
		continue_button.visible = (_end_action == EndAction.NEXT_TIER)
		replay_button.visible = (_end_action == EndAction.REPLAY)


func show_morality_choice(display_name: String) -> void:
	choice_title.text = "%s is defeated. Decide their fate:" % display_name
	choice_panel.visible = true
	get_tree().paused = true
	spare_button.grab_focus()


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


func flash_hazard() -> void:
	memory_overlay.color = Color(0.95, 0.22, 0.14, 0.42)
	memory_overlay.visible = true
	var tween := create_tween()
	tween.tween_property(memory_overlay, "color:a", 0.0, 0.32)
	tween.tween_callback(func() -> void: memory_overlay.visible = false)


func fade_to_black(duration: float = 0.26) -> void:
	if _fade_tween:
		_fade_tween.kill()
	fade_overlay.color = Color(0.02, 0.02, 0.04, 0.0)
	fade_overlay.visible = true
	_fade_tween = create_tween()
	_fade_tween.tween_property(fade_overlay, "color:a", 1.0, duration)
	await _fade_tween.finished


func fade_from_black(duration: float = 0.32) -> void:
	if _fade_tween:
		_fade_tween.kill()
	fade_overlay.visible = true
	fade_overlay.color = Color(0.02, 0.02, 0.04, 1.0)
	_fade_tween = create_tween()
	_fade_tween.tween_property(fade_overlay, "color:a", 0.0, duration)
	await _fade_tween.finished
	fade_overlay.visible = false


func set_atmosphere_grade(vignette_color: Color, vignette_strength: float, tint_color: Color, tint_strength: float) -> void:
	var mat := post_fx_overlay.material as ShaderMaterial
	if mat == null:
		return
	mat.set_shader_parameter("vignette_color", vignette_color)
	mat.set_shader_parameter("vignette_strength", vignette_strength)
	mat.set_shader_parameter("tint_color", tint_color)
	mat.set_shader_parameter("tint_strength", tint_strength)


func trigger_shockwave(screen_uv: Vector2, strength: float = 0.032, duration: float = 0.34) -> void:
	var mat := post_fx_overlay.material as ShaderMaterial
	if mat == null:
		return
	if _shockwave_tween:
		_shockwave_tween.kill()
	mat.set_shader_parameter("shockwave_center", Vector2(clampf(screen_uv.x, 0.05, 0.95), clampf(screen_uv.y, 0.05, 0.95)))
	mat.set_shader_parameter("shockwave_radius", 0.0)
	mat.set_shader_parameter("shockwave_strength", strength)
	_shockwave_tween = create_tween()
	_shockwave_tween.set_parallel(true)
	_shockwave_tween.tween_method(func(r: float) -> void: mat.set_shader_parameter("shockwave_radius", r), 0.02, 0.95, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_shockwave_tween.tween_method(func(s: float) -> void: mat.set_shader_parameter("shockwave_strength", s), strength, 0.0, duration).set_ease(Tween.EASE_IN)


func trigger_impact_frame(duration: float = 0.055, flash_strength: float = 0.85, tint: Color = Color(1.0, 0.96, 0.88, 1.0)) -> void:
	var mat := post_fx_overlay.material as ShaderMaterial
	if mat == null:
		return
	if _impact_tween:
		_impact_tween.kill()
	mat.set_shader_parameter("impact_tint", tint)
	mat.set_shader_parameter("impact_flash", flash_strength)
	_impact_tween = create_tween()
	_impact_tween.set_ignore_time_scale(true)
	_impact_tween.tween_interval(duration)
	_impact_tween.tween_method(func(v: float) -> void: mat.set_shader_parameter("impact_flash", v), flash_strength, 0.0, 0.07)


func set_letterbox(active: bool) -> void:
	if _letterbox_tween:
		_letterbox_tween.kill()
	_letterbox_tween = create_tween()
	_letterbox_tween.set_parallel(true)
	var top_target := 0.0 if active else -24.0
	var bot_target := 248.0 if active else 270.0
	_letterbox_tween.tween_property(letterbox_top, "offset_top", top_target, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_letterbox_tween.tween_property(letterbox_top, "offset_bottom", top_target + 22.0, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_letterbox_tween.tween_property(letterbox_bottom, "offset_top", bot_target, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_letterbox_tween.tween_property(letterbox_bottom, "offset_bottom", bot_target + 22.0, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func _get_speaker_color(speaker: String) -> Color:
	if speaker.begins_with("Evan"):
		return Color(0.68, 0.9, 1.0, 1.0)
	if speaker.begins_with("Hailey") or speaker == "???":
		return Color(1.0, 0.56, 0.62, 1.0)
	if speaker.begins_with("Rachel"):
		return Color(0.62, 0.8, 1.0, 1.0)
	if speaker.begins_with("Samuel"):
		return Color(1.0, 0.86, 0.48, 1.0)
	if speaker.begins_with("Aby"):
		return Color(0.58, 0.95, 0.72, 1.0)
	if speaker.begins_with("Homeroom Teacher") or speaker.begins_with("Teacher"):
		return Color(0.95, 0.88, 0.66, 1.0)
	if speaker.begins_with("Memory Fragment"):
		return Color(0.58, 0.92, 1.0, 1.0)
	return Color(0.94, 0.94, 0.96, 1.0)
