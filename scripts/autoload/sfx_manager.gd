extends Node

const SAMPLE_RATE := 22050.0

var _kill_sfx: AudioStream = null
var _fight_bgm: AudioStream = null
var _opp_damage_sfx: AudioStream = null
var _opp_bark_sfx: AudioStream = null
var _bgm_player: AudioStreamPlayer = null
var _bark_player: AudioStreamPlayer = null
var _opp_dmg_player: AudioStreamPlayer = null
var _bgm_active: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_kill_sfx = load("res://assets/audio/kill_sound.mp3")
	_fight_bgm = load("res://assets/audio/fight_bgm.mp3")
	_opp_damage_sfx = load("res://assets/audio/opponent_damage.mp3")
	_opp_bark_sfx = load("res://assets/audio/opponent_bark.mp3")
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.volume_db = -8.0
	_bgm_player.finished.connect(_on_bgm_finished)
	add_child(_bgm_player)

	_bark_player = AudioStreamPlayer.new()
	_bark_player.volume_db = -2.0
	add_child(_bark_player)

	_opp_dmg_player = AudioStreamPlayer.new()
	_opp_dmg_player.volume_db = -3.0
	add_child(_opp_dmg_player)


func start_fight_bgm() -> void:
	if _bgm_active and _bgm_player.playing:
		return
	_bgm_active = true
	_bgm_player.stream = _fight_bgm
	_bgm_player.play()


func stop_fight_bgm() -> void:
	_bgm_active = false
	if _bgm_player and _bgm_player.playing:
		_bgm_player.stop()


func _on_bgm_finished() -> void:
	if _bgm_active:
		_bgm_player.play()


func play_opponent_damage() -> void:
	if _opp_dmg_player:
		_opp_dmg_player.stream = _opp_damage_sfx
		_opp_dmg_player.play()


func play_opponent_bark() -> void:
	if _bark_player:
		_bark_player.stream = _opp_bark_sfx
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
	else:
		var player := AudioStreamPlayer.new()
		player.stream = _kill_sfx
		player.volume_db = -1.0
		add_child(player)
		player.play()
		player.finished.connect(player.queue_free)


func play_memory_flash() -> void:
	_play_tone(392.0, 659.0, 0.35, 0.16, false)


func _play_tone(start_freq: float, end_freq: float, duration: float, volume: float, add_noise: bool) -> void:
	var player := AudioStreamPlayer.new()
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = SAMPLE_RATE
	stream.buffer_length = duration + 0.05
	player.stream = stream
	player.volume_db = linear_to_db(volume)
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
