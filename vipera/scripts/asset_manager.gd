class_name AssetManager
extends Node

var textures: Dictionary = {}
var sounds: Dictionary = {}
var music: Dictionary = {}
var font_title: Font
var font_ui: Font

func _ready() -> void:
	load_all_assets()

func load_all_assets() -> void:
	# Fontlar
	font_title = _try_load_font("res://assets/fonts/Cinzel-Bold.ttf")
	font_ui = _try_load_font("res://assets/fonts/Inter-SemiBold.ttf")
	
	# Yilan & Ortam Dokulari
	_try_load_tex("snake_head", "res://assets/sprites/snake/snake_head.png")
	_try_load_tex("scale_tex", "res://assets/sprites/snake/scale_tex.png")
	_try_load_tex("grass_tile", "res://assets/sprites/env/grass_tile.png")
	_try_load_tex("mushroom", "res://assets/sprites/env/mushroom.png")
	_try_load_tex("rune_stone", "res://assets/sprites/env/rune_stone.png")
	
	# Dusman & Boss Sprite'lari
	_try_load_tex("beetle", "res://assets/sprites/enemies/beetle.png")
	_try_load_tex("wolf", "res://assets/sprites/enemies/wolf.png")
	_try_load_tex("golem", "res://assets/sprites/enemies/golem.png")
	_try_load_tex("boss", "res://assets/sprites/enemies/boss.png")
	
	# VFX & Mermi Dokulari
	_try_load_tex("xp_gem", "res://assets/sprites/vfx/xp_gem.png")
	_try_load_tex("venom_orb", "res://assets/sprites/vfx/venom_orb.png")
	_try_load_tex("thorn", "res://assets/sprites/vfx/thorn.png")
	
	# Ses Efektleri (.wav veya .ogg)
	_try_load_sfx("hit", "res://assets/audio/sfx/hit")
	_try_load_sfx("crit", "res://assets/audio/sfx/crit")
	_try_load_sfx("xp", "res://assets/audio/sfx/xp")
	_try_load_sfx("level_up", "res://assets/audio/sfx/level_up")
	_try_load_sfx("blast", "res://assets/audio/sfx/blast")
	_try_load_sfx("boss_roar", "res://assets/audio/sfx/boss_roar")
	
	# Muzikler
	_try_load_music("forest", "res://assets/audio/music/bgm_forest")
	_try_load_music("boss", "res://assets/audio/music/bgm_boss")

func _try_load_tex(key: String, path: String) -> void:
	if ResourceLoader.exists(path):
		textures[key] = load(path)

func _try_load_sfx(key: String, base_path: String) -> void:
	for ext in [".wav", ".ogg", ".mp3"]:
		if ResourceLoader.exists(base_path + ext):
			sounds[key] = load(base_path + ext)
			return

func _try_load_music(key: String, base_path: String) -> void:
	for ext in [".ogg", ".mp3", ".wav"]:
		if ResourceLoader.exists(base_path + ext):
			music[key] = load(base_path + ext)
			return

func _try_load_font(path: String) -> Font:
	if ResourceLoader.exists(path):
		return load(path)
	return ThemeDB.fallback_font

func get_tex(key: String) -> Texture2D:
	return textures.get(key, null)

func get_sfx(key: String) -> AudioStream:
	return sounds.get(key, null)

func get_music(key: String) -> AudioStream:
	return music.get(key, null)
