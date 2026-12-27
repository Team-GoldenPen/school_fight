extends CharacterBody2D
class_name OpponentBase

signal hp_changed(current_hp: int, max_hp: int)
signal opponent_downed(opponent_id: String, display_name: String)
signal mercy_state_changed(available: bool)

enum State { IDLE, CHASE, FOOTSIES, BLOCK, DASH, WINDUP, RECOVER, HURT, STAGGERED, DOWNED, RESOLVED }
enum AttackType { LIGHT, HEAVY, LUNGE, GUARD_BREAK }

const FRAME_SIZE := Vector2i(48, 48)
const ANIM_SPECS := {
	"idle": {"tex": preload("res://assets/sprites/enemies/_silhouette/idle.png"), "frames": 4, "fps": 7.0, "loop": true, "start": 0},
	"run": {"tex": preload("res://assets/sprites/enemies/_silhouette/run.png"), "frames": 4, "fps": 11.0, "loop": true, "start": 0},
	"jump": {"tex": preload("res://assets/sprites/enemies/_silhouette/jump.png"), "frames": 2, "fps": 0.0, "loop": false, "start": 0},
	"attack_light": {"tex": preload("res://assets/sprites/enemies/_silhouette/attack_light.png"), "frames": 3, "fps": 15.0, "loop": false, "start": 0},
	"attack_heavy": {"tex": preload("res://assets/sprites/enemies/_silhouette/attack_heavy.png"), "frames": 4, "fps": 12.0, "loop": false, "start": 0},
	"block": {"tex": preload("res://assets/sprites/enemies/_silhouette/block.png"), "frames": 2, "fps": 10.0, "loop": false, "start": 0},
	"hurt": {"tex": preload("res://assets/sprites/enemies/_silhouette/hurt_downed.png"), "frames": 1, "fps": 8.0, "loop": false, "start": 0},
	"downed": {"tex": preload("res://assets/sprites/enemies/_silhouette/hurt_downed.png"), "frames": 2, "fps": 6.0, "loop": false, "start": 1},
}

static var _cached_frames: SpriteFrames = null

@export var opponent_id: String = "tier1_classmate"
@export var display_name: String = "Classmate"
@export var silhouette_color: Color = Color(0.9, 0.35, 0.4, 1.0)
@export var max_hp: int = 100
@export var move_speed: float = 118.0
@export var dash_speed: float = 275.0
@export var attack_range: float = 30.0
@export var attack_damage: int = 14
@export_range(0.1, 1.0) var ai_skill: float = 0.7
@export var bark_half_hp: String = "Wait... you're actually strong?!"
@export var bark_low_hp: String = "Ugh... I can't keep up..."
@export var bark_parried: String = "How did you read that?!"
@export var sprite_sheet: Texture2D = null

var current_hp: int
var state: State = State.IDLE
var pending_attack: AttackType = AttackType.LIGHT
var state_timer: float = 0.0
var dash_cooldown: float = 0.0
var lunge_cooldown: float = 0.0
var reaction_cooldown: float = 0.0
var consecutive_hits: int = 0
var strafe_dir: float = 1.0
var is_active: bool = false
var is_invulnerable: bool = false
var _half_bark_shown: bool = false
var _low_bark_shown: bool = false
var _adapt_bark_cooldown: float = 0.0
var _last_mercy_available: bool = false
var _bark_label: Label = null
var _bark_tween: Tween = null
var _telegraph_label: Label = null
var _name_label: Label = null
var _facing: int = -1
var _attack_anim_timer: float = 0.0
var _active_attack_anim: String = ""
var _sprite: Sprite2D = null
var _sprite_anim_time: float = 0.0
var _pattern_history: Array[String] = []
var _player_block_hold: float = 0.0
var _dominant_pattern: String = ""
var target: Node2D = null
var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")

@onready var visual: AnimatedSprite2D = $Visual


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


