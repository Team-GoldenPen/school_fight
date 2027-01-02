extends Node

const SAMPLE_RATE := 22050.0
const FIGHT_BGM_BASE_DB := -8.0
const CALM_BGM_BASE_DB := -10.0
const BARK_BASE_DB := -2.0
const OPP_DMG_BASE_DB := -3.0
const KILL_BASE_DB := -1.0

var _kill_sfx: AudioStream = null
var _fight_bgm: AudioStream = null
var _calm_bgm: AudioStream = null
var _opp_damage_sfx: AudioStream = null
var _opp_bark_sfx: AudioStream = null
var _bgm_player: AudioStreamPlayer = null
var _calm_player: AudioStreamPlayer = null
var _bark_player: AudioStreamPlayer = null
var _opp_dmg_player: AudioStreamPlayer = null
var _bgm_active: bool = false
var _calm_active: bool = false
var _calm_tween: Tween = null
var bgm_volume: float = 0.8
var sfx_volume: float = 0.85


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	bgm_volume = GameState.bgm_volume
	sfx_volume = GameState.sfx_volume
	_kill_sfx = load("res://assets/audio/kill_sound.mp3")
	_fight_bgm = load("res://assets/audio/fight_bgm.mp3")
	if ResourceLoader.exists("res://assets/audio/prologue_calm.wav"):
		_calm_bgm = load("res://assets/audio/prologue_calm.wav")
	_opp_damage_sfx = load("res://assets/audio/opponent_damage.mp3")
	_opp_bark_sfx = load("res://assets/audio/opponent_bark.mp3")

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.volume_db = _scaled_db(FIGHT_BGM_BASE_DB, bgm_volume)
	_bgm_player.finished.connect(_on_bgm_finished)
	add_child(_bgm_player)

	_calm_player = AudioStreamPlayer.new()
	_calm_player.volume_db = _scaled_db(CALM_BGM_BASE_DB, bgm_volume)
	_calm_player.finished.connect(_on_calm_finished)
	add_child(_calm_player)

	_bark_player = AudioStreamPlayer.new()
	_bark_player.volume_db = _scaled_db(BARK_BASE_DB, sfx_volume)
	add_child(_bark_player)

	_opp_dmg_player = AudioStreamPlayer.new()
	_opp_dmg_player.volume_db = _scaled_db(OPP_DMG_BASE_DB, sfx_volume)
	add_child(_opp_dmg_player)


func _scaled_db(base_db: float, linear_scale: float) -> float:
	if linear_scale <= 0.01:
		return -80.0
	return base_db + linear_to_db(clampf(linear_scale, 0.01, 1.0))


func set_bgm_volume(value: float) -> void:
	bgm_volume = clampf(value, 0.0, 1.0)
	GameState.bgm_volume = bgm_volume
	GameState.save_settings()
	if _bgm_player:
		_bgm_player.volume_db = _scaled_db(FIGHT_BGM_BASE_DB, bgm_volume)
	if _calm_player and _calm_active:
		if _calm_tween:
			_calm_tween.kill()
			_calm_tween = null
		_calm_player.volume_db = _scaled_db(CALM_BGM_BASE_DB, bgm_volume)


func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	GameState.sfx_volume = sfx_volume
	GameState.save_settings()
	if _bark_player:
		_bark_player.volume_db = _scaled_db(BARK_BASE_DB, sfx_volume)
	if _opp_dmg_player:
		_opp_dmg_player.volume_db = _scaled_db(OPP_DMG_BASE_DB, sfx_volume)


func start_fight_bgm() -> void:
	if _bgm_active and _bgm_player.playing:
		return
	_bgm_active = true
	_bgm_player.stream = _fight_bgm
	_bgm_player.volume_db = _scaled_db(FIGHT_BGM_BASE_DB, bgm_volume)
	_bgm_player.play()


func stop_fight_bgm() -> void:
	_bgm_active = false
	if _bgm_player and _bgm_player.playing:
		_bgm_player.stop()


func _on_bgm_finished() -> void:
	if _bgm_active:
		_bgm_player.play()


func start_calm_bgm() -> void:
	if _calm_bgm == null:
		return
	if _calm_active and _calm_player.playing:
		return
	stop_fight_bgm()
	_calm_active = true
	if _calm_tween:
		_calm_tween.kill()
	_calm_player.stream = _calm_bgm
	var target_db := _scaled_db(CALM_BGM_BASE_DB, bgm_volume)
	if bgm_volume <= 0.01:
		_calm_player.volume_db = -80.0
		_calm_player.play()
		return
	_calm_player.volume_db = minf(-28.0, target_db)
	_calm_player.play()
	_calm_tween = create_tween()
	_calm_tween.tween_property(_calm_player, "volume_db", target_db, 0.9)


