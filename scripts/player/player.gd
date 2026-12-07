extends CharacterBody2D
class_name Player

signal hp_changed(current_hp: int, max_hp: int)
signal stamina_changed(current_stamina: float, max_stamina: float)

@export var max_hp: int = 100
@export var max_stamina: float = 100.0
@export var stamina_regen: float = 24.0
@export var move_speed: float = 140.0
@export var jump_velocity: float = -265.0
@export var dash_speed: float = 300.0
@export var light_damage: int = 15
@export var heavy_damage: int = 32

var current_hp: int
var current_stamina: float
var facing: int = 1
var is_blocking: bool = false
var block_elapsed: float = 0.0
var is_dashing: bool = false
var is_invulnerable: bool = false
var can_move: bool = false
var attack_cooldown: float = 0.0
var dash_timer: float = 0.0
var hurt_timer: float = 0.0
var shake_intensity: float = 0.0
var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")

@onready var visual: ColorRect = $Visual
@onready var hitbox: Area2D = $Hitbox
@onready var camera: Camera2D = $Camera2D


func _ready() -> void:
	current_hp = max_hp
	current_stamina = max_stamina
	hitbox.monitoring = false
	hp_changed.emit(current_hp, max_hp)
	stamina_changed.emit(current_stamina, max_stamina)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravity * delta

	_update_camera_shake(delta)

	if hurt_timer > 0.0:
		hurt_timer -= delta
		velocity.x = move_toward(velocity.x, 0.0, 420.0 * delta)
		move_and_slide()
		return

	if not can_move:
		velocity.x = 0.0
		move_and_slide()
		return

	if attack_cooldown > 0.0:
		attack_cooldown -= delta

	if dash_timer > 0.0:
		dash_timer -= delta
		if dash_timer <= 0.0:
			is_dashing = false
			is_invulnerable = false

	var wants_block := Input.is_action_pressed("block") and not is_dashing and current_stamina > 5.0
	if wants_block:
		if not is_blocking:
			block_elapsed = 0.0
		block_elapsed += delta
		is_blocking = true
	else:
		is_blocking = false
		block_elapsed = 0.0
		current_stamina = minf(max_stamina, current_stamina + stamina_regen * delta)
		stamina_changed.emit(current_stamina, max_stamina)

	if Input.is_action_just_pressed("dash") and not is_dashing and current_stamina >= 20.0:
		_spend_stamina(20.0)
		is_dashing = true
		is_invulnerable = true
		dash_timer = 0.16
		velocity.x = facing * dash_speed

	if not is_dashing:
		var dir := Input.get_axis("move_left", "move_right")
		if dir != 0.0:
			facing = int(sign(dir))
			hitbox.position.x = facing * 18.0
		var speed := move_speed * (0.45 if is_blocking else 1.0)
		velocity.x = dir * speed

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity

	if Input.is_action_just_pressed("attack_light") and attack_cooldown <= 0.0:
		_perform_attack(light_damage, 0.26, 95.0, 0.04)
	elif Input.is_action_just_pressed("attack_heavy") and attack_cooldown <= 0.0 and current_stamina >= 25.0:
		_spend_stamina(25.0)
		_perform_attack(heavy_damage, 0.5, 190.0, 0.08)

	_update_visual_color()
	move_and_slide()


func _perform_attack(damage: int, cooldown: float, knockback: float, hitstop: float) -> void:
	attack_cooldown = cooldown
	hitbox.monitoring = true
	await get_tree().physics_frame
	var hit_landed := false
	for body in hitbox.get_overlapping_bodies():
		if body is OpponentBase and body.has_method("take_damage"):
			var kb_dir := Vector2(facing, -0.25).normalized()
			body.take_damage(damage, kb_dir * knockback)
			hit_landed = true
	if hit_landed:
		_trigger_camera_shake(2.5 if damage < 25 else 5.0)
		await _apply_hitstop(hitstop)
	await get_tree().create_timer(0.1).timeout
	hitbox.monitoring = false


func take_damage(amount: int, knockback: Vector2 = Vector2.ZERO, attacker: Node2D = null) -> void:
	if is_invulnerable:
		return

	# Perfect parry if blocked within the first 0.18s of holding block
	if is_blocking and block_elapsed <= 0.18:
		_trigger_camera_shake(4.0)
		visual.color = Color(1.0, 1.0, 0.5)
		if attacker and attacker.has_method("on_parried"):
			attacker.on_parried(Vector2(-facing * 140.0, -40.0))
		return

	var final_damage := int(ceil(amount * 0.25)) if is_blocking else amount
	if is_blocking:
		_spend_stamina(12.0)
	else:
		hurt_timer = 0.16
		velocity = knockback
		_trigger_camera_shake(4.0)

	current_hp = max(0, current_hp - final_damage)
	hp_changed.emit(current_hp, max_hp)
	_flash_hurt()


func _spend_stamina(cost: float) -> void:
	current_stamina = maxf(0.0, current_stamina - cost)
	stamina_changed.emit(current_stamina, max_stamina)


func _apply_hitstop(duration: float) -> void:
	Engine.time_scale = 0.08
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0


func _trigger_camera_shake(amount: float) -> void:
	shake_intensity = maxf(shake_intensity, amount)


func _update_camera_shake(delta: float) -> void:
	if shake_intensity > 0.1:
		camera.offset = Vector2(randf_range(-shake_intensity, shake_intensity), randf_range(-shake_intensity, shake_intensity))
		shake_intensity = lerpf(shake_intensity, 0.0, 14.0 * delta)
	else:
		camera.offset = Vector2.ZERO
		shake_intensity = 0.0


func _flash_hurt() -> void:
	visual.color = Color(1.0, 0.3, 0.3)
	await get_tree().create_timer(0.1).timeout
	_update_visual_color()


func _update_visual_color() -> void:
	if is_dashing:
		visual.color = Color(0.6, 1.0, 0.9)
	elif is_blocking:
		visual.color = Color(0.4, 0.7, 1.0)
	else:
		visual.color = Color(0.25, 0.85, 0.55)