func _ready() -> void:
	current_hp = max_hp
	if visual:
		visual.sprite_frames = _get_sprite_frames()
		visual.modulate = silhouette_color
		visual.flip_h = true
		visual.play("idle")
	hp_changed.emit(current_hp, max_hp)
	_name_label = Label.new()
	_name_label.text = display_name
	_name_label.add_theme_font_size_override("font_size", 7)
	_name_label.add_theme_color_override("font_color", Color(0.95, 0.96, 1.0, 0.95))
	_name_label.add_theme_color_override("font_outline_color", Color(0.05, 0.06, 0.1, 0.95))
	_name_label.add_theme_constant_override("outline_size", 2)
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.position = Vector2(-55.0, -44.0)
	_name_label.custom_minimum_size = Vector2(110.0, 11.0)
	add_child(_name_label)
	_bark_label = Label.new()
	_bark_label.add_theme_font_size_override("font_size", 8)
	_bark_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bark_label.position = Vector2(-65.0, -64.0)
	_bark_label.custom_minimum_size = Vector2(130.0, 14.0)
	_bark_label.visible = false
	add_child(_bark_label)
	_telegraph_label = Label.new()
	_telegraph_label.add_theme_font_size_override("font_size", 8)
	_telegraph_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_telegraph_label.position = Vector2(-40.0, -54.0)
	_telegraph_label.custom_minimum_size = Vector2(80.0, 12.0)
	_telegraph_label.visible = false
	add_child(_telegraph_label)
	var found := get_tree().get_first_node_in_group("player")
	if found:
		set_target(found)
	if sprite_sheet != null:
		visual.visible = false
		_sprite = Sprite2D.new()
		_sprite.texture = sprite_sheet
		_sprite.hframes = 2
		_sprite.position = Vector2(0.0, -24.0)
		_sprite.flip_h = true
		add_child(_sprite)


func set_target(node: Node2D) -> void:
	if target and target.has_signal("action_performed") and target.action_performed.is_connected(_on_player_action):
		target.action_performed.disconnect(_on_player_action)
	target = node
	if target and target.has_signal("action_performed") and not target.action_performed.is_connected(_on_player_action):
		target.action_performed.connect(_on_player_action)


func start_combat() -> void:
	if not is_instance_valid(target):
		var found := get_tree().get_first_node_in_group("player")
		if found:
			set_target(found)
	is_active = true
	if state == State.IDLE and is_instance_valid(target):
		state = State.CHASE


func _on_player_action(action_name: String) -> void:
	if not is_active or state == State.DOWNED or state == State.RESOLVED:
		return
	_pattern_history.append(action_name)
	if _pattern_history.size() > 8:
		_pattern_history.pop_front()
	_update_dominant_pattern()

	if not is_instance_valid(target):
		return
	var dx := target.global_position.x - global_position.x
	var dist := absf(dx)
	var dir := signf(dx)

	# Immediate smart reactions on player attack startup!
	if reaction_cooldown <= 0.0 and (state == State.CHASE or state == State.FOOTSIES or state == State.RECOVER):
		if action_name == "light" and dist <= 48.0:
			var light_bias := 0.25 if _dominant_pattern == "light_spam" else 0.0
			if randf() < ai_skill * (0.42 + light_bias):
				reaction_cooldown = 0.45
				_choose_defensive_reaction(dir, _dominant_pattern == "light_spam")
		elif (action_name == "heavy" or action_name == "special") and dist <= 72.0:
			var heavy_bias := 0.28 if _dominant_pattern == "heavy_spam" else 0.0
			if randf() < ai_skill * (0.52 + heavy_bias):
				reaction_cooldown = 0.55
				_dash_punish(dir)
		elif action_name == "jump" and dist <= 64.0 and is_on_floor() and randf() < ai_skill * 0.45:
			reaction_cooldown = 0.6
			velocity.y = -250.0
			velocity.x = dir * move_speed