func stop_calm_bgm(fade: bool = true) -> void:
	_calm_active = false
	if _calm_tween:
		_calm_tween.kill()
		_calm_tween = null
	if not _calm_player or not _calm_player.playing:
		return
	if fade:
		_calm_tween = create_tween()
		_calm_tween.tween_property(_calm_player, "volume_db", -36.0, 0.45)
		_calm_tween.tween_callback(_calm_player.stop)
	else:
		_calm_player.stop()


func _on_calm_finished() -> void:
	if _calm_active:
		_calm_player.play()


func play_lava_fail() -> void:
	_play_tone(240.0, 95.0, 0.22, 0.22, true)


func play_goal_chime() -> void:
	_play_tone(587.3, 880.0, 0.24, 0.18, false)


func play_ui_confirm() -> void:
	_play_tone(520.0, 740.0, 0.06, 0.1, false)


func play_ui_cancel() -> void:
	_play_tone(420.0, 290.0, 0.07, 0.1, false)


func play_opponent_damage() -> void:
	if _opp_dmg_player and sfx_volume > 0.01:
		_opp_dmg_player.stream = _opp_damage_sfx
		_opp_dmg_player.volume_db = _scaled_db(OPP_DMG_BASE_DB, sfx_volume)
		_opp_dmg_player.play()


func play_opponent_bark() -> void:
	if _bark_player and sfx_volume > 0.01:
		_bark_player.stream = _opp_bark_sfx
		_bark_player.volume_db = _scaled_db(BARK_BASE_DB, sfx_volume)
		_bark_player.play()


func stop_opponent_bark() -> void:
	if _bark_player and _bark_player.playing:
		_bark_player.stop()


func stop_all_combat_sfx() -> void:
	stop_opponent_bark()
	if _opp_dmg_player and _opp_dmg_player.playing:
		_opp_dmg_player.stop()


func play_hit(heavy: bool = false) -> void:
	var freq := 110.0 if heavy else 165.0
	var dur := 0.14 if heavy else 0.08
	_play_tone(freq, 45.0, dur, 0.28, true)


func play_parry() -> void:
	_play_tone(920.0, 1320.0, 0.16, 0.24, false)


func play_dash() -> void:
	_play_tone(320.0, 120.0, 0.09, 0.14, true)


func play_jump() -> void:
	_play_tone(210.0, 440.0, 0.1, 0.16, false)


func play_blip() -> void:
	_play_tone(480.0, 520.0, 0.03, 0.08, false)


func play_choice(spared: bool) -> void:
	if spared:
		_play_tone(523.0, 784.0, 0.22, 0.2, false)
	elif sfx_volume > 0.01:
		var player := AudioStreamPlayer.new()
		player.stream = _kill_sfx
		player.volume_db = _scaled_db(KILL_BASE_DB, sfx_volume)
		add_child(player)
		player.play()
		player.finished.connect(player.queue_free)


func play_memory_flash() -> void:
	_play_tone(392.0, 659.0, 0.35, 0.16, false)


func _play_tone(start_freq: float, end_freq: float, duration: float, volume: float, add_noise: bool) -> void:
	var scaled_vol := volume * sfx_volume
	if scaled_vol <= 0.002:
		return
	var player := AudioStreamPlayer.new()
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = SAMPLE_RATE
	stream.buffer_length = duration + 0.05
	player.stream = stream
	player.volume_db = linear_to_db(scaled_vol)
	add_child(player)
	player.play()

	var playback := player.get_stream_playback() as AudioStreamGeneratorPlayback
	if playback:
		var total_frames := int(SAMPLE_RATE * duration)
		var phase := 0.0
		for i in range(total_frames):
			var t := float(i) / float(total_frames)
			var freq := lerpf(start_freq, end_freq, t)
			phase += freq / SAMPLE_RATE
			var wave := 1.0 if fmod(phase, 1.0) < 0.5 else -1.0
			if add_noise:
				wave = lerpf(wave, randf_range(-1.0, 1.0), 0.45)
			var env := (1.0 - t)
			var sample := wave * env * 0.5
			playback.push_frame(Vector2(sample, sample))

	get_tree().create_timer(duration + 0.06).timeout.connect(player.queue_free)
