extends CharacterBody2D
class_name OpponentBase

signal hp_changed(current_hp: int, max_hp: int)
signal opponent_downed(opponent_id: String, display_name: String)
signal mercy_state_changed(available: bool)

enum State { IDLE, CHASE, FOOTSIES, BLOCK, DASH, WINDUP, RECOVER, HURT, STAGGERED, DOWNED, RESOLVED }
enum AttackType { LIGHT, HEAVY, LUNGE }

@export var opponent_id: String = "tier1_classmate"
@export var display_name: String = "Classmate"
@export var max_hp: int = 100
@export var move_speed: float = 110.0
@export var dash_speed: float = 260.0
@export var attack_range: float = 28.0
@export var attack_damage: int = 14
@export_range(0.1, 1.0) var ai_skill: float = 0.6
@export var bark_half_hp: String = "Wait... you're actually strong?!"
@export var bark_low_hp: String = "Ugh... I can't keep up..."
@export var bark_parried: String = "How did you read that?!"

var current_hp: int
var state: State = State.IDLE
var pending_attack: AttackType = AttackType.LIGHT
var state_timer: float = 0.0
var dash_cooldown: float = 0.0
var lunge_cooldown: float = 0.0
var consecutive_hits: int = 0
var strafe_dir: float = 1.0
var is_active: bool = false
var is_invulnerable: bool = false
var _half_bark_shown: bool = false
var _low_bark_shown: bool = false
var _last_mercy_available: bool = false
var _bark_label: Label = null
var target: Node2D = null
var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")

@onready var visual: ColorRect = $Visual


func _ready() -> void:
	current_hp = max_hp
	hp_changed.emit(current_hp, max_hp)
	target = get_tree().get_first_node_in_group("player")
	_bark_label = Label.new()
	_bark_label.add_theme_font_size_override("font_size", 8)
	_bark_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bark_label.position = Vector2(-60.0, -52.0)
	_bark_label.custom_minimum_size = Vector2(120.0, 14.0)
	_bark_label.visible = false
	add_child(_bark_label)


func start_combat() -> void:
	is_active = true
	if state == State.IDLE and target:
		state = State.CHASE


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravity * delta

	if dash_cooldown > 0.0:
		dash_cooldown -= delta
	if lunge_cooldown > 0.0:
		lunge_cooldown -= delta

	if not is_active and state != State.DOWNED and state != State.RESOLVED:
		velocity.x = 0.0
		move_and_slide()
		return

	match state:
		State.IDLE:
			velocity.x = 0.0
		State.CHASE:
			_process_chase(delta)
		State.FOOTSIES:
			_process_footsies(delta)
		State.BLOCK:
			_process_block(delta)
		State.DASH:
			_process_dash(delta)
		State.WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 520.0 * delta)
			state_timer -= delta
			if state_timer <= 0.0:
				_strike_target()
		State.RECOVER, State.HURT, State.STAGGERED:
			velocity.x = move_toward(velocity.x, 0.0, 420.0 * delta)
			state_timer -= delta
			if state_timer <= 0.0:
				_on_recovery_done()
		State.DOWNED, State.RESOLVED:
			velocity.x = 0.0

	move_and_slide()


func _process_chase(delta: float) -> void:
	if not target:
		state = State.IDLE
		return
	var dx := target.global_position.x - global_position.x
	var dist := absf(dx)
	var dir := signf(dx)

	# React defensively if player swings nearby
	if dist <= 46.0 and _is_target_attacking() and randf() < ai_skill * 0.18:
		_choose_defensive_reaction(dir)
		return

	# Contest airborne player occasionally
	if not target.is_on_floor() and is_on_floor() and dist < 64.0 and randf() < ai_skill * 0.05:
		velocity.y = -245.0

	if dist <= attack_range:
		if randf() < 0.28:
			_enter_footsies(-dir)
		else:
			_start_attack_windup()
	elif dist >= 65.0 and dist <= 135.0 and lunge_cooldown <= 0.0 and randf() < ai_skill * 0.04:
		_start_dash_lunge(dir)
	else:
		velocity.x = move_toward(velocity.x, dir * move_speed, 950.0 * delta)
		visual.color = Color(0.9, 0.35, 0.4)


