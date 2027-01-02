extends Node2D

enum Stage {
	PROLOGUE_FLASHBACK,
	PROLOGUE_CLASSROOM,
	PROLOGUE_LAVA,
	PROLOGUE_HOME,
	PROLOGUE_DREAM,
	ARC1_TITLE,
	COMBAT_TIER,
}

const PROLOGUE_DIALOGUE_PATH := "res://data/dialogue/prologue.json"
const ACT1_DIALOGUE_PATH := "res://data/dialogue/act1.json"

const PROLOGUE_SCENES := {
	Stage.PROLOGUE_CLASSROOM: "res://scenes/levels/prologue_classroom.tscn",
	Stage.PROLOGUE_LAVA: "res://scenes/levels/prologue_samuel_lava.tscn",
	Stage.PROLOGUE_HOME: "res://scenes/levels/prologue_home.tscn",
	Stage.PROLOGUE_DREAM: "res://scenes/levels/prologue_dream_aby.tscn",
}

const PROLOGUE_STAGE_NAMES := {
	Stage.PROLOGUE_CLASSROOM: "prologue_classroom",
	Stage.PROLOGUE_LAVA: "prologue_lava",
	Stage.PROLOGUE_HOME: "prologue_home",
	Stage.PROLOGUE_DREAM: "prologue_dream",
}

const TIER_SCENES := {
	1: "res://scenes/levels/tier1_classroom.tscn",
	2: "res://scenes/levels/tier2_courtyard.tscn",
	4: "res://scenes/levels/tier4_monitor_hall.tscn",
	5: "res://scenes/levels/tier5_tuitions.tscn",
}

const DEFAULT_CONTROLS_TEXT := "A/D: Move | W/Space: Jump | Shift: Dash | J/K/U: Attack | L: Parry | E: Interact | M: Mercy | Esc: Pause"

@onready var level_root: Node2D = $LevelRoot
@onready var hud: CombatHUD = $CombatHUD

var _current_stage: Stage = Stage.PROLOGUE_FLASHBACK
var _prologue_data: Dictionary = {}
var _act1_data: Dictionary = {}
var _tutorial_finished: bool = false
var _lava_resetting: bool = false
var _transitioning: bool = false
var current_level: Node2D = null
var _current_atmosphere: StageAtmosphere = null
var player: Player = null
var opponents: Array[OpponentBase] = []
var pending_opponent: OpponentBase = null
var _fight_started: bool = false


func _ready() -> void:
	_prologue_data = _load_json_dict(PROLOGUE_DIALOGUE_PATH)
	_act1_data = _load_json_dict(ACT1_DIALOGUE_PATH)
	hud.choice_made.connect(_on_hud_choice_made)
	hud.dialogue_finished.connect(_on_dialogue_finished)
	hud.next_tier_requested.connect(_on_next_tier_requested)
	hud.replay_requested.connect(_on_replay_requested)
	hud.restart_stage_requested.connect(_on_restart_stage_requested)
	hud.title_requested.connect(_on_title_requested)
	_boot_from_game_state()


func _boot_from_game_state() -> void:
	if GameState.prologue_completed:
		_load_tier(GameState.current_tier)
		return
	match GameState.current_stage_name:
		"prologue_classroom":
			_load_prologue_stage(Stage.PROLOGUE_CLASSROOM)
		"prologue_lava":
			_load_prologue_stage(Stage.PROLOGUE_LAVA)
		"prologue_home":
			_load_prologue_stage(Stage.PROLOGUE_HOME)
		"prologue_dream":
			_load_prologue_stage(Stage.PROLOGUE_DREAM)
		_:
			_start_prologue_flashback()


func _load_json_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var raw := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(raw)
	if parsed is Dictionary:
		return parsed
	return {}


func _get_dialogue_seq(key: String) -> Array[Dictionary]:
	return _format_dialogue_seq(_prologue_data, key, {})


func _get_act1_seq(key: String, tokens: Dictionary = {}) -> Array[Dictionary]:
	return _format_dialogue_seq(_act1_data, key, tokens)