func _update_dominant_pattern() -> void:
	var lights := 0
	var heavies := 0
	var blocks := 0
	var jumps := 0
	for act in _pattern_history:
		match act:
			"light":
				lights += 1
			"heavy", "special":
				heavies += 1
			"block":
				blocks += 1
			"jump":
				jumps += 1

	var prev := _dominant_pattern
	if blocks >= 3 or _player_block_hold >= 0.75:
		_dominant_pattern = "block_turtle"
	elif lights >= 4:
		_dominant_pattern = "light_spam"
	elif heavies >= 3:
		_dominant_pattern = "heavy_spam"
	elif jumps >= 3:
		_dominant_pattern = "air_spam"
	else:
		_dominant_pattern = ""

	if not _dominant_pattern.is_empty() and _dominant_pattern != prev and _adapt_bark_cooldown <= 0.0:
		_adapt_bark_cooldown = 6.0
		match _dominant_pattern:
			"light_spam":
				_show_bark("Same combo every time! Read you!")
			"heavy_spam":
				_show_bark("Too slow—I'll punish those swings!")
			"block_turtle":
				_show_bark("Hiding behind your guard won't work!")
			"air_spam":
				_show_bark("Stay on the ground!")


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravity * delta

	if dash_cooldown > 0.0:
		dash_cooldown -= delta
	if lunge_cooldown > 0.0:
		lunge_cooldown -= delta
	if reaction_cooldown > 0.0:
		reaction_cooldown -= delta
	if _adapt_bark_cooldown > 0.0:
		_adapt_bark_cooldown -= delta
	if _attack_anim_timer > 0.0:
		_attack_anim_timer -= delta
		if _attack_anim_timer <= 0.0:
			_active_attack_anim = ""

	if not is_active and state != State.DOWNED and state != State.RESOLVED:
		velocity.x = 0.0
		move_and_slide()
		_update_animation()
		_update_sprite_visual(delta)
		return

	if not is_instance_valid(target):
		var found := get_tree().get_first_node_in_group("player")
		if found:
			set_target(found)
		else:
			velocity.x = 0.0
			move_and_slide()
			_update_animation()
			_update_sprite_visual(delta)
			return

	if "is_blocking" in target and bool(target.is_blocking):
		_player_block_hold += delta
		if _player_block_hold >= 0.75 and _dominant_pattern != "block_turtle":
			_update_dominant_pattern()
	else:
		_player_block_hold = maxf(0.0, _player_block_hold - delta * 2.0)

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
			velocity.x = move_toward(velocity.x, 0.0, 560.0 * delta)
			state_timer -= delta
			if state_timer <= 0.0:
				_strike_target()
		State.RECOVER, State.HURT, State.STAGGERED:
			velocity.x = move_toward(velocity.x, 0.0, 440.0 * delta)
			state_timer -= delta
			if state_timer <= 0.0:
				_on_recovery_done()
		State.DOWNED, State.RESOLVED:
			velocity.x = 0.0

	move_and_slide()
	_update_animation()
	_update_sprite_visual(delta)


func _set_visual_tint(color: Color) -> void:
	if visual:
		visual.modulate = color
	if _sprite:
		_sprite.modulate = color


func _update_animation() -> void:
	if not visual or not visual.sprite_frames:
		return
	if is_instance_valid(target) and state != State.DOWNED and state != State.RESOLVED and state != State.HURT:
		var dx := target.global_position.x - global_position.x
		if absf(dx) > 4.0:
			_facing = 1 if dx >= 0.0 else -1
	visual.flip_h = (_facing < 0)

	if state == State.DOWNED or state == State.RESOLVED:
		if visual.animation != "downed":
			visual.play("downed")
		return
	if state == State.HURT or state == State.STAGGERED:
		if visual.animation != "hurt":
			visual.play("hurt")
		return
	if state == State.BLOCK:
		if visual.animation != "block":
			visual.play("block")
		return
	if not _active_attack_anim.is_empty() and _attack_anim_timer > 0.0:
		if visual.animation != _active_attack_anim:
			visual.play(_active_attack_anim)
		return
	if state == State.WINDUP:
		var windup_anim := "attack_heavy" if (pending_attack == AttackType.HEAVY or pending_attack == AttackType.GUARD_BREAK) else "attack_light"
		if visual.animation != windup_anim:
			visual.animation = windup_anim
		visual.frame = 0
		visual.pause()
		return
	if not is_on_floor():
		if visual.animation != "jump":
			visual.animation = "jump"
		visual.frame = 0 if velocity.y < 0.0 else 1
		visual.pause()
		return
	if absf(velocity.x) > 12.0:
		if visual.animation != "run" or not visual.is_playing():
			visual.play("run")
	else:
		if visual.animation != "idle" or not visual.is_playing():
			visual.play("idle")


