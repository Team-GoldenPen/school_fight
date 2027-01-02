extends Node

const SAVE_PATH := "user://save.json"
const SETTINGS_PATH := "user://settings.json"

signal choice_recorded(opponent_id: String, spared: bool)
signal memory_unlocked(memory_id: String)
signal badge_collected(badge_id: String)
signal teacher_path_selected(path_name: String)
signal tier_changed(new_tier: int)
signal story_flag_set(flag_key: String, value: Variant)

var current_tier: int = 1
var current_stage_name: String = "prologue_flashback"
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
var bgm_volume: float = 0.8
var sfx_volume: float = 0.85


func _ready() -> void:
	load_settings()


func reset_run() -> void:
	current_tier = 1
	current_stage_name = "prologue_flashback"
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
	current_stage_name = "tier_%d" % tier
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
	else:
		bonus_max_hp = 0
		bonus_stamina_regen = 0.0
		bonus_damage = 0
	teacher_path_selected.emit(path_name)


func set_story_flag(flag_key: String, value: Variant) -> void:
	story_flags[flag_key] = value
	story_flag_set.emit(flag_key, value)


func get_story_flag(flag_key: String, default_value: Variant = null) -> Variant:
	return story_flags.get(flag_key, default_value)


func save_run(stage_name: String = "") -> void:
	if not stage_name.is_empty():
		current_stage_name = stage_name
	var data := {
		"current_tier": current_tier,
		"current_stage_name": current_stage_name,
		"prologue_completed": prologue_completed,
		"spared_opponents": spared_opponents,
		"killed_opponents": killed_opponents,
		"unlocked_memories": unlocked_memories,
		"collected_badges": collected_badges,
		"teacher_path": teacher_path,
		"story_flags": story_flags,
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data, "  "))


func has_save() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	return parsed is Dictionary and parsed.has("current_stage_name")


func get_save_summary() -> String:
	if not has_save():
		return ""
	var parsed: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	var stage_id := str(parsed.get("current_stage_name", "prologue_flashback"))
	if stage_id.begins_with("tier_"):
		return "Tier %d" % int(parsed.get("current_tier", 1))
	match stage_id:
		"prologue_classroom":
			return "Prologue: Classroom"
		"prologue_lava":
			return "Prologue: After School"
		"prologue_home":
			return "Prologue: Evan's House"
		"prologue_dream":
			return "Prologue: Dream"
		_:
			return "Prologue"


func load_run() -> bool:
	if not has_save():
		return false
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not (parsed is Dictionary):
		return false
	reset_run()
	current_tier = int(parsed.get("current_tier", 1))
	current_stage_name = str(parsed.get("current_stage_name", "prologue_flashback"))
	prologue_completed = bool(parsed.get("prologue_completed", false))
	_copy_string_array(parsed.get("spared_opponents", []), spared_opponents)
	_copy_string_array(parsed.get("killed_opponents", []), killed_opponents)
	_copy_string_array(parsed.get("unlocked_memories", []), unlocked_memories)
	_copy_string_array(parsed.get("collected_badges", []), collected_badges)
	var flags_val = parsed.get("story_flags", {})
	if flags_val is Dictionary:
		story_flags = flags_val.duplicate(true)
	var saved_path := str(parsed.get("teacher_path", ""))
	if not saved_path.is_empty():
		set_teacher_path(saved_path)
	tier_changed.emit(current_tier)
	return true


func clear_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func save_settings() -> void:
	var data := {
		"bgm_volume": bgm_volume,
		"sfx_volume": sfx_volume,
	}
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data, "  "))


func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH))
	if parsed is Dictionary:
		bgm_volume = clampf(float(parsed.get("bgm_volume", 0.8)), 0.0, 1.0)
		sfx_volume = clampf(float(parsed.get("sfx_volume", 0.85)), 0.0, 1.0)


func _copy_string_array(source: Variant, target: Array[String]) -> void:
	target.clear()
	if source is Array:
		for item in source:
			target.append(str(item))