func _format_dialogue_seq(source: Dictionary, key: String, tokens: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var raw_arr = source.get(key, [])
	if raw_arr is Array:
		for item in raw_arr:
			if item is Dictionary:
				var copy: Dictionary = item.duplicate(true)
				if not tokens.is_empty() and copy.has("text"):
					var txt := str(copy["text"])
					for tok_key in tokens:
						txt = txt.replace("{" + str(tok_key) + "}", str(tokens[tok_key]))
					copy["text"] = txt
				result.append(copy)
	return result


func _clear_level() -> void:
	SfxManager.stop_fight_bgm()
	SfxManager.stop_all_combat_sfx()
	for child in level_root.get_children():
		level_root.remove_child(child)
		child.queue_free()
	opponents.clear()
	pending_opponent = null
	player = null
	current_level = null
	_current_atmosphere = null


func _attach_player(level: Node2D) -> Player:
	var p := level.get_node("Player") as Player
	p.can_move = false
	p.hp_changed.connect(hud.update_player_hp)
	p.stamina_changed.connect(hud.update_player_stamina)
	p.combo_changed.connect(hud.update_combo)
	p.impact_fx_requested.connect(_on_impact_fx_requested)
	p.player_died.connect(_on_player_died)
	hud.update_player_hp(p.current_hp, p.max_hp)
	hud.update_player_stamina(p.current_stamina, p.max_stamina)
	hud.update_combo(0)
	_clamp_camera_to_level(p, level)
	return p


func _apply_stage_atmosphere(level: Node2D, stage_key: String) -> void:
	var lethality := GameState.killed_opponents.size()
	_current_atmosphere = StageAtmosphere.setup(level, stage_key, lethality)
	var grade := StageAtmosphere.get_grade_preset(stage_key, lethality)
	hud.set_atmosphere_grade(
		grade["vignette_color"],
		grade["vignette_strength"],
		grade["tint_color"],
		grade["tint_strength"]
	)


func _world_to_screen_uv(world_pos: Vector2) -> Vector2:
	var vp_size := get_viewport_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return Vector2(0.5, 0.5)
	var screen_pos := get_viewport().get_canvas_transform() * world_pos
	return Vector2(screen_pos.x / vp_size.x, screen_pos.y / vp_size.y)


func _on_impact_fx_requested(world_pos: Vector2, fx_type: String) -> void:
	var uv := _world_to_screen_uv(world_pos)
	match fx_type:
		"parry":
			hud.trigger_impact_frame(0.055, 0.85, Color(0.75, 0.96, 1.0, 1.0))
			hud.trigger_shockwave(uv, 0.042, 0.36)
		"heavy":
			hud.trigger_impact_frame(0.04, 0.62, Color(1.0, 0.94, 0.78, 1.0))
			hud.trigger_shockwave(uv, 0.028, 0.3)
		"ko":
			hud.trigger_impact_frame(0.08, 0.92, Color(1.0, 0.9, 0.82, 1.0))
			hud.trigger_shockwave(uv, 0.052, 0.44)


func _clamp_camera_to_level(p: Player, level: Node2D) -> void:
	var cam := p.get_node_or_null("Camera2D") as Camera2D
	var right_wall := level.get_node_or_null("RightWall") as Node2D
	if cam and right_wall:
		cam.limit_left = 0
		cam.limit_right = maxi(480, int(right_wall.position.x) - 8)


func _start_prologue_flashback() -> void:
	_clear_level()
	_current_stage = Stage.PROLOGUE_FLASHBACK
	GameState.save_run("prologue_flashback")
	SfxManager.start_calm_bgm()
	hud.set_letterbox(false)
	hud.set_hud_bars_visible(false)
	hud.set_mercy_available(false)
	hud.update_tier_label_text("")
	hud.set_status_text("")
	hud.start_cutscene("flashback_intro", _get_dialogue_seq("flashback_intro"))


func _transition_to_prologue_stage(stage: Stage, skip_fade_out: bool = false) -> void:
	if _transitioning:
		return
	_transitioning = true
	if not skip_fade_out:
		await hud.fade_to_black(0.24)
	_load_prologue_stage(stage)
	await hud.fade_from_black(0.28)
	_transitioning = false


func _transition_to_arc1_title() -> void:
	if _transitioning:
		return
	_transitioning = true
	await hud.fade_to_black(0.3)
	_start_arc1_title()
	await hud.fade_from_black(0.25)
	_transitioning = false


func _transition_to_tier(tier: int, skip_fade_out: bool = false) -> void:
	if _transitioning:
		return
	_transitioning = true
	if not skip_fade_out:
		await hud.fade_to_black(0.26)
	_load_tier(tier)
	await hud.fade_from_black(0.28)
	_transitioning = false


func _load_prologue_stage(stage: Stage) -> void:
	_clear_level()
	_current_stage = stage
	_fight_started = false
	_tutorial_finished = false
	_lava_resetting = false

	GameState.save_run(PROLOGUE_STAGE_NAMES.get(stage, "prologue_classroom"))

	var scene_path: String = PROLOGUE_SCENES[stage]
	current_level = load(scene_path).instantiate()
	level_root.add_child(current_level)
	player = _attach_player(current_level)
	hud.set_mercy_available(false)

	match stage:
		Stage.PROLOGUE_CLASSROOM:
			SfxManager.stop_calm_bgm(true)
			_apply_stage_atmosphere(current_level, "classroom")
			hud.set_letterbox(false)
			hud.update_tier_label_text("Prologue — Classroom")
			hud.set_hud_bars_visible(true)
			hud.set_opponent_visible(false)
			hud.set_status_text("A/D: Move | J/K/U: Attack | L: Parry | Esc: Pause")
			for node in current_level.get_children():
				if node is OpponentBase:
					var teacher := node as OpponentBase
					teacher.set_target(player)
					opponents.append(teacher)
					teacher.hp_changed.connect(_on_opponent_hp_changed.bind(teacher))
					teacher.opponent_downed.connect(_on_opponent_downed.bind(teacher))
					hud.set_opponent_info(teacher.display_name, teacher.current_hp, teacher.max_hp)
			hud.start_dialogue("classroom_wakeup", _get_dialogue_seq("classroom_wakeup"))

		Stage.PROLOGUE_LAVA:
			SfxManager.start_calm_bgm()
			_apply_stage_atmosphere(current_level, "prologue_lava")
			hud.set_letterbox(false)
			hud.update_tier_label_text("Prologue — After School")
			hud.set_hud_bars_visible(false)
			hud.set_status_text("A/D: Move | W/Space: Jump | Avoid the red lava tiles! | Esc: Pause")
			for node in current_level.get_children():
				if node.is_in_group("lava_hazard") and node is Area2D:
					(node as Area2D).body_entered.connect(_on_lava_hazard_entered)
			var goal := current_level.get_node_or_null("GoalTrigger") as Area2D
			if goal:
				goal.body_entered.connect(_on_lava_goal_entered.bind(goal))
			hud.start_dialogue("samuel_intro", _get_dialogue_seq("samuel_intro"))

		Stage.PROLOGUE_HOME:
			SfxManager.start_calm_bgm()
			_apply_stage_atmosphere(current_level, "prologue_home")
			hud.set_letterbox(true)
			hud.update_tier_label_text("Prologue — Evan's House")
			hud.set_hud_bars_visible(false)
			hud.set_status_text("Enter / Click: Advance | Esc: Pause")
			hud.start_dialogue("home_hailey", _get_dialogue_seq("home_hailey"))

		Stage.PROLOGUE_DREAM:
			SfxManager.start_calm_bgm()
			_apply_stage_atmosphere(current_level, "prologue_dream")
			hud.set_letterbox(true)
			hud.update_tier_label_text("Prologue — Dream")
			hud.set_hud_bars_visible(false)
			hud.set_status_text("Enter / Click: Advance | Esc: Pause")
			hud.start_dialogue("dream_aby", _get_dialogue_seq("dream_aby"))


func _start_arc1_title() -> void:
	_clear_level()
	_current_stage = Stage.ARC1_TITLE
	SfxManager.start_calm_bgm()
	hud.set_letterbox(false)
	hud.set_hud_bars_visible(false)
	hud.set_mercy_available(false)
	hud.update_tier_label_text("")
	hud.set_status_text("")
	hud.start_cutscene("arc1_title", _get_dialogue_seq("arc1_title"))


func _on_lava_hazard_entered(body: Node2D) -> void:
	if _current_stage != Stage.PROLOGUE_LAVA or _lava_resetting or not (body is Player):
		return
	_lava_resetting = true
	SfxManager.play_lava_fail()
	hud.flash_hazard()
	player.can_move = false
	player.velocity = Vector2.ZERO
	player.global_position = Vector2(88.0, 238.0)
	hud.start_dialogue("samuel_lava_fail", _get_dialogue_seq("samuel_lava_fail"))


func _on_lava_goal_entered(body: Node2D, goal: Area2D) -> void:
	if _current_stage != Stage.PROLOGUE_LAVA or not (body is Player):
		return
	goal.set_deferred("monitoring", false)
	SfxManager.play_goal_chime()
	player.can_move = false
	player.velocity = Vector2.ZERO
	hud.start_dialogue("samuel_outro", _get_dialogue_seq("samuel_outro"))


func _finish_classroom_tutorial() -> void:
	if _tutorial_finished:
		return
	_tutorial_finished = true
	SfxManager.stop_fight_bgm()
	SfxManager.stop_all_combat_sfx()
	player.can_move = false
	player.velocity = Vector2.ZERO
	player.current_hp = player.max_hp
	hud.update_player_hp(player.current_hp, player.max_hp)
	hud.set_mercy_available(false)
	for opp in opponents:
		if is_instance_valid(opp):
			opp.is_active = false
			opp.velocity = Vector2.ZERO
			opp.state = OpponentBase.State.IDLE
	hud.start_dialogue("teacher_post_tutorial", _get_dialogue_seq("teacher_post_tutorial"))


func _load_tier(tier: int) -> void:
	_clear_level()
	SfxManager.stop_calm_bgm(true)
	_current_stage = Stage.COMBAT_TIER

	GameState.prologue_completed = true
	GameState.set_tier(tier)
	GameState.save_run("tier_%d" % tier)
	hud.set_hud_bars_visible(true)
	hud.set_status_text(DEFAULT_CONTROLS_TEXT)
	if tier == 1:
		hud.update_tier_label_text("Arc 1: Samuel — Tier 1")
	else:
		hud.update_tier_label(tier)

	var scene_path: String = TIER_SCENES.get(tier, TIER_SCENES[1])
	current_level = load(scene_path).instantiate()
	level_root.add_child(current_level)

	player = _attach_player(current_level)
	_refresh_player_bonuses()
	var tier_atmo_keys := {
		1: "classroom",
		2: "tier2_courtyard",
		4: "tier4_monitor_hall",
		5: "tier5_tuitions",
	}
	_apply_stage_atmosphere(current_level, tier_atmo_keys.get(tier, "classroom"))
	hud.set_letterbox(false)

	for node in current_level.get_children():
		if node is OpponentBase:
			var opp := node as OpponentBase
			opp.set_target(player)
			opponents.append(opp)
			opp.hp_changed.connect(_on_opponent_hp_changed.bind(opp))
			opp.opponent_downed.connect(_on_opponent_downed.bind(opp))
			opp.mercy_state_changed.connect(_on_mercy_state_changed.bind(opp))
		elif node is Interactable:
			var inter := node as Interactable
			inter.interacted.connect(_on_interactable_triggered)

	if not opponents.is_empty():
		hud.set_opponent_info(opponents[0].display_name, opponents[0].current_hp, opponents[0].max_hp)

	hud.set_mercy_available(false)
	var fight_trigger := current_level.get_node_or_null("FightTrigger") as Area2D
	if fight_trigger:
		_fight_started = false
		hud.set_opponent_visible(false)
		player.can_move = true
		fight_trigger.body_entered.connect(_on_fight_trigger_entered.bind(fight_trigger))
	else:
		_fight_started = true
		hud.set_opponent_visible(true)
		_play_tier_intro(tier)


func _play_tier_intro(tier: int) -> void:
	hud.set_letterbox(true)
	var tokens := {}
	if tier == 4:
		tokens["tier1_note"] = "I heard you spared your first opponent in class." if GameState.is_spared("tier1_classmate") else "I heard you killed your first opponent without flinching."
	elif tier == 5:
		tokens["path_text"] = "Path of Peace" if GameState.teacher_path == "peace" else ("Path of Poison" if GameState.teacher_path == "poison" else "your own path")
	var seq_key := "tier_%d_intro" % tier
	hud.start_dialogue(seq_key, _get_act1_seq(seq_key, tokens))


func _on_dialogue_finished(sequence_id: String) -> void:
	match sequence_id:
		"flashback_intro":
			_transition_to_prologue_stage(Stage.PROLOGUE_CLASSROOM, true)
		"classroom_wakeup":
			_fight_started = true
			hud.set_opponent_visible(true)
			player.can_move = true
			SfxManager.start_fight_bgm()
			for opp in opponents:
				if is_instance_valid(opp):
					opp.start_combat()
		"teacher_post_tutorial":
			_transition_to_prologue_stage(Stage.PROLOGUE_LAVA)
		"samuel_intro":
			player.can_move = true
		"samuel_lava_fail":
			_lava_resetting = false
			player.can_move = true
		"samuel_outro":
			_transition_to_prologue_stage(Stage.PROLOGUE_HOME)
		"home_hailey":
			_animate_hailey_exit_then_rachel()
		"home_rachel":
			_transition_to_prologue_stage(Stage.PROLOGUE_DREAM)
		"dream_aby":
			_transition_to_arc1_title()
		"arc1_title":
			GameState.prologue_completed = true
			_transition_to_tier(1, true)
		"interact":
			if player:
				player.can_move = true
		_:
			if sequence_id.ends_with("_intro"):
				hud.set_letterbox(false)
				if player:
					player.can_move = true
				SfxManager.start_fight_bgm()
				for opp in opponents:
					if is_instance_valid(opp):
						opp.start_combat()


func _animate_hailey_exit_then_rachel() -> void:
	if _current_atmosphere:
		_current_atmosphere.shift_home_mood_to_evening()
	var hailey := current_level.get_node_or_null("HaileySprite") as Sprite2D if current_level else null
	var rachel := current_level.get_node_or_null("RachelSprite") as Sprite2D if current_level else null
	if hailey:
		hailey.flip_h = false
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(hailey, "position:x", hailey.position.x + 140.0, 0.6)
		tw.tween_property(hailey, "modulate:a", 0.0, 0.55)
		if rachel:
			tw.tween_property(rachel, "position:x", rachel.position.x - 42.0, 0.55)
		await tw.finished
		if is_instance_valid(hailey):
			hailey.visible = false
	hud.start_dialogue("home_rachel", _get_dialogue_seq("home_rachel"))


func _on_interactable_triggered(speaker: String, lines: Array[String]) -> void:
	player.can_move = false
	if speaker.begins_with("Teacher 1"):
		GameState.set_teacher_path("peace")
		GameState.save_run()
		_refresh_player_bonuses()
	elif speaker.begins_with("Teacher 2"):
		GameState.set_teacher_path("poison")
		GameState.save_run()
		_refresh_player_bonuses()
	var formatted: Array[Dictionary] = []
	for line in lines:
		formatted.append({"speaker": speaker, "text": line})
	hud.start_dialogue("interact", formatted)


func _refresh_player_bonuses() -> void:
	if player == null:
		return
	var base_hp := 100
	var base_regen := 28.0
	player.max_hp = base_hp + GameState.bonus_max_hp
	player.current_hp = mini(player.max_hp, player.current_hp + GameState.bonus_max_hp)
	player.stamina_regen = base_regen + GameState.bonus_stamina_regen
	player.light_damage = 15 + GameState.bonus_damage
	player.heavy_damage = 32 + GameState.bonus_damage
	player.special_damage = 22 + GameState.bonus_damage
	hud.update_player_hp(player.current_hp, player.max_hp)


func _on_fight_trigger_entered(body: Node2D, trigger: Area2D) -> void:
	if _fight_started or not (body is Player):
		return
	_fight_started = true
	trigger.set_deferred("monitoring", false)
	player.can_move = false
	hud.set_opponent_visible(true)
	_play_tier_intro(GameState.current_tier)


func _unhandled_input(event: InputEvent) -> void:
	if hud.is_pause_open():
		return
	if _current_stage != Stage.COMBAT_TIER or not _fight_started or not player or not player.can_move:
		return
	if event.is_action_pressed("mercy"):
		for opp in opponents:
			if is_instance_valid(opp) and opp.can_offer_mercy():
				_grant_live_mercy(opp)
				get_viewport().set_input_as_handled()
				return


func _on_mercy_state_changed(_available: bool, _opp: OpponentBase) -> void:
	if _current_stage != Stage.COMBAT_TIER:
		hud.set_mercy_available(false)
		return
	var any_mercy := false
	for opp in opponents:
		if is_instance_valid(opp) and opp.can_offer_mercy():
			any_mercy = true
			break
	hud.set_mercy_available(any_mercy)


func _grant_live_mercy(opp: OpponentBase) -> void:
	player.can_move = false
	SfxManager.play_choice(true)
	if GameState.current_tier == 4:
		GameState.collect_badge(opp.opponent_id)
	opp.resolve_choice(true)
	GameState.save_run()
	hud.set_mercy_available(false)
	if _all_opponents_resolved():
		SfxManager.stop_fight_bgm()
		_play_tier_outro(GameState.current_tier, true, true)
	else:
		player.can_move = true


func _on_opponent_hp_changed(current: int, max_hp: int, opp: OpponentBase) -> void:
	hud.set_opponent_info(opp.display_name, current, max_hp)
	if _current_stage == Stage.PROLOGUE_CLASSROOM and _fight_started and not _tutorial_finished:
		if current <= int(max_hp * 0.55):
			_finish_classroom_tutorial()


func _on_opponent_downed(_opponent_id: String, display_name: String, opp: OpponentBase) -> void:
	if _current_stage == Stage.PROLOGUE_CLASSROOM:
		_finish_classroom_tutorial()
		return
	SfxManager.stop_all_combat_sfx()
	_on_impact_fx_requested(opp.global_position + Vector2(0.0, -18.0), "ko")
	player.can_move = false
	pending_opponent = opp
	hud.show_morality_choice(display_name)


func _on_hud_choice_made(spared: bool) -> void:
	if is_instance_valid(pending_opponent):
		if GameState.current_tier == 4:
			GameState.collect_badge(pending_opponent.opponent_id)
		pending_opponent.resolve_choice(spared)
	pending_opponent = null
	GameState.save_run()

	if _all_opponents_resolved():
		SfxManager.stop_fight_bgm()
		_play_tier_outro(GameState.current_tier, spared, false)
	else:
		player.can_move = true


func _all_opponents_resolved() -> bool:
	for opp in opponents:
		if is_instance_valid(opp) and opp.state != OpponentBase.State.RESOLVED:
			return false
	return true


func _play_tier_outro(tier: int, last_spared: bool, live_mercy: bool = false) -> void:
	match tier:
		1:
			GameState.unlock_memory("tier1_first_fight")
			var key := "tier_1_outro_live_mercy" if live_mercy else ("tier_1_outro_spared" if last_spared else "tier_1_outro_killed")
			hud.start_dialogue("tier_1_outro", _get_act1_seq(key), CombatHUD.EndAction.NEXT_TIER)
		2:
			hud.start_dialogue("tier_2_outro", _get_act1_seq("tier_2_outro"), CombatHUD.EndAction.NEXT_TIER)
		4:
			GameState.unlock_memory("act1_memories_restored")
			var summary := "Badges: %d/3 | Spared: %d | Killed: %d" % [GameState.collected_badges.size(), GameState.spared_opponents.size(), GameState.killed_opponents.size()]
			hud.start_dialogue("tier_4_outro", _get_act1_seq("tier_4_outro", {"summary": summary}), CombatHUD.EndAction.NEXT_TIER)
		5:
			var chosen := "Path of Peace" if GameState.teacher_path == "peace" else ("Path of Poison" if GameState.teacher_path == "poison" else "Unaligned")
			hud.start_dialogue("tier_5_outro", _get_act1_seq("tier_5_outro", {"chosen_path": chosen}), CombatHUD.EndAction.REPLAY)


func _on_next_tier_requested() -> void:
	var next_tier := 2
	if GameState.current_tier == 2:
		next_tier = 4
	elif GameState.current_tier == 4:
		next_tier = 5
	_transition_to_tier(next_tier)


func _on_restart_stage_requested() -> void:
	match _current_stage:
		Stage.PROLOGUE_FLASHBACK:
			_start_prologue_flashback()
		Stage.PROLOGUE_CLASSROOM, Stage.PROLOGUE_LAVA, Stage.PROLOGUE_HOME, Stage.PROLOGUE_DREAM:
			_transition_to_prologue_stage(_current_stage)
		Stage.ARC1_TITLE:
			_transition_to_arc1_title()
		Stage.COMBAT_TIER:
			_transition_to_tier(GameState.current_tier)


func _on_title_requested() -> void:
	SfxManager.stop_fight_bgm()
	SfxManager.stop_all_combat_sfx()
	await hud.fade_to_black(0.24)
	get_tree().change_scene_to_file("res://scenes/ui/title_screen.tscn")


func _on_replay_requested() -> void:
	GameState.reset_run()
	_start_prologue_flashback()


func _on_player_died() -> void:
	if _current_stage == Stage.PROLOGUE_CLASSROOM:
		_finish_classroom_tutorial()
		return
	SfxManager.stop_fight_bgm()
	SfxManager.stop_all_combat_sfx()
	for opp in opponents:
		if is_instance_valid(opp):
			opp.is_active = false
	hud.start_dialogue("player_defeated", _get_act1_seq("player_defeated"), CombatHUD.EndAction.REPLAY)
