extends CharacterBody2D
class_name OpponentBase

signal hp_changed(current_hp: int, max_hp: int)
signal opponent_downed(opponent_id: String, display_name: String)

enum State { IDLE, CHASE, WINDUP, RECOVER, HURT, STAGGERED, DOWNED, RESOLVED }

@export var opponent_id: String = "second_sister"
@export var display_name: String = "2nd Sister"
@export var max_hp: int = 100
@export var move_speed: float = 100.0
@export var attack_range: float = 28.0
@export var attack_damage: int = 14

var current_hp: int
var state: State = State.IDLE
var state_timer: float = 0.0
var is_active: bool = false
var target: Node2D = null
var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")

@onready var visual: ColorRect = $Visual


func _ready() -> void:
	current_hp = max_hp
	hp_changed.emit(current_hp, max_hp)
	target = get_tree().get_first_node_in_group("player")


func start_combat() -> void:
	is_active = true
	if state == State.IDLE and target:
		state = State.CHASE


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravity * delta

	if not is_active and state != State.DOWNED and state != State.RESOLVED:
		velocity.x = 0.0
		move_and_slide()
		return

	match state:
		State.IDLE:
			velocity.x = 0.0
		State.CHASE:
			_process_chase()
		State.WINDUP:
			velocity.x = 0.0
			state_timer -= delta
			if state_timer <= 0.0:
				_strike_target()
		State.RECOVER, State.HURT, State.STAGGERED:
			velocity.x = move_toward(velocity.x, 0.0, 380.0 * delta)
			state_timer -= delta
			if state_timer <= 0.0:
				state = State.CHASE
				visual.color = Color(0.9, 0.35, 0.4)
		State.DOWNED, State.RESOLVED:
			velocity.x = 0.0

	move_and_slide()


func _process_chase() -> void:
	if not target:
		state = State.IDLE
		return
	var dx := target.global_position.x - global_position.x
	if absf(dx) <= attack_range:
		state = State.WINDUP
		state_timer = 0.45
		visual.color = Color(1.0, 0.85, 0.25)
	else:
		velocity.x = sign(dx) * move_speed
		visual.color = Color(0.9, 0.35, 0.4)


func _strike_target() -> void:
	if target and absf(target.global_position.x - global_position.x) <= attack_range + 10.0:
		if target.has_method("take_damage"):
			var kb_dir := signf(target.global_position.x - global_position.x)
			target.take_damage(attack_damage, Vector2(kb_dir * 120.0, -40.0), self)
	state = State.RECOVER
	state_timer = 0.65
	visual.color = Color(0.9, 0.35, 0.4)


func take_damage(amount: int, knockback: Vector2 = Vector2.ZERO) -> void:
	if state == State.DOWNED or state == State.RESOLVED:
		return
	var final_dmg := int(amount * 1.5) if state == State.STAGGERED else amount
	current_hp = max(0, current_hp - final_dmg)
	hp_changed.emit(current_hp, max_hp)
	velocity = knockback
	if current_hp == 0:
		state = State.DOWNED
		visual.color = Color(0.55, 0.55, 0.6)
		opponent_downed.emit(opponent_id, display_name)
	else:
		state = State.HURT
		state_timer = 0.2
		visual.color = Color(1.0, 1.0, 1.0)


func on_parried(knockback: Vector2) -> void:
	if state == State.DOWNED or state == State.RESOLVED:
		return
	velocity = knockback
	state = State.STAGGERED
	state_timer = 1.1
	visual.color = Color(0.5, 0.85, 1.0)


func resolve_choice(spared: bool) -> void:
	state = State.RESOLVED
	GameState.record_choice(opponent_id, spared)
	if spared:
		visual.color = Color(0.45, 0.85, 1.0)
	else:
		queue_free()
