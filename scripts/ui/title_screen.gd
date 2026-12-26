extends Control

@onready var play_button: Button = $Center/VBox/Buttons/PlayButton
@onready var skip_prologue_button: Button = $Center/VBox/Buttons/SkipPrologueButton
@onready var controls_button: Button = $Center/VBox/Buttons/ControlsButton
@onready var quit_button: Button = $Center/VBox/Buttons/QuitButton
@onready var controls_panel: PanelContainer = $ControlsPanel
@onready var close_controls_button: Button = $ControlsPanel/VBox/CloseButton


func _ready() -> void:
	controls_panel.visible = false
	play_button.pressed.connect(_on_play_pressed)
	skip_prologue_button.pressed.connect(_on_skip_prologue_pressed)
	controls_button.pressed.connect(func() -> void: controls_panel.visible = true)
	close_controls_button.pressed.connect(func() -> void: controls_panel.visible = false)
	quit_button.pressed.connect(func() -> void: get_tree().quit())
	play_button.grab_focus()


func _on_play_pressed() -> void:
	GameState.reset_run()
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _on_skip_prologue_pressed() -> void:
	GameState.reset_run()
	GameState.prologue_completed = true
	get_tree().change_scene_to_file("res://scenes/main.tscn")
