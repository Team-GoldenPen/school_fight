extends Node

signal choice_recorded(opponent_id: String, spared: bool)
signal memory_unlocked(memory_id: String)
signal badge_collected(badge_id: String)
signal tier_changed(new_tier: int)

var current_tier: int = 1
var spared_opponents: Array[String] = []
var killed_opponents: Array[String] = []
var unlocked_memories: Array[String] = []
var collected_badges: Array[String] = []


func reset_run() -> void:
	current_tier = 1
	spared_opponents.clear()
	killed_opponents.clear()
	unlocked_memories.clear()
	collected_badges.clear()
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