func _update_sprite_visual(delta: float) -> void:
	if _sprite == null:
		return
	var step := 0.2 if absf(velocity.x) > 10.0 else 0.45
	_sprite_anim_time += delta
	if _sprite_anim_time >= step:
		_sprite_anim_time -= step
		_sprite.frame = (_sprite.frame + 1) % _sprite.hframes
	if is_instance_valid(target):
		_sprite.flip_h = target.global_position.x < global_position.x
	match state:
		State.HURT:
			_sprite.modulate = Color(1.5, 1.5, 1.5, 1.0)
		State.BLOCK:
			_sprite.modulate = Color(0.65, 0.85, 1.3, 1.0)
		State.STAGGERED:
			_sprite.modulate = Color(0.6, 1.0, 1.25, 1.0)
		State.WINDUP:
			_sprite.modulate = Color(1.25, 0.88, 0.65, 1.0)
		State.DOWNED, State.RESOLVED:
			_sprite.modulate = Color(0.7, 0.7, 0.75, 1.0)
		_:
			_sprite.modulate = Color.WHITE


func _process_chase(delta: float) -> void:
	var dx := target.global_position.x - global_position.x
	var dist := absf(dx)
	var dir := signf(dx)
	if dir == 0.0:
		dir = 1.0

	# Punish turtle players immediately with Guard-Break!
	if dist <= attack_range + 10.0 and ("is_blocking" in target and bool(target.is_blocking)) and _player_block_hold >= 0.45:
		_start_specific_windup(AttackType.GUARD_BREAK)
		return

	# Contest airborne player
	if not target.is_on_floor() and is_on_floor() and dist < 64.0 and randf() < ai_skill * 0.06:
		velocity.y = -250.0

	if dist <= attack_range:
		if randf() < 0.22:
			_enter_footsies(-dir)
		else:
			_start_attack_windup()
	elif dist >= 62.0 and dist <= 150.0 and lunge_cooldown <= 0.0 and randf() < ai_skill * 0.07:
		_start_dash_lunge(dir)
	else:
		velocity.x = move_toward(velocity.x, dir * move_speed, 1100.0 * delta)
		_set_visual_tint(silhouette_color)


func _process_footsies(delta: float) -> void:
	var dx := target.global_position.x - global_position.x
	var dist := absf(dx)
	velocity.x = move_toward(velocity.x, strafe_dir * move_speed * 0.8, 900.0 * delta)
	_set_visual_tint(silhouette_color.lightened(0.12))
	state_timer -= delta
	if state_timer <= 0.0:
		if dist <= attack_range + 10.0:
			_start_attack_windup()
		elif dist <= 145.0 and lunge_cooldown <= 0.0 and randf() < ai_skill * 0.6:
			_start_dash_lunge(signf(dx))
		else:
			state = State.CHASE


func _process_block(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 620.0 * delta)
	state_timer -= delta
	if state_timer <= 0.0:
		if absf(target.global_position.x - global_position.x) <= attack_range + 10.0 and randf() < ai_skill:
			_start_specific_windup(AttackType.LIGHT)
		else:
			state = State.CHASE
			_set_visual_tint(silhouette_color)


func _process_dash(_delta: float) -> void:
	state_timer -= _delta
	if state_timer <= 0.0:
		is_invulnerable = false
		var dist := absf(target.global_position.x - global_position.x)
		if pending_attack == AttackType.LUNGE and dist <= attack_range + 18.0:
			_start_specific_windup(AttackType.LUNGE)
		elif pending_attack == AttackType.HEAVY and dist <= attack_range + 22.0:
			_start_specific_windup(AttackType.HEAVY)
		else:
			pending_attack = AttackType.LIGHT
			state = State.CHASE
			_set_visual_tint(silhouette_color)


func _choose_defensive_reaction(dir_to_player: float, prefer_counter_guard: bool = false) -> void:
	if not prefer_counter_guard and dash_cooldown <= 0.0 and randf() < 0.45:
		dash_cooldown = 0.65
		pending_attack = AttackType.LUNGE
		state = State.DASH
		is_invulnerable = true
		state_timer = 0.15
		velocity.x = -dir_to_player * dash_speed
		_set_visual_tint(Color(0.65, 0.9, 1.0))
	else:
		state = State.BLOCK
		state_timer = 0.34
		_set_visual_tint(Color(0.35, 0.65, 1.0))


func _dash_punish(dir_to_player: float) -> void:
	if dash_cooldown > 0.0:
		_choose_defensive_reaction(dir_to_player, true)
		return
	dash_cooldown = 0.7
	pending_attack = AttackType.LUNGE
	state = State.DASH
	is_invulnerable = true
	state_timer = 0.17
	# Dash straight behind the player or back out, then counter-lunge
	velocity.x = (dir_to_player if randf() < 0.55 else -dir_to_player) * (dash_speed * 1.05)
	_set_visual_tint(Color(0.7, 0.95, 1.0))


