extends Node2D

const TIER_SCENES := {
	1: "res://scenes/levels/tier1_classroom.tscn",
	2: "res://scenes/levels/tier2_courtyard.tscn",
	4: "res://scenes/levels/tier4_monitor_hall.tscn",
	5: "res://scenes/levels/tier5_tuitions.tscn",
}

@onready var level_root: Node2D = $LevelRoot
@onready var hud: CombatHUD = $CombatHUD

var current_level: Node2D = null
var player: Player = null
var opponents: Array[OpponentBase] = []
var pending_opponent: OpponentBase = null
var _fight_started: bool = false


func _ready() -> void:
	hud.choice_made.connect(_on_hud_choice_made)
	hud.dialogue_finished.connect(_on_dialogue_finished)
	hud.next_tier_requested.connect(_on_next_tier_requested)
	hud.replay_requested.connect(_on_replay_requested)
	_load_tier(GameState.current_tier)


func _load_tier(tier: int) -> void:
	SfxManager.stop_fight_bgm()
	SfxManager.stop_all_combat_sfx()
	for child in level_root.get_children():
		level_root.remove_child(child)
		child.queue_free()
	opponents.clear()
	pending_opponent = null

	GameState.set_tier(tier)
	hud.update_tier_label(tier)

	var scene_path: String = TIER_SCENES.get(tier, TIER_SCENES[1])
	current_level = load(scene_path).instantiate()
	level_root.add_child(current_level)

	player = current_level.get_node("Player") as Player
	player.can_move = false
	player.hp_changed.connect(hud.update_player_hp)
	player.stamina_changed.connect(hud.update_player_stamina)
	player.combo_changed.connect(hud.update_combo)
	player.player_died.connect(_on_player_died)
	hud.update_player_hp(player.current_hp, player.max_hp)
	hud.update_player_stamina(player.current_stamina, player.max_stamina)
	hud.update_combo(0)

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
	var lines: Array[Dictionary] = []
	match tier:
		1:
			lines = [
				{"speaker": "Narrator", "text": "You arrive at the academy with almost no memories of your childhood."},
				{"speaker": "Narrator", "text": "To ever leave this place, you must defeat everyone and claim #1."},
				{"speaker": "Narrator", "text": "In your first classroom, your very first opponent steps forward to test you."},
				{"speaker": "Classmate", "text": "Nothing personal, newcomer—only #1 ever walks out of here. Show me what you've got!"}
			]
		2:
			lines = [
				{"speaker": "Narrator", "text": "Tiers 2-3: You made a small circle of friends—until one of them tried to rebel against the school."},
				{"speaker": "Narrator", "text": "The academy executed them in public. Now the school is set loose in an all-out death battle."},
				{"speaker": "Desperate Student A", "text": "Sorry—if we don't take you down first, we're next!"}
			]
		4:
			var tier1_note := "I heard you spared your first opponent in class." if GameState.is_spared("tier1_classmate") else "I heard you killed your first opponent without flinching."
			lines = [
				{"speaker": "Narrator", "text": "Tier 4: Defeat all 3 Division Representatives to claim their badges. After Tier 4, survival of the fittest begins."},
				{"speaker": "Class Monitor", "text": "%s Take our 3 badges if you think you're ready for Highschool." % tier1_note}
			]
		5:
			var path_text := "Path of Peace" if GameState.teacher_path == "peace" else ("Path of Poison" if GameState.teacher_path == "poison" else "your own path")
			lines = [
				{"speaker": "Narrator", "text": "Tier 5 Tuitions: Highschool's death battle begins. Test your skills before the Tier 6 Tournament."},
				{"speaker": "Tuition Instructor", "text": "Walking %s? Show me if you can survive the real rounds!" % path_text}
			]
	hud.start_dialogue("tier_%d_intro" % tier, lines)


func _on_dialogue_finished(sequence_id: String) -> void:
	if sequence_id.ends_with("_intro"):
		player.can_move = true
		SfxManager.start_fight_bgm()
		for opp in opponents:
			if is_instance_valid(opp):
				opp.start_combat()
	elif sequence_id == "interact":
		player.can_move = true


func _on_interactable_triggered(speaker: String, lines: Array[String]) -> void:
	player.can_move = false
	if speaker.begins_with("Teacher 1"):
		GameState.set_teacher_path("peace")
		_refresh_player_bonuses()
	elif speaker.begins_with("Teacher 2"):
		GameState.set_teacher_path("poison")
		_refresh_player_bonuses()
	var formatted: Array[Dictionary] = []
	for line in lines:
		formatted.append({"speaker": speaker, "text": line})
	hud.start_dialogue("interact", formatted)


