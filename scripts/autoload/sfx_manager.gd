extends Node

const SAMPLE_RATE := 22050.0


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
		_play_tone(130.0, 55.0, 0.28, 0.26, true)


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
