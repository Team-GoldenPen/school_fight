extends Control

@onready var diorama: Node2D = $Diorama
@onready var evan_hero: Sprite2D = $Diorama/EvanHero
@onready var title_label: Label = $Center/VBox/TitleLabel
@onready var continue_button: Button = $Center/VBox/Buttons/ContinueButton
@onready var play_button: Button = $Center/VBox/Buttons/PlayButton
@onready var skip_prologue_button: Button = $Center/VBox/Buttons/SkipPrologueButton
@onready var controls_button: Button = $Center/VBox/Buttons/ControlsButton
@onready var quit_button: Button = $Center/VBox/Buttons/QuitButton
@onready var controls_panel: PanelContainer = $ControlsPanel
@onready var close_controls_button: Button = $ControlsPanel/VBox/CloseButton
@onready var fade_overlay: ColorRect = $FadeOverlay

var _time: float = 0.0
var _evan_anim_timer: float = 0.0
var _launching: bool = false


func _ready() -> void:
	_apply_pixel_theme()
	controls_panel.visible = false
	fade_overlay.visible = false

	continue_button.pressed.connect(_on_continue_pressed)
	play_button.pressed.connect(_on_play_pressed)
	skip_prologue_button.pressed.connect(_on_skip_prologue_pressed)
	controls_button.pressed.connect(func() -> void:
		SfxManager.play_ui_confirm()
		controls_panel.visible = true
		close_controls_button.grab_focus()
	)
	close_controls_button.pressed.connect(func() -> void:
		SfxManager.play_ui_cancel()
		controls_panel.visible = false
		controls_button.grab_focus()
	)
	quit_button.pressed.connect(func() -> void: get_tree().quit())

	if GameState.has_save():
		continue_button.text = "CONTINUE (%s)" % GameState.get_save_summary()
		continue_button.visible = true
		continue_button.grab_focus()
	else:
		continue_button.visible = false
		play_button.grab_focus()

	_spawn_title_atmosphere()
	SfxManager.start_calm_bgm()


func _apply_pixel_theme() -> void:
	controls_panel.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.05, 0.05, 0.1, 0.96), Color(0.84, 0.74, 0.48, 0.95), 10, 8))
	UiTheme.style_button(continue_button, Color(0.45, 0.92, 0.74, 1.0))
	UiTheme.style_button(play_button, Color(0.92, 0.78, 0.44, 1.0))
	UiTheme.style_button(skip_prologue_button, Color(0.76, 0.82, 0.96, 1.0))
	UiTheme.style_button(controls_button)
	UiTheme.style_button(quit_button, Color(0.9, 0.46, 0.48, 1.0))
	UiTheme.style_button(close_controls_button)


func _spawn_title_atmosphere() -> void:
	ContactShadow.attach(diorama, evan_hero, 238.0, 14.0)

	var motes := CPUParticles2D.new()
	motes.position = Vector2(240.0, 140.0)
	motes.amount = 32
	motes.lifetime = 5.2
	motes.preprocess = 4.0
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.emission_rect_extents = Vector2(235.0, 95.0)
	motes.direction = Vector2(0.3, -0.4)
	motes.spread = 35.0
	motes.gravity = Vector2.ZERO
	motes.initial_velocity_min = 5.0
	motes.initial_velocity_max = 14.0
	motes.scale_amount_min = 1.0
	motes.scale_amount_max = 2.4
	motes.color = Color(0.84, 0.9, 1.0, 0.6)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	motes.material = mat
	var grad := Gradient.new()
	grad.add_point(0.0, Color(1, 1, 1, 0.0))
	grad.add_point(0.3, Color(1, 1, 1, 1.0))
	grad.add_point(1.0, Color(1, 1, 1, 0.0))
	motes.color_ramp = grad
	diorama.add_child(motes)
	motes.emitting = true


func _process(delta: float) -> void:
	_time += delta
	_evan_anim_timer += delta
	if _evan_anim_timer >= 0.16:
		_evan_anim_timer -= 0.16
		evan_hero.frame = (evan_hero.frame + 1) % evan_hero.hframes
	diorama.position.x = sin(_time * 0.45) * 4.0
	title_label.modulate = Color(1.0, 0.97 + sin(_time * 1.8) * 0.03, 0.92 + sin(_time * 1.8) * 0.05, 1.0)


func _on_continue_pressed() -> void:
	if _launching:
		return
	SfxManager.play_ui_confirm()
	if GameState.load_run():
		_fade_to_main()


func _on_play_pressed() -> void:
	SfxManager.play_ui_confirm()
	_launch_new_game(false)


func _on_skip_prologue_pressed() -> void:
	SfxManager.play_ui_confirm()
	_launch_new_game(true)


func _launch_new_game(skip_prologue: bool) -> void:
	if _launching:
		return
	GameState.reset_run()
	GameState.prologue_completed = skip_prologue
	GameState.current_stage_name = "tier_1" if skip_prologue else "prologue_flashback"
	_fade_to_main()


func _fade_to_main() -> void:
	_launching = true
	fade_overlay.color = Color(0.02, 0.02, 0.04, 0.0)
	fade_overlay.visible = true
	var tw := create_tween()
	tw.tween_property(fade_overlay, "color:a", 1.0, 0.3)
	await tw.finished
	get_tree().change_scene_to_file("res://scenes/main.tscn")
