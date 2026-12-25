extends Node

signal choice_recorded(opponent_id: String, spared: bool)
signal memory_unlocked(memory_id: String)
signal badge_collected(badge_id: String)
signal teacher_path_selected(path_name: String)
signal tier_changed(new_tier: int)
signal story_flag_set(flag_key: String, value: Variant)

var current_tier: int = 1
var spared_opponents: Array[String] = []
var killed_opponents: Array[String] = []
var unlocked_memories: Array[String] = []
var collected_badges: Array[String] = []
var teacher_path: String = ""
var bonus_max_hp: int = 0
var bonus_damage: int = 0
var bonus_stamina_regen: float = 0.0
var story_flags: Dictionary = {}
var prologue_completed: bool = false


func reset_run() -> void:
	current_tier = 1
	spared_opponents.clear()
	killed_opponents.clear()
	unlocked_memories.clear()
	collected_badges.clear()
	teacher_path = ""
	bonus_max_hp = 0
	bonus_damage = 0
	bonus_stamina_regen = 0.0
	story_flags.clear()
	prologue_completed = false
	tier_changed.emit(current_tier)


func set_tier(tier: int) -> void:
	current_tier = tier
	tier_changed.emit(current_tier)


func record_choice(opponent_id: String, spared: bool) -> void:
	if spared:
		if not spared_opponents.has(opponent_id):
			spared_opponents.append(opponent_id)
	else:
		if not killed_opponents.has(opponent_id):
			killed_opponents.append(opponent_id)
	choice_recorded.emit(opponent_id, spared)


func is_spared(opponent_id: String) -> bool:
	return spared_opponents.has(opponent_id)


func is_killed(opponent_id: String) -> bool:
	return killed_opponents.has(opponent_id)


func unlock_memory(memory_id: String) -> void:
	if not unlocked_memories.has(memory_id):
		unlocked_memories.append(memory_id)
		memory_unlocked.emit(memory_id)


func collect_badge(badge_id: String) -> void:
	if not collected_badges.has(badge_id):
		collected_badges.append(badge_id)
		badge_collected.emit(badge_id)


func set_teacher_path(path_name: String) -> void:
	teacher_path = path_name
	if path_name == "peace":
		bonus_max_hp = 30
		bonus_stamina_regen = 8.0
		bonus_damage = 0
	elif path_name == "poison":
		bonus_max_hp = 0
		bonus_stamina_regen = 0.0
		bonus_damage = 6
	teacher_path_selected.emit(path_name)


func set_story_flag(flag_key: String, value: Variant) -> void:
	story_flags[flag_key] = value
	story_flag_set.emit(flag_key, value)


func get_story_flag(flag_key: String, default_value: Variant = null) -> Variant:
	return story_flags.get(flag_key, default_value)