func _refresh_player_bonuses() -> void:
	var base_hp := 100
	var base_regen := 26.0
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
	if not _fight_started or not player or not player.can_move:
		return
	if event.is_action_pressed("mercy"):
		for opp in opponents:
			if is_instance_valid(opp) and opp.can_offer_mercy():
				_grant_live_mercy(opp)
				get_viewport().set_input_as_handled()
				return


func _on_mercy_state_changed(_available: bool, _opp: OpponentBase) -> void:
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
	hud.set_mercy_available(false)
	if _all_opponents_resolved():
		SfxManager.stop_fight_bgm()
		_play_tier_outro(GameState.current_tier, true, true)
	else:
		player.can_move = true


func _on_opponent_hp_changed(current: int, max_hp: int, opp: OpponentBase) -> void:
	hud.set_opponent_info(opp.display_name, current, max_hp)


func _on_opponent_downed(_opponent_id: String, display_name: String, opp: OpponentBase) -> void:
	SfxManager.stop_all_combat_sfx()
	player.can_move = false
	pending_opponent = opp
	hud.show_morality_choice(display_name)


func _on_hud_choice_made(spared: bool) -> void:
	if is_instance_valid(pending_opponent):
		if GameState.current_tier == 4:
			GameState.collect_badge(pending_opponent.opponent_id)
		pending_opponent.resolve_choice(spared)
	pending_opponent = null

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
	var lines: Array[Dictionary] = []
	match tier:
		1:
			GameState.unlock_memory("tier1_first_fight")
			if live_mercy:
				lines = [
					{"speaker": "Classmate", "text": "You... lowered your fists? Even when you had me cornered? Maybe you aren't like the others here."},
					{"speaker": "Memory Fragment #1", "text": "A warm flash: two sisters watching you train in the rain... before everything went dark."}
				]
			elif last_spared:
				lines = [
					{"speaker": "Classmate", "text": "...You actually spared me? Watch your back out there, newcomer."},
					{"speaker": "Memory Fragment #1", "text": "A faint flash: two sisters watching you train in the rain... before everything went dark."}
				]
			else:
				lines = [
					{"speaker": "Narrator", "text": "Your classmate collapses. The classroom falls dead silent."},
					{"speaker": "Memory Fragment #1", "text": "A cold, forgotten promise: never lose, no matter who stands in front of you."}
				]
			hud.start_dialogue("tier_1_outro", lines, CombatHUD.EndAction.NEXT_TIER)
		2:
			lines = [
				{"speaker": "Narrator", "text": "The courtyard falls quiet. Survivors scatter toward the Tier 4 hall."},
				{"speaker": "Narrator", "text": "Only the Class Monitor remains between you and Highschool (Tier 5)."}
			]
			hud.start_dialogue("tier_2_outro", lines, CombatHUD.EndAction.NEXT_TIER)
		4:
			GameState.unlock_memory("act1_memories_restored")
			var summary := "Badges: %d/3 | Spared: %d | Killed: %d" % [GameState.collected_badges.size(), GameState.spared_opponents.size(), GameState.killed_opponents.size()]
			lines = [
				{"speaker": "Class Monitor", "text": "All three division badges are yours... From Tier 5 onward, no one holds back."},
				{"speaker": "Memory Fragment #2", "text": "Your childhood memories flood back! You remember your family—and why you came here: to stop your sister."},
				{"speaker": "Act 1 Complete", "text": "Primary (Tiers 1-4) cleared! %s. Proceeding to Tier 5 Tuitions." % summary}
			]
			hud.start_dialogue("tier_4_outro", lines, CombatHUD.EndAction.NEXT_TIER)
		5:
			var chosen := "Path of Peace" if GameState.teacher_path == "peace" else ("Path of Poison" if GameState.teacher_path == "poison" else "Unaligned")
			lines = [
				{"speaker": "Tuition Instructor", "text": "Good bout. Keep that sharpness for the Tier 6 Tournament."},
				{"speaker": "Tier 5 Complete", "text": "Teacher Path: %s. Next up: Tier 6 Tournament Arc!" % chosen}
			]
			hud.start_dialogue("tier_5_outro", lines, CombatHUD.EndAction.REPLAY)


func _on_next_tier_requested() -> void:
	var next_tier := 2
	if GameState.current_tier == 2:
		next_tier = 4
	elif GameState.current_tier == 4:
		next_tier = 5
	_load_tier(next_tier)


func _on_replay_requested() -> void:
	GameState.reset_run()
	_load_tier(1)


func _on_player_died() -> void:
	SfxManager.stop_fight_bgm()
	SfxManager.stop_all_combat_sfx()
	for opp in opponents:
		if is_instance_valid(opp):
			opp.is_active = false
	var lines: Array[Dictionary] = [
		{"speaker": "Defeated", "text": "You collapsed in the arena. Regroup and try again."}
	]
	hud.start_dialogue("player_defeated", lines, CombatHUD.EndAction.REPLAY)