func _enter_footsies(away_dir: float) -> void:
	state = State.FOOTSIES
	strafe_dir = away_dir if randf() < 0.7 else -away_dir
	state_timer = randf_range(0.18, 0.32)


func _start_dash_lunge(dir: float) -> void:
	lunge_cooldown = 1.25
	pending_attack = AttackType.LUNGE
	state = State.DASH
	is_invulnerable = false
	state_timer = 0.19
	velocity.x = dir * dash_speed
	_set_visual_tint(Color(1.0, 0.6, 0.25))


func _start_attack_windup() -> void:
	if _dominant_pattern == "block_turtle":
		_start_specific_windup(AttackType.GUARD_BREAK)
	elif randf() < 0.38:
		_start_specific_windup(AttackType.HEAVY)
	else:
		_start_specific_windup(AttackType.LIGHT)


func _start_specific_windup(attack_kind: AttackType) -> void:
	pending_attack = attack_kind
	match attack_kind:
		AttackType.LIGHT:
			state_timer = 0.22
			_set_visual_tint(Color(1.0, 0.68, 0.25))
			_show_telegraph("!", Color(1.0, 0.78, 0.3))
		AttackType.LUNGE:
			state_timer = 0.18
			_set_visual_tint(Color(1.0, 0.55, 0.2))
			_show_telegraph("LUNGE!", Color(1.0, 0.65, 0.25))
		AttackType.HEAVY:
			state_timer = 0.42
			_set_visual_tint(Color(1.0, 0.85, 0.2))
			_show_telegraph("HEAVY!", Color(1.0, 0.9, 0.2))
		AttackType.GUARD_BREAK:
			state_timer = 0.46
			_set_visual_tint(Color(1.0, 0.25, 0.15))
			_show_telegraph("GUARD BREAK!", Color(1.0, 0.3, 0.25))
	state = State.WINDUP


func _strike_target() -> void:
	_hide_telegraph()
	var dmg := attack_damage
	var kb_force := 125.0
	var recover_time := 0.32
	var is_guard_break := false
	match pending_attack:
		AttackType.HEAVY:
			dmg = int(round(attack_damage * 1.3))
			kb_force = 195.0
			recover_time = 0.48
		AttackType.LUNGE:
			dmg = int(round(attack_damage * 1.15))
			kb_force = 160.0
			recover_time = 0.36
		AttackType.GUARD_BREAK:
			dmg = int(round(attack_damage * 1.35))
			kb_force = 210.0
			recover_time = 0.52
			is_guard_break = true

	var reach := attack_range + (18.0 if pending_attack == AttackType.LUNGE else 14.0)
	if is_instance_valid(target) and absf(target.global_position.x - global_position.x) <= reach:
		if target.has_method("take_damage"):
			var kb_dir := signf(target.global_position.x - global_position.x)
			if kb_dir == 0.0:
				kb_dir = 1.0
			target.take_damage(dmg, Vector2(kb_dir * kb_force, -45.0), self, is_guard_break)

	consecutive_hits = 0
	_active_attack_anim = "attack_heavy" if (pending_attack == AttackType.HEAVY or pending_attack == AttackType.GUARD_BREAK) else "attack_light"
	_attack_anim_timer = 0.28 if _active_attack_anim == "attack_heavy" else 0.18
	state = State.RECOVER
	state_timer = recover_time
	_set_visual_tint(silhouette_color)


func _on_recovery_done() -> void:
	if consecutive_hits >= 3 and is_instance_valid(target):
		consecutive_hits = 0
		_choose_defensive_reaction(signf(target.global_position.x - global_position.x))
		return
	if randf() < 0.28 and is_instance_valid(target):
		_enter_footsies(-signf(target.global_position.x - global_position.x))
	else:
		state = State.CHASE
		_set_visual_tint(silhouette_color)
	_emit_mercy_if_changed()


func _has_hyper_armor() -> bool:
	if ai_skill < 0.65:
		return false
	if state == State.WINDUP and (pending_attack == AttackType.HEAVY or pending_attack == AttackType.GUARD_BREAK) and state_timer <= 0.24:
		return true
	return state == State.DASH and pending_attack == AttackType.LUNGE


