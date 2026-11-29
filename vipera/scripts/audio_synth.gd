class_name AudioSynth
extends Node

var enabled: bool = true
var music_enabled: bool = true
var assets: AssetManager

var playback: AudioStreamGeneratorPlayback
var synth_player: AudioStreamPlayer
var bgm_player: AudioStreamPlayer
var sfx_pool: Array[AudioStreamPlayer] = []
var sfx_idx: int = 0

var sample_rate: float = 22050.0
var bgm_timer: float = 0.0
var bgm_step: int = 0
var is_boss_fight: bool = false
var current_bgm_key: String = ""
var active_tones: Array[Dictionary] = []

func _ready() -> void:
	# Yedek Synthesizer Oynatici
	synth_player = AudioStreamPlayer.new()
	var stream = AudioStreamGenerator.new()
	stream.mix_rate = sample_rate
	stream.buffer_length = 0.1
	synth_player.stream = stream
	synth_player.volume_db = -6.0
	add_child(synth_player)
	synth_player.play()
	playback = synth_player.get_stream_playback()
	
	# Gercek Muzik Oynatici
	bgm_player = AudioStreamPlayer.new()
	bgm_player.volume_db = -8.0
	add_child(bgm_player)
	
	# Gercek SFX Havuzu (Ayni anda 8 ses calabilir)
	for i in range(8):
		var p = AudioStreamPlayer.new()
		p.volume_db = -3.0
		add_child(p)
		sfx_pool.append(p)

func _process(delta: float) -> void:
	if not enabled:
		if playback: playback.clear_buffer()
		if bgm_player.playing: bgm_player.stop()
		return

	# Gercek Muzik Dosyasi Kontrolu
	var target_key = "boss" if is_boss_fight else "forest"
	var real_music = assets.get_music(target_key) if assets else null
	if real_music == null and target_key == "boss" and assets:
		real_music = assets.get_music("forest")

	if music_enabled and real_music != null:
		if current_bgm_key != target_key or not bgm_player.playing:
			current_bgm_key = target_key
			bgm_player.stream = real_music
			bgm_player.play()
	else:
		if bgm_player.playing:
			bgm_player.stop()
		current_bgm_key = ""
		# Gercek muzik yoksa yedek synth ritmi calar
		if music_enabled:
			var step_dur = 0.24 if is_boss_fight else 0.36
			bgm_timer += delta
			if bgm_timer >= step_dur:
				bgm_timer -= step_dur
				trigger_bgm_note(bgm_step)
				bgm_step = (bgm_step + 1) % 16

	if synth_player and not synth_player.playing:
		synth_player.play()
		playback = synth_player.get_stream_playback()
	if playback:
		fill_audio_buffer()

func _play_real_sfx(key: String, pitch_scale: float = 1.0) -> bool:
	if not enabled or assets == null:
		return false
	var stream = assets.get_sfx(key)
	if stream == null:
		return false
	var p = sfx_pool[sfx_idx]
	sfx_idx = (sfx_idx + 1) % sfx_pool.size()
	p.stream = stream
	p.pitch_scale = pitch_scale
	p.play()
	return true

func trigger_bgm_note(step: int) -> void:
	var calm_notes = [73.42, 0.0, 110.0, 0.0, 87.31, 0.0, 110.0, 130.81, 73.42, 0.0, 98.0, 0.0, 65.41, 0.0, 82.41, 0.0]
	var boss_notes = [73.42, 73.42, 146.83, 77.78, 73.42, 130.81, 110.0, 77.78, 65.41, 65.41, 130.81, 73.42, 87.31, 98.0, 110.0, 130.81]
	var freq = boss_notes[step] if is_boss_fight else calm_notes[step]
	if freq > 0.0:
		add_tone(freq, freq * 0.99, 0.28 if is_boss_fight else 0.42, 0.07 if is_boss_fight else 0.045, "triangle")

func add_tone(f_start: float, f_end: float, dur: float, vol: float, wave: String = "sine") -> void:
	if not enabled: return
	if active_tones.size() > 14: active_tones.remove_at(0)
	active_tones.append({"f1": f_start, "f2": f_end, "dur": dur, "time": 0.0, "vol": vol, "wave": wave, "phase": 0.0})

func fill_audio_buffer() -> void:
	var frames_available = playback.get_frames_available()
	if frames_available <= 0: return
	var dt = 1.0 / sample_rate
	for i in range(frames_available):
		var sample_val: float = 0.0
		for t_idx in range(active_tones.size() - 1, -1, -1):
			var t = active_tones[t_idx]
			t["time"] += dt
			if t["time"] >= t["dur"]:
				active_tones.remove_at(t_idx)
				continue
			var progress: float = t["time"] / t["dur"]
			var curr_freq: float = lerp(t["f1"], t["f2"], progress)
			t["phase"] = fmod(t["phase"] + curr_freq * dt, 1.0)
			var env: float = (1.0 - progress)
			if progress < 0.08: env *= (progress / 0.08)
			var raw: float = 0.0
			match t["wave"]:
				"sine": raw = sin(t["phase"] * TAU)
				"triangle": raw = 4.0 * abs(t["phase"] - 0.5) - 1.0
				"square": raw = 1.0 if t["phase"] < 0.5 else -1.0
				"noise": raw = randf_range(-1.0, 1.0)
			sample_val += raw * env * t["vol"]
		playback.push_frame(Vector2(clamp(sample_val, -0.85, 0.85), clamp(sample_val, -0.85, 0.85)))

func play_hit() -> void:
	if not _play_real_sfx("hit", randf_range(0.92, 1.08)):
		add_tone(240.0, 95.0, 0.09, 0.14, "triangle")
		add_tone(600.0, 180.0, 0.04, 0.06, "noise")

func play_crit_hit() -> void:
	if not _play_real_sfx("crit", randf_range(0.95, 1.05)):
		add_tone(520.0, 1040.0, 0.12, 0.18, "triangle")
		add_tone(1320.0, 880.0, 0.16, 0.12, "sine")

func play_xp(pitch_boost: float = 0.0) -> void:
	if not _play_real_sfx("xp", 1.0 + (pitch_boost / 800.0)):
		var base = 440.0 + pitch_boost
		add_tone(base, base * 1.35, 0.11, 0.12, "sine")

func play_level_up() -> void:
	if not _play_real_sfx("level_up"):
		add_tone(293.66, 293.66, 0.45, 0.14, "triangle")
		add_tone(440.00, 440.00, 0.50, 0.12, "sine")
		add_tone(523.25, 523.25, 0.55, 0.12, "sine")
		add_tone(659.25, 659.25, 0.65, 0.14, "triangle")

func play_card_pick() -> void:
	if not _play_real_sfx("level_up", 1.25):
		add_tone(330.0, 660.0, 0.16, 0.16, "triangle")
		add_tone(495.0, 990.0, 0.22, 0.14, "sine")

func play_coil_blast() -> void:
	if not _play_real_sfx("blast"):
		add_tone(140.0, 38.0, 0.42, 0.26, "triangle")
		add_tone(280.0, 65.0, 0.30, 0.15, "noise")

func play_boss_roar() -> void:
	if not _play_real_sfx("boss_roar"):
		add_tone(110.0, 42.0, 0.75, 0.28, "square")
		add_tone(165.0, 55.0, 0.70, 0.20, "triangle")
