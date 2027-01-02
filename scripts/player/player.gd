extends CharacterBody2D
class_name Player

signal hp_changed(current_hp: int, max_hp: int)
signal stamina_changed(current_stamina: float, max_stamina: float)
signal combo_changed(count: int)
signal action_performed(action_name: String)
signal impact_fx_requested(world_pos: Vector2, fx_type: String)
signal player_died

const FRAME_SIZE := Vector2i(48, 48)
const ANIM_SPECS := {
	"idle": {"tex": preload("res://assets/sprites/player/idle.png"), "frames": 4, "fps": 7.0, "loop": true, "start": 0},
	"run": {"tex": preload("res://assets/sprites/player/run.png"), "frames": 4, "fps": 11.0, "loop": true, "start": 0},
	"dash": {"tex": preload("res://assets/sprites/player/dash.png"), "frames": 4, "fps": 24.0, "loop": false, "start": 0},
	"air_dash": {"tex": preload("res://assets/sprites/player/air_dash.png"), "frames": 4, "fps": 24.0, "loop": false, "start": 0},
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
@export var stamina_regen: float = 28.0
@export var move_speed: float = 155.0
@export var ground_accel: float = 1450.0
@export var ground_friction: float = 1600.0
@export var air_accel: float = 1000.0
@export var air_friction: float = 450.0
@export var jump_velocity: float = -275.0
@export var fall_gravity_mult: float = 1.35
@export var dash_speed: float = 315.0
@export var dash_cooldown_time: float = 0.24
@export var light_damage: int = 15
@export var heavy_damage: int = 32
@export var special_damage: int = 22

var current_hp: int
var current_stamina: float
var facing: int = 1
var is_blocking: bool = false
var block_elapsed: float = 0.0
var is_dashing: bool = false
var _dash_is_air: bool = false
var is_invulnerable: bool = false
var is_attacking: bool = false
var is_dead: bool = false
var can_move: bool = false
var attack_cooldown: float = 0.0
var dash_timer: float = 0.0
var dash_cooldown: float = 0.0
var coyote_timer: float = 0.0
var jump_buffer_timer: float = 0.0
var stamina_regen_delay: float = 0.0
var hurt_timer: float = 0.0
var shake_intensity: float = 0.0
var _target_zoom: float = 1.0
var _afterimage_timer: float = 0.0
var _was_on_floor: bool = true
var combo_step: int = 0
var combo_reset_timer: float = 0.0
var hit_combo: int = 0
var hit_combo_timer: float = 0.0
var _counter_timer: float = 0.0
var _can_jump_cancel: bool = false
var _buffered_action: String = ""
var _buffer_timer: float = 0.0
var _attack_token: int = 0
var _active_attack_anim: String = ""
var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")

@onready var visual: AnimatedSprite2D = $Visual
@onready var hitbox: Area2D = $Hitbox
@onready var camera: Camera2D = $Camera2D


func _ready() -> void:
	max_hp += GameState.bonus_max_hp
	stamina_regen += GameState.bonus_stamina_regen
	light_damage += GameState.bonus_damage
	heavy_damage += GameState.bonus_damage
	special_damage += GameState.bonus_damage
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
	_apply_gravity(delta)
	_update_camera_shake(delta)

	if is_dead:
		velocity.x = move_toward(velocity.x, 0.0, 480.0 * delta)
		_update_animation()
		move_and_slide()
		return

	if hurt_timer > 0.0:
		hurt_timer -= delta
		velocity.x = move_toward(velocity.x, 0.0, 520.0 * delta)
		_update_animation()
		move_and_slide()
		return

	if not can_move:
		velocity.x = move_toward(velocity.x, 0.0, ground_friction * delta)
		_update_animation()
		move_and_slide()
		return

	_tick_timers(delta)
	_capture_action_buffer()
	_handle_block(delta)
	_handle_dash()
	_handle_horizontal_movement(delta)
	_handle_jump()
	_handle_attacks()

	_update_visual_color()
	_update_animation()
	move_and_slide()


func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		coyote_timer = 0.1
		return
	coyote_timer = maxf(0.0, coyote_timer - delta)
	var mult := fall_gravity_mult if velocity.y > 0.0 else 1.0
	velocity.y += gravity * mult * delta


func _tick_timers(delta: float) -> void:
	if attack_cooldown > 0.0:
		attack_cooldown -= delta
	if dash_cooldown > 0.0:
		dash_cooldown -= delta
	if jump_buffer_timer > 0.0:
		jump_buffer_timer -= delta
	if stamina_regen_delay > 0.0:
		stamina_regen_delay -= delta
	if _buffer_timer > 0.0:
		_buffer_timer -= delta
		if _buffer_timer <= 0.0:
			_buffered_action = ""
	if combo_reset_timer > 0.0:
		combo_reset_timer -= delta
		if combo_reset_timer <= 0.0:
			combo_step = 0
	if hit_combo_timer > 0.0:
		hit_combo_timer -= delta
		if hit_combo_timer <= 0.0:
			hit_combo = 0
			combo_changed.emit(0)
	if _counter_timer > 0.0:
		_counter_timer -= delta
	if dash_timer > 0.0:
		dash_timer -= delta
		_afterimage_timer -= delta
		if _afterimage_timer <= 0.0:
			_afterimage_timer = 0.036
			Afterimage.spawn_from_animated(get_parent(), visual, Color(0.52, 0.92, 1.0, 0.58), 0.2)
		if dash_timer <= 0.0:
			is_dashing = false
			is_invulnerable = false
	var on_floor_now := is_on_floor()
	if on_floor_now and not _was_on_floor:
		DustPuff.spawn(get_parent(), global_position + Vector2(0.0, -1.0), 0.0, 8, Color(0.86, 0.84, 0.78, 0.68))
	_was_on_floor = on_floor_now


func _capture_action_buffer() -> void:
	if Input.is_action_just_pressed("dash"):
		_buffered_action = "dash"
		_buffer_timer = 0.15
	elif Input.is_action_just_pressed("attack_light"):
		_buffered_action = "light"
		_buffer_timer = 0.15
	elif Input.is_action_just_pressed("attack_heavy"):
		_buffered_action = "heavy"
		_buffer_timer = 0.15
	elif Input.is_action_just_pressed("attack_special"):
		_buffered_action = "special"
		_buffer_timer = 0.15


func _handle_block(delta: float) -> void:
	var wants_block := Input.is_action_pressed("block") and not is_dashing and not is_attacking and current_stamina > 5.0
	if wants_block:
		if not is_blocking:
			block_elapsed = 0.0
			action_performed.emit("block")
		block_elapsed += delta
		is_blocking = true
	else:
		is_blocking = false
		block_elapsed = 0.0
		if stamina_regen_delay <= 0.0 and current_stamina < max_stamina:
			current_stamina = minf(max_stamina, current_stamina + stamina_regen * delta)
			stamina_changed.emit(current_stamina, max_stamina)


func _handle_dash() -> void:
	if _buffered_action != "dash":
		return
	if is_dashing or dash_cooldown > 0.0 or current_stamina < 20.0:
		return

	_buffered_action = ""
	_buffer_timer = 0.0
	_spend_stamina(20.0)
	_attack_token += 1
	hitbox.monitoring = false
	is_attacking = false
	attack_cooldown = 0.0
	is_dashing = true
	_dash_is_air = not is_on_floor()
	is_invulnerable = true
	dash_timer = 0.16
	dash_cooldown = dash_cooldown_time
	var input_dir := Input.get_axis("move_left", "move_right")
	if input_dir != 0.0:
		facing = int(sign(input_dir))
		hitbox.position.x = facing * 18.0
	velocity.x = facing * dash_speed
	if not is_on_floor():
		velocity.y = minf(velocity.y, 0.0)
	SfxManager.play_dash()
	action_performed.emit("dash")
	_afterimage_timer = 0.0
	Afterimage.spawn_from_animated(get_parent(), visual, Color(0.52, 0.92, 1.0, 0.68), 0.22)
	DustPuff.spawn(get_parent(), global_position + Vector2(-facing * 6.0, -2.0), -facing, 8, Color(0.82, 0.92, 1.0, 0.72))
	HitSparks.spawn(get_parent(), global_position + Vector2(0, -4), Color(0.75, 0.85, 0.95), 6)


func _handle_horizontal_movement(delta: float) -> void:
	if is_dashing:
		return
	var dir := Input.get_axis("move_left", "move_right")
	if dir != 0.0 and not is_attacking:
		facing = int(sign(dir))
		hitbox.position.x = facing * 18.0
	var max_spd := move_speed * (0.45 if is_blocking else (0.55 if is_attacking else 1.0))
	var accel := ground_accel if is_on_floor() else air_accel
	var friction := ground_friction if is_on_floor() else air_friction
	if dir != 0.0:
		velocity.x = move_toward(velocity.x, dir * max_spd, accel * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)


func _handle_jump() -> void:
	if Input.is_action_just_pressed("jump"):
		jump_buffer_timer = 0.12
	if jump_buffer_timer > 0.0 and (coyote_timer > 0.0 or _can_jump_cancel) and not is_dashing:
		if _can_jump_cancel:
			_can_jump_cancel = false
			_attack_token += 1
			hitbox.monitoring = false
			is_attacking = false
			attack_cooldown = 0.0
		velocity.y = jump_velocity
		coyote_timer = 0.0
		jump_buffer_timer = 0.0
		SfxManager.play_jump()
		DustPuff.spawn(get_parent(), global_position + Vector2(0.0, -1.0), 0.0, 6)
		action_performed.emit("jump")
	if Input.is_action_just_released("jump") and velocity.y < -90.0:
		velocity.y *= 0.55


func _handle_attacks() -> void:
	if attack_cooldown > 0.0 or is_dashing or _buffered_action.is_empty():
		return
	match _buffered_action:
		"light":
			_buffered_action = ""
			_buffer_timer = 0.0
			combo_step = (combo_step % 3) + 1
			combo_reset_timer = 0.55
			action_performed.emit("light")
			match combo_step:
				1:
					_perform_attack("attack_light", light_damage - 3, 0.18, Vector2(facing * 75.0, -25.0), 0.03, 45.0)
				2:
					_perform_attack("attack_light", light_damage, 0.2, Vector2(facing * 95.0, -35.0), 0.04, 60.0)
				3:
					combo_step = 0
					_perform_attack("attack_heavy", light_damage + 7, 0.32, Vector2(facing * 175.0, -70.0), 0.07, 90.0)
		"heavy":
			if current_stamina < 25.0:
				return
			_buffered_action = ""
			_buffer_timer = 0.0
			_spend_stamina(25.0)
			action_performed.emit("heavy")
			_perform_attack("attack_heavy", heavy_damage, 0.44, Vector2(facing * 195.0, -75.0), 0.08, 75.0)
		"special":
			if current_stamina < 20.0:
				return
			_buffered_action = ""
			_buffer_timer = 0.0
			_spend_stamina(20.0)
			action_performed.emit("special")
			if is_on_floor():
				_perform_attack("attack_heavy", special_damage, 0.38, Vector2(facing * 95.0, -210.0), 0.06, 175.0)
			else:
				velocity.y = 240.0
				_perform_attack("attack_heavy", special_damage + 4, 0.4, Vector2(facing * 150.0, 120.0), 0.07, 95.0)


func _perform_attack(anim_name: String, damage: int, cooldown: float, knockback: Vector2, hitstop: float, lunge_speed: float) -> void:
	_attack_token += 1
	var my_token := _attack_token
	attack_cooldown = cooldown
	is_attacking = true
	_active_attack_anim = anim_name
	velocity.x = facing * lunge_speed
	visual.play(anim_name)
	hitbox.monitoring = true
	var is_heavy_swing := anim_name == "attack_heavy"
	var arc_color := Color(1.0, 0.86, 0.42, 0.95) if is_heavy_swing else Color(0.88, 0.96, 1.0, 0.88)
	var arc_tilt := -0.65 if knockback.y <= -180.0 else (0.55 if knockback.y >= 100.0 else -0.15)
	SlashArc.spawn(get_parent(), global_position + Vector2(facing * 12.0, -18.0), facing, arc_color, 22.0 if is_heavy_swing else 17.0, arc_tilt, 0.16 if is_heavy_swing else 0.12)
	if is_heavy_swing:
		Afterimage.spawn_from_animated(get_parent(), visual, Color(1.0, 0.86, 0.45, 0.55), 0.2)

	var combo_mult := 1.0 + minf(0.3, hit_combo * 0.1)
	var counter_mult := 1.25 if _counter_timer > 0.0 else 1.0
	var final_damage := int(round(damage * combo_mult * counter_mult))

	var hit_bodies: Array[Node] = []
	var any_hit := false
	var active_elapsed := 0.0
	while active_elapsed < 0.11:
		await get_tree().physics_frame
		if my_token != _attack_token or is_dead:
			return
		active_elapsed += get_physics_process_delta_time()
		for body in hitbox.get_overlapping_bodies():
			if body is OpponentBase and body.state != OpponentBase.State.RESOLVED and not hit_bodies.has(body) and body.has_method("take_damage"):
				hit_bodies.append(body)
				body.take_damage(final_damage, knockback)
				any_hit = true
		if any_hit:
			break

	if my_token != _attack_token or is_dead:
		return

	if any_hit:
		_counter_timer = 0.0
		hit_combo += 1
		hit_combo_timer = 2.2
		combo_changed.emit(hit_combo)
		if knockback.y <= -180.0:
			_can_jump_cancel = true
		var is_heavy_hit := final_damage >= 20
		SfxManager.play_hit(is_heavy_hit)
		HitSparks.spawn(get_parent(), hitbox.global_position, Color(1.0, 0.9, 0.4) if is_heavy_hit else Color.WHITE, 16 if is_heavy_hit else 8)
		_trigger_camera_shake(2.8 if not is_heavy_hit else 6.0)
		if is_heavy_hit:
			_zoom_punch(1.065)
			impact_fx_requested.emit(hitbox.global_position, "heavy")
		await _apply_hitstop(hitstop)
		if my_token != _attack_token or is_dead:
			return

	hitbox.monitoring = false
	var recovery := maxf(0.04, cooldown - 0.11)
	await get_tree().create_timer(recovery).timeout
	if my_token == _attack_token:
		is_attacking = false
		_can_jump_cancel = false


func take_damage(amount: int, knockback: Vector2 = Vector2.ZERO, attacker: Node2D = null, guard_break: bool = false) -> void:
	if is_invulnerable or is_dead:
		return

	# Perfect parry if blocked within the first 0.18s of holding block (even counters guard-breaks!)
	if is_blocking and block_elapsed <= 0.18:
		_counter_timer = 1.4
		current_stamina = minf(max_stamina, current_stamina + 15.0)
		stamina_changed.emit(current_stamina, max_stamina)
		_trigger_camera_shake(5.5)
		_zoom_punch(1.08)
		SfxManager.play_parry()
		var parry_pos := global_position + Vector2(facing * 10.0, -18.0)
		HitSparks.spawn(get_parent(), parry_pos, Color(0.5, 0.95, 1.0), 18)
		SlashArc.spawn(get_parent(), parry_pos, facing, Color(0.5, 0.95, 1.0, 0.95), 24.0, 0.0, 0.18)
		impact_fx_requested.emit(parry_pos, "parry")
		visual.modulate = Color(1.3, 1.3, 0.6)
		if attacker and attacker.has_method("on_parried"):
			attacker.on_parried(Vector2(-facing * 150.0, -50.0))
		return

	var blocked := is_blocking and not guard_break and current_stamina >= 12.0
	var final_damage := int(ceil(amount * 0.25)) if blocked else (int(ceil(amount * 0.65)) if (is_blocking and guard_break) else amount)
	if blocked:
		_spend_stamina(12.0)
	else:
		_attack_token += 1
		hitbox.monitoring = false
		is_attacking = false
		is_blocking = false
		_can_jump_cancel = false
		hit_combo = 0
		hit_combo_timer = 0.0
		combo_changed.emit(0)
		hurt_timer = 0.24 if guard_break else 0.16
		velocity = knockback
		_trigger_camera_shake(5.0 if guard_break else 4.0)

	current_hp = max(0, current_hp - final_damage)
	DamagePopup.spawn(get_parent(), global_position, final_damage, Color(0.6, 0.85, 1.0) if blocked else Color(1.0, 0.35, 0.35))
	SfxManager.play_hit((not blocked) and final_damage >= 18)
	hp_changed.emit(current_hp, max_hp)
	_flash_hurt()
	if current_hp == 0 and not is_dead:
		is_dead = true
		can_move = false
		player_died.emit()


func _spend_stamina(cost: float) -> void:
	current_stamina = maxf(0.0, current_stamina - cost)
	stamina_regen_delay = 0.32
	stamina_changed.emit(current_stamina, max_stamina)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _apply_hitstop(duration: float) -> void:
	Engine.time_scale = 0.08
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0


func _trigger_camera_shake(amount: float) -> void:
	shake_intensity = maxf(shake_intensity, amount)


func _zoom_punch(zoom_level: float) -> void:
	_target_zoom = maxf(_target_zoom, zoom_level)
	camera.zoom = Vector2(_target_zoom, _target_zoom)


func _update_camera_shake(delta: float) -> void:
	if shake_intensity > 0.1:
		camera.offset = Vector2(randf_range(-shake_intensity, shake_intensity), randf_range(-shake_intensity, shake_intensity))
		shake_intensity = lerpf(shake_intensity, 0.0, 14.0 * delta)
	else:
		camera.offset = Vector2.ZERO
		shake_intensity = 0.0
	if _target_zoom > 1.001 or camera.zoom.x > 1.001:
		_target_zoom = lerpf(_target_zoom, 1.0, 9.0 * delta)
		var z := lerpf(camera.zoom.x, 1.0, 10.0 * delta)
		camera.zoom = Vector2(z, z)
	else:
		camera.zoom = Vector2.ONE


func _flash_hurt() -> void:
	visual.modulate = Color(1.0, 0.4, 0.4)
	await get_tree().create_timer(0.1).timeout
	_update_visual_color()


func _update_visual_color() -> void:
	if is_blocking:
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
	if is_dashing:
		var dash_anim := "air_dash" if _dash_is_air else "dash"
		if visual.animation != dash_anim:
			visual.play(dash_anim)
		return
	if not is_on_floor():
		if visual.animation != "jump":
			visual.play("jump")
		visual.frame = 0 if velocity.y < 0.0 else 1
		return
	if absf(velocity.x) > 8.0:
		if visual.animation != "run":
			visual.play("run")
	else:
		if visual.animation != "idle":
			visual.play("idle")