func take_damage(amount: int, knockback: Vector2 = Vector2.ZERO) -> void:
	if state == State.DOWNED or state == State.RESOLVED or is_invulnerable:
		return

	var blocked := (state == State.BLOCK)
	var armored := _has_hyper_armor()
	var final_dmg := amount
	if blocked:
		final_dmg = int(ceil(amount * 0.25))
		velocity = Vector2(knockback.x * 0.25, 0.0)
	elif state == State.STAGGERED:
		final_dmg = int(amount * 1.5)
		velocity = knockback
	elif armored:
		final_dmg = int(ceil(amount * 0.75))
	else:
		velocity = knockback

	current_hp = max(0, current_hp - final_dmg)
	SfxManager.play_opponent_damage()
	var popup_color := Color(0.55, 0.85, 1.0) if blocked else (Color(1.0, 0.85, 0.3) if state == State.STAGGERED else Color.WHITE)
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
		_set_visual_tint(Color(0.55, 0.55, 0.6))
		_hide_telegraph()
		_stop_bark()
		if visual and visual.sprite_frames:
			visual.play("downed")
		_emit_mercy_if_changed()
		opponent_downed.emit(opponent_id, display_name)
		return

	if blocked:
		_set_visual_tint(Color(0.55, 0.85, 1.0))
		# Counter-attack right after blocking light spam!
		if randf() < ai_skill * 0.75:
			_start_specific_windup(AttackType.LIGHT)
		_emit_mercy_if_changed()
		return

	if armored:
		_set_visual_tint(Color(1.0, 0.55, 0.15))
		_emit_mercy_if_changed()
		return

	consecutive_hits += 1
	if consecutive_hits >= 3 and is_instance_valid(target):
		consecutive_hits = 0
		_choose_defensive_reaction(signf(target.global_position.x - global_position.x), randf() < 0.5)
		_emit_mercy_if_changed()
		return

	state = State.HURT
	state_timer = 0.14
	_hide_telegraph()
	_set_visual_tint(Color(1.0, 1.0, 1.0))
	_emit_mercy_if_changed()


func on_parried(knockback: Vector2) -> void:
	if state == State.DOWNED or state == State.RESOLVED:
		return
	_hide_telegraph()
	velocity = knockback
	consecutive_hits = 0
	state = State.STAGGERED
	state_timer = 1.1
	_set_visual_tint(Color(0.5, 0.85, 1.0))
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


func _show_telegraph(text: String, color: Color) -> void:
	if _telegraph_label:
		_telegraph_label.text = text
		_telegraph_label.modulate = color
		_telegraph_label.visible = true


func _hide_telegraph() -> void:
	if _telegraph_label:
		_telegraph_label.visible = false


func _show_bark(text: String) -> void:
	if text.is_empty() or not _bark_label:
		return
	SfxManager.play_opponent_bark()
	if _bark_tween:
		_bark_tween.kill()
	_bark_label.text = text
	_bark_label.modulate = Color(1.0, 0.95, 0.75, 1.0)
	_bark_label.visible = true
	_bark_tween = create_tween()
	_bark_tween.tween_interval(1.2)
	_bark_tween.tween_property(_bark_label, "modulate:a", 0.0, 0.4)
	_bark_tween.tween_callback(_stop_bark)


func _stop_bark() -> void:
	if _bark_tween:
		_bark_tween.kill()
		_bark_tween = null
	if _bark_label:
		_bark_label.visible = false
	SfxManager.stop_opponent_bark()


func resolve_choice(spared: bool) -> void:
	state = State.RESOLVED
	is_active = false
	_stop_bark()
	SfxManager.stop_all_combat_sfx()
	_emit_mercy_if_changed()
	GameState.record_choice(opponent_id, spared)
	if spared:
		collision_layer = 0
		collision_mask = 0
		velocity = Vector2.ZERO
		set_physics_process(false)
		z_index = -5
		if visual and visual.sprite_frames:
			if visual.animation != "downed":
				visual.play("downed")
		_set_visual_tint(Color(0.45, 0.85, 1.0, 0.55))
		if _name_label:
			_name_label.modulate = Color(0.75, 0.9, 1.0, 0.6)
	else:
		queue_free()
