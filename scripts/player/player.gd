extends CharacterBody2D
class_name Player

signal hp_changed(current_hp: int, max_hp: int)
signal stamina_changed(current_stamina: float, max_stamina: float)
signal player_died

const FRAME_SIZE := Vector2i(48, 48)
const ANIM_SPECS := {
	"idle": {"tex": preload("res://assets/sprites/player/idle.png"), "frames": 4, "fps": 7.0, "loop": true, "start": 0},
	"run": {"tex": preload("res://assets/sprites/player/run.png"), "frames": 4, "fps": 11.0, "loop": true, "start": 0},
	"jump": {"tex": preload("res://assets/sprites/player/jump.png"), "frames": 2, "fps": 0.0, "loop": false, "start": 0},
	"attack_light": {"tex": preload("res://assets/sprites/player/attack_light.png"), "frames": 3, "fps": 15.0, "loop": false, "start": 0},
	"attack_heavy": {"tex": preload("res://assets/sprites/player/attack_heavy.png"), "frames": 4, "fps": 12.0, "loop": false, "start": 0},
	"block": {"tex": preload("res://assets/sprites/player/block.png"), "frames": 2, "fps": 10.0, "loop": false, "start": 0},
	"hurt": {"tex": preload("res://assets/sprites/player/hurt_downed.png"), "frames": 1, "fps": 8.0, "loop": false, "start": 0},
	"downed": {"tex": preload("res://assets/sprites/player/hurt_downed.png"), "frames": 2, "fps": 6.0, "loop": false, "start": 1},
}

static var _cached_frames: SpriteFrames = null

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
var is_attacking: bool = false
var is_dead: bool = false
var can_move: bool = false
var attack_cooldown: float = 0.0
var dash_timer: float = 0.0
var hurt_timer: float = 0.0
var shake_intensity: float = 0.0
var _active_attack_anim: String = ""
var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")

@onready var visual: AnimatedSprite2D = $Visual
@onready var hitbox: Area2D = $Hitbox
@onready var camera: Camera2D = $Camera2D


func _ready() -> void:
	current_hp = max_hp
	current_stamina = max_stamina
	hitbox.monitoring = false
	visual.sprite_frames = _get_sprite_frames()
	visual.play("idle")
	hp_changed.emit(current_hp, max_hp)
	stamina_changed.emit(current_stamina, max_stamina)


static func _get_sprite_frames() -> SpriteFrames:
	if _cached_frames != null:
		return _cached_frames
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	for anim_name in ANIM_SPECS:
		var spec: Dictionary = ANIM_SPECS[anim_name]
		var tex: Texture2D = spec["tex"]
		var count: int = spec["frames"]
		var start_idx: int = spec["start"]
		sf.add_animation(anim_name)
		sf.set_animation_speed(anim_name, spec["fps"])
		sf.set_animation_loop(anim_name, spec["loop"])
		for i in range(count):
			var atlas := AtlasTexture.new()
			atlas.atlas = tex
			atlas.region = Rect2((start_idx + i) * FRAME_SIZE.x, 0, FRAME_SIZE.x, FRAME_SIZE.y)
			sf.add_frame(anim_name, atlas)
	_cached_frames = sf
	return sf


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravity * delta

	_update_camera_shake(delta)

	if is_dead:
		velocity.x = move_toward(velocity.x, 0.0, 420.0 * delta)
		_update_animation()
		move_and_slide()
		return

	if hurt_timer > 0.0:
		hurt_timer -= delta
		velocity.x = move_toward(velocity.x, 0.0, 420.0 * delta)
		_update_animation()
		move_and_slide()
		return

	if not can_move:
		velocity.x = 0.0
		_update_animation()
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
		if current_stamina < max_stamina:
			current_stamina = minf(max_stamina, current_stamina + stamina_regen * delta)
			stamina_changed.emit(current_stamina, max_stamina)

	if Input.is_action_just_pressed("dash") and not is_dashing and current_stamina >= 20.0:
		_spend_stamina(20.0)
		is_dashing = true
		is_invulnerable = true
		is_attacking = false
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
		_perform_attack("attack_light", light_damage, 0.26, 95.0, 0.04)
	elif Input.is_action_just_pressed("attack_heavy") and attack_cooldown <= 0.0 and current_stamina >= 25.0:
		_spend_stamina(25.0)
		_perform_attack("attack_heavy", heavy_damage, 0.5, 190.0, 0.08)

	_update_visual_color()
	_update_animation()
	move_and_slide()


func _perform_attack(anim_name: String, damage: int, cooldown: float, knockback: float, hitstop: float) -> void:
	attack_cooldown = cooldown
	is_attacking = true
	_active_attack_anim = anim_name
	visual.play(anim_name)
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
	await get_tree().create_timer(maxf(0.05, cooldown - 0.12)).timeout
	is_attacking = false


func take_damage(amount: int, knockback: Vector2 = Vector2.ZERO, attacker: Node2D = null) -> void:
	if is_invulnerable or is_dead:
		return

	# Perfect parry if blocked within the first 0.18s of holding block
	if is_blocking and block_elapsed <= 0.18:
		_trigger_camera_shake(4.0)
		visual.modulate = Color(1.3, 1.3, 0.6)
		if attacker and attacker.has_method("on_parried"):
			attacker.on_parried(Vector2(-facing * 140.0, -40.0))
		return

	var final_damage := int(ceil(amount * 0.25)) if is_blocking else amount
	if is_blocking:
		_spend_stamina(12.0)
	else:
		is_attacking = false
		hurt_timer = 0.16
		velocity = knockback
		_trigger_camera_shake(4.0)

	current_hp = max(0, current_hp - final_damage)
	hp_changed.emit(current_hp, max_hp)
	_flash_hurt()
	if current_hp == 0 and not is_dead:
		is_dead = true
		can_move = false
		player_died.emit()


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
	visual.modulate = Color(1.0, 0.4, 0.4)
	await get_tree().create_timer(0.1).timeout
	_update_visual_color()


func _update_visual_color() -> void:
	if is_dashing:
		visual.modulate = Color(0.65, 1.0, 1.0, 0.8)
	elif is_blocking:
		visual.modulate = Color(0.8, 0.9, 1.0)
	else:
		visual.modulate = Color.WHITE


func _update_animation() -> void:
	visual.flip_h = (facing < 0)
	if is_dead:
		if visual.animation != "downed":
			visual.play("downed")
		return
	if hurt_timer > 0.0:
		if visual.animation != "hurt":
			visual.play("hurt")
		return
	if is_attacking:
		if visual.animation != _active_attack_anim:
			visual.play(_active_attack_anim)
		return
	if is_blocking:
		if visual.animation != "block":
			visual.play("block")
		return
	if not is_on_floor():
		if visual.animation != "jump":
			visual.play("jump")
		visual.frame = 0 if velocity.y < 0.0 else 1
		return
	if is_dashing or absf(velocity.x) > 5.0:
		if visual.animation != "run":
			visual.play("run")
	else:
		if visual.animation != "idle":
			visual.play("idle")