func _process_footsies(delta: float) -> void:
	if not target:
		state = State.IDLE
		return
	var dx := target.global_position.x - global_position.x
	var dist := absf(dx)
	var dir := signf(dx)
	if dist <= 46.0 and _is_target_attacking() and randf() < ai_skill * 0.25:
		_choose_defensive_reaction(dir)
		return
	velocity.x = move_toward(velocity.x, strafe_dir * move_speed * 0.75, 800.0 * delta)
	visual.color = Color(0.95, 0.5, 0.45)
	state_timer -= delta
	if state_timer <= 0.0:
		if dist <= attack_range + 8.0:
			_start_attack_windup()
		else:
			state = State.CHASE


func _process_block(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
	state_timer -= delta
	if state_timer <= 0.0:
		if target and absf(target.global_position.x - global_position.x) <= attack_range + 6.0 and randf() < ai_skill:
			pending_attack = AttackType.LIGHT
			state = State.WINDUP
			state_timer = 0.22
			visual.color = Color(1.0, 0.75, 0.25)
		else:
			state = State.CHASE
			visual.color = Color(0.9, 0.35, 0.4)


func _process_dash(delta: float) -> void:
	state_timer -= delta
	if state_timer <= 0.0:
		is_invulnerable = false
		if pending_attack == AttackType.LUNGE and target and absf(target.global_position.x - global_position.x) <= attack_range + 14.0:
			state = State.WINDUP
			state_timer = 0.2
			visual.color = Color(1.0, 0.75, 0.25)
		else:
			pending_attack = AttackType.LIGHT
			state = State.CHASE
			visual.color = Color(0.9, 0.35, 0.4)
	else:
		velocity.x = move_toward(velocity.x, velocity.x, 100.0 * delta)


func _choose_defensive_reaction(dir_to_player: float) -> void:
	if dash_cooldown <= 0.0 and randf() < 0.45:
		dash_cooldown = 0.8
		pending_attack = AttackType.LIGHT
		state = State.DASH
		is_invulnerable = true
		state_timer = 0.16
		velocity.x = -dir_to_player * dash_speed
		visual.color = Color(0.65, 0.9, 1.0)
	else:
		state = State.BLOCK
		state_timer = 0.38
		visual.color = Color(0.35, 0.65, 1.0)


func _enter_footsies(away_dir: float) -> void:
	state = State.FOOTSIES
	strafe_dir = away_dir if randf() < 0.7 else -away_dir
	state_timer = randf_range(0.22, 0.42)


func _start_dash_lunge(dir: float) -> void:
	lunge_cooldown = 1.6
	pending_attack = AttackType.LUNGE
	state = State.DASH
	is_invulnerable = false
	state_timer = 0.2
	velocity.x = dir * (dash_speed * 0.95)
	visual.color = Color(1.0, 0.6, 0.25)


func _start_attack_windup() -> void:
	if randf() < 0.38:
		pending_attack = AttackType.HEAVY
		state_timer = 0.48
		visual.color = Color(1.0, 0.85, 0.2)
	else:
		pending_attack = AttackType.LIGHT
		state_timer = 0.25
		visual.color = Color(1.0, 0.65, 0.25)
	state = State.WINDUP


func _strike_target() -> void:
	var dmg := attack_damage
	var kb_force := 120.0
	var recover_time := 0.42
	if pending_attack == AttackType.HEAVY:
		dmg = int(round(attack_damage * 1.3))
		kb_force = 195.0
		recover_time = 0.62
	elif pending_attack == AttackType.LUNGE:
		dmg = int(round(attack_damage * 1.1))
		kb_force = 155.0
		recover_time = 0.48

	if target and absf(target.global_position.x - global_position.x) <= attack_range + 12.0:
		if target.has_method("take_damage"):
			var kb_dir := signf(target.global_position.x - global_position.x)
			target.take_damage(dmg, Vector2(kb_dir * kb_force, -45.0), self)

	consecutive_hits = 0
	state = State.RECOVER
	state_timer = recover_time
	visual.color = Color(0.9, 0.35, 0.4)


func _on_recovery_done() -> void:
	if consecutive_hits >= 3 and target:
		consecutive_hits = 0
		_choose_defensive_reaction(signf(target.global_position.x - global_position.x))
		return
	if randf() < 0.35 and target:
		_enter_footsies(-signf(target.global_position.x - global_position.x))
	else:
		state = State.CHASE
		visual.color = Color(0.9, 0.35, 0.4)
	_emit_mercy_if_changed()


func _is_target_attacking() -> bool:
	return target != null and "is_attacking" in target and bool(target.is_attacking)


func take_damage(amount: int, knockback: Vector2 = Vector2.ZERO) -> void:
	if state == State.DOWNED or state == State.RESOLVED or is_invulnerable:
		return

	var final_dmg := amount
	if state == State.BLOCK:
		final_dmg = int(ceil(amount * 0.25))
		velocity = Vector2(knockback.x * 0.3, 0.0)
	elif state == State.STAGGERED:
		final_dmg = int(amount * 1.5)
		velocity = knockback
	else:
		velocity = knockback

	current_hp = max(0, current_hp - final_dmg)
	var popup_color := Color(0.55, 0.85, 1.0) if state == State.BLOCK else (Color(1.0, 0.85, 0.3) if state == State.STAGGERED else Color.WHITE)
	DamagePopup.spawn(get_parent(), global_position, final_dmg, popup_color)
	hp_changed.emit(current_hp, max_hp)

	if not _half_bark_shown and current_hp > 0 and current_hp <= int(ceil(max_hp * 0.5)):
		_half_bark_shown = true
		_show_bark(bark_half_hp)
	if not _low_bark_shown and current_hp > 0 and current_hp <= int(ceil(max_hp * 0.25)):
		_low_bark_shown = true
		_show_bark(bark_low_hp)

	if current_hp == 0:
		state = State.DOWNED
		visual.color = Color(0.55, 0.55, 0.6)
		_emit_mercy_if_changed()
		opponent_downed.emit(opponent_id, display_name)
		return

	if state == State.BLOCK:
		visual.color = Color(0.55, 0.85, 1.0)
		_emit_mercy_if_changed()
		return

	consecutive_hits += 1
	state = State.HURT
	state_timer = 0.18
	visual.color = Color(1.0, 1.0, 1.0)
	_emit_mercy_if_changed()


func on_parried(knockback: Vector2) -> void:
	if state == State.DOWNED or state == State.RESOLVED:
		return
	velocity = knockback
	consecutive_hits = 0
	state = State.STAGGERED
	state_timer = 1.1
	visual.color = Color(0.5, 0.85, 1.0)
	DamagePopup.spawn(get_parent(), global_position, 0, Color(0.5, 0.95, 1.0))
	_show_bark(bark_parried)
	_emit_mercy_if_changed()


func can_offer_mercy() -> bool:
	if not is_active or state == State.DOWNED or state == State.RESOLVED:
		return false
	return state == State.STAGGERED or current_hp <= int(ceil(max_hp * 0.25))


func _emit_mercy_if_changed() -> void:
	var avail := can_offer_mercy()
	if avail != _last_mercy_available:
		_last_mercy_available = avail
		mercy_state_changed.emit(avail)


func _show_bark(text: String) -> void:
	if text.is_empty() or not _bark_label:
		return
	_bark_label.text = text
	_bark_label.modulate = Color(1.0, 0.95, 0.75, 1.0)
	_bark_label.visible = true
	var tween := create_tween()
	tween.tween_interval(1.2)
	tween.tween_property(_bark_label, "modulate:a", 0.0, 0.4)
	tween.tween_callback(func() -> void: _bark_label.visible = false)


func resolve_choice(spared: bool) -> void:
	state = State.RESOLVED
	is_active = false
	_emit_mercy_if_changed()
	GameState.record_choice(opponent_id, spared)
	if spared:
		visual.color = Color(0.45, 0.85, 1.0)
	else:
		queue_free()
