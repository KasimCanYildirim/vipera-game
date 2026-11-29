extends Node2D

const WORLD_SIZE: float = 3600.0
const VIEW_W: float = 720.0
const VIEW_H: float = 1280.0
const SEGMENT_SPACING: float = 24.0
const WAVE_DURATION: float = 60.0

enum State { MENU, CLASS_SELECT, SHRINE, CODEX, PLAYING, PAUSED, CARD_SELECT, GAME_OVER }
var current_state: State = State.MENU

var assets: AssetManager
var synth: AudioSynth
var vignette_rect: ColorRect
var vignette_mat: ShaderMaterial

# Kalici Ilerleme (Meta-Progression) Verileri
var soul_gold: int = 0
var run_gold: int = 0
var meta_levels: Dictionary = {"meta_hp": 0, "meta_dmg": 0, "meta_spd": 0, "meta_greed": 0}
var unlocked_classes: Array[String] = ["emerald", "lightning_cobra"]

# Secili Yilan Sinifi ve Carpanlari
var selected_class_idx: int = 0
var snake_main_col: Color = Color(0.18, 0.80, 0.40)
var snake_dark_col: Color = Color(0.07, 0.36, 0.16)
var dmg_multiplier: float = 1.0
var atk_speed_multiplier: float = 1.0
var coil_dmg_multiplier: float = 1.0
var gold_multiplier: float = 1.0
var crit_chance: float = 0.10

var segments: Array[Vector2] = []
var head_angle: float = 0.0
var target_angle: float = 0.0
var move_speed: float = 280.0
var turn_speed: float = 6.4
var max_hp: float = 100.0
var hp: float = 100.0
var ghost_hp: float = 100.0
var shield_charges: int = 1
var invuln_timer: float = 0.0

var joy_active: bool = false
var joy_touch_id: int = -1
var joy_origin: Vector2 = Vector2.ZERO
var joy_current: Vector2 = Vector2.ZERO
const JOY_MAX_RADIUS: float = 85.0

var cam_pos: Vector2 = Vector2(WORLD_SIZE * 0.5, WORLD_SIZE * 0.5)
var shake_amount: float = 0.0
var hit_stop_timer: float = 0.0
var anim_time: float = 0.0
var wave_time: float = 0.0
var total_damage_dealt: float = 0.0

# Dalga ve Boss Sistemi
var wave_num: int = 1
var wave_countdown: float = WAVE_DURATION
var active_boss: Dictionary = {}
var boss_banner_timer: float = 0.0
var boss_projectiles: Array[Dictionary] = []
var boss_lasers: Array[Dictionary] = []
var boss_eggs: Array[Dictionary] = []

var score: int = 0
var high_score: int = 0
var kills: int = 0
var level: int = 1
var xp: float = 0.0
var xp_to_next: float = 45.0
var pickup_range: float = 110.0

var upgrades: Dictionary = {}
var weapon_timers: Dictionary = {"venom": 0.0, "thorn": 0.0, "lightning": 0.0, "aura": 0.0}
var coil_cooldown: float = 0.0

var enemies: Array[Dictionary] = []
var projectiles: Array[Dictionary] = []
var acid_pools: Array[Dictionary] = []
var lightning_bolts: Array[Dictionary] = []
var xp_gems: Array[Dictionary] = []
var particles: Array[Dictionary] = []
var shockwaves: Array[Dictionary] = []
var floating_texts: Array[Dictionary] = []
var damage_numbers: Array[Dictionary] = []
var props: Array[Dictionary] = []
var fireflies: Array[Dictionary] = []

var spawn_timer: float = 0.0
var current_choices: Array[Dictionary] = []
var card_anim_timers: Array[float] = [0.0, 0.0, 0.0]

var tutorial_step: int = 0
var tutorial_timer: float = 0.0
var codex_page: int = 0

# UI Dikdortgenleri
var play_btn_rect: Rect2 = Rect2(140, 600, 440, 92)
var shrine_btn_rect: Rect2 = Rect2(140, 712, 440, 82)
var codex_btn_rect: Rect2 = Rect2(140, 814, 440, 74)
var sound_btn_rect: Rect2 = Rect2(140, 910, 210, 60)
var music_btn_rect: Rect2 = Rect2(370, 910, 210, 60)

var pause_btn_rect: Rect2 = Rect2(636, 48, 64, 64)
var resume_btn_rect: Rect2 = Rect2(160, 560, 400, 88)
var menu_btn_rect: Rect2 = Rect2(160, 675, 400, 80)

var back_btn_rect: Rect2 = Rect2(40, 50, 150, 60)
var prev_page_rect: Rect2 = Rect2(60, 1150, 260, 72)
var next_page_rect: Rect2 = Rect2(400, 1150, 260, 72)

var class_rects: Array[Rect2] = [
	Rect2(45, 220, 630, 195),
	Rect2(45, 435, 630, 195),
	Rect2(45, 650, 630, 195),
	Rect2(45, 865, 630, 195)
]

var shrine_rects: Array[Rect2] = [
	Rect2(45, 250, 630, 195),
	Rect2(45, 465, 630, 195),
	Rect2(45, 680, 630, 195),
	Rect2(45, 895, 630, 195)
]

var card_rects: Array[Rect2] = [
	Rect2(45, 330, 630, 190),
	Rect2(45, 545, 630, 190),
	Rect2(45, 760, 630, 190)
]

func _ready() -> void:
	randomize()
	assets = AssetManager.new()
	add_child(assets)
	
	synth = AudioSynth.new()
	synth.assets = assets
	add_child(synth)
	
	setup_vignette_overlay()
	load_data()
	generate_world_props()
	init_fireflies()
	setup_demo_snake()

func setup_vignette_overlay() -> void:
	if not ResourceLoader.exists("res://shaders/vignette.gdshader"):
		return
	var cl = CanvasLayer.new()
	cl.layer = 5
	add_child(cl)
	vignette_rect = ColorRect.new()
	vignette_rect.size = Vector2(VIEW_W, VIEW_H)
	vignette_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette_mat = ShaderMaterial.new()
	vignette_mat.shader = load("res://shaders/vignette.gdshader")
	vignette_rect.material = vignette_mat
	cl.add_child(vignette_rect)

func load_data() -> void:
	var config = ConfigFile.new()
	if config.load("user://savegame.cfg") == OK:
		high_score = config.get_value("stats", "high_score", 0)
		soul_gold = config.get_value("stats", "soul_gold", 0)
		synth.enabled = config.get_value("settings", "sound_enabled", true)
		synth.music_enabled = config.get_value("settings", "music_enabled", true)
		for k in meta_levels.keys():
			meta_levels[k] = config.get_value("meta", k, 0)
		var saved_unlocks = config.get_value("meta", "unlocked_classes", ["emerald", "lightning_cobra"])
		unlocked_classes.clear()
		for u in saved_unlocks:
			unlocked_classes.append(str(u))

func save_data() -> void:
	var config = ConfigFile.new()
	config.set_value("stats", "high_score", high_score)
	config.set_value("stats", "soul_gold", soul_gold)
	config.set_value("settings", "sound_enabled", synth.enabled)
	config.set_value("settings", "music_enabled", synth.music_enabled)
	for k in meta_levels.keys():
		config.set_value("meta", k, meta_levels[k])
	config.set_value("meta", "unlocked_classes", unlocked_classes)
	config.save("user://savegame.cfg")

func get_meta_cost(upg: Dictionary) -> int:
	var lvl: int = meta_levels.get(upg["id"], 0)
	return upg["base_cost"] + lvl * upg["cost_step"]

func generate_world_props() -> void:
	props.clear()
	for i in range(320):
		var pos = Vector2(randf_range(100, WORLD_SIZE - 100), randf_range(100, WORLD_SIZE - 100))
		var p_type = "grass"
		var r = randf()
		if r > 0.90:
			p_type = "rune_stone"
		elif r > 0.72:
			p_type = "mushroom"
		elif r > 0.45:
			p_type = "moss"
		props.append({"pos": pos, "type": p_type, "size": randf_range(14.0, 34.0), "phase": randf() * TAU, "cooldown": 0.0})

func init_fireflies() -> void:
	fireflies.clear()
	for i in range(85):
		fireflies.append({"pos": Vector2(randf_range(0, WORLD_SIZE), randf_range(0, WORLD_SIZE)), "vel": Vector2(randf_range(-25, 25), randf_range(-30, -10)), "phase": randf() * TAU, "size": randf_range(2.2, 5.2)})

func setup_demo_snake() -> void:
	synth.is_boss_fight = false
	segments.clear()
	var center = Vector2(WORLD_SIZE * 0.5, WORLD_SIZE * 0.5)
	for i in range(14):
		segments.append(center - Vector2(i * SEGMENT_SPACING, 0))
	cam_pos = center
	head_angle = 0.0

func start_game_with_class(idx: int) -> void:
	selected_class_idx = idx
	var classes = CardData.get_snake_classes()
	var cls = classes[idx]
	
	var bonus_hp = meta_levels["meta_hp"] * 20.0
	var bonus_dmg = 1.0 + meta_levels["meta_dmg"] * 0.08
	var bonus_spd = 1.0 + meta_levels["meta_spd"] * 0.06
	var bonus_pickup = meta_levels["meta_greed"] * 25.0
	gold_multiplier = 1.0 + meta_levels["meta_greed"] * 0.15
	
	snake_main_col = cls["main_col"]
	snake_dark_col = cls["dark_col"]
	max_hp = cls["hp"] + bonus_hp
	hp = max_hp
	ghost_hp = max_hp
	move_speed = cls["speed"]
	turn_speed = cls["turn"]
	dmg_multiplier = cls["dmg_mult"] * bonus_dmg
	atk_speed_multiplier = cls["atk_spd_mult"] * bonus_spd
	coil_dmg_multiplier = cls["coil_mult"]
	pickup_range = cls["pickup"] + bonus_pickup
	shield_charges = cls["shields"]
	crit_chance = cls.get("crit_chance", 0.10)
	
	segments.clear()
	var start_pos = Vector2(WORLD_SIZE * 0.5, WORLD_SIZE * 0.5)
	for i in range(10):
		segments.append(start_pos - Vector2(i * SEGMENT_SPACING, 0))
	cam_pos = start_pos
	head_angle = 0.0
	target_angle = 0.0
	
	invuln_timer = 0.0
	coil_cooldown = 0.0
	hit_stop_timer = 0.0
	score = 0
	run_gold = 0
	kills = 0
	level = 1
	xp = 0.0
	xp_to_next = 45.0
	wave_time = 0.0
	total_damage_dealt = 0.0
	spawn_timer = 0.0
	
	wave_num = 1
	wave_countdown = WAVE_DURATION
	active_boss.clear()
	synth.is_boss_fight = false
	boss_banner_timer = 0.0
	boss_projectiles.clear()
	boss_lasers.clear()
	boss_eggs.clear()
	
	tutorial_step = 1
	tutorial_timer = 0.0
	
	upgrades.clear()
	upgrades[cls["start_weapon"]] = 1
	weapon_timers = {"venom": 0.0, "thorn": 0.0, "lightning": 0.0, "aura": 0.0}
	
	enemies.clear()
	projectiles.clear()
	acid_pools.clear()
	lightning_bolts.clear()
	xp_gems.clear()
	particles.clear()
	shockwaves.clear()
	floating_texts.clear()
	damage_numbers.clear()
	
	joy_active = false
	joy_touch_id = -1
	current_state = State.PLAYING
	synth.play_level_up()
	
	for i in range(8):
		spawn_enemy()

func get_upg(id: String) -> int:
	return upgrades.get(id, 0)

func grow_snake(count: int) -> void:
	for i in range(count):
		var tail = segments[segments.size() - 1]
		segments.append(tail)

func spawn_particles(world_pos: Vector2, col: Color, count: int, speed_max: float = 220.0) -> void:
	for i in range(count):
		var ang = randf() * TAU
		var spd = randf_range(45.0, speed_max)
		particles.append({"pos": world_pos, "vel": Vector2(cos(ang), sin(ang)) * spd, "color": col, "size": randf_range(3.0, 6.5), "life": randf_range(0.25, 0.55)})

func add_floating_text(world_pos: Vector2, txt: String, col: Color) -> void:
	floating_texts.append({"pos": world_pos, "text": txt, "color": col, "life": 0.85})

func add_damage_number(world_pos: Vector2, dmg: float, is_crit: bool) -> void:
	if damage_numbers.size() > 65:
		damage_numbers.remove_at(0)
	var offset = Vector2(randf_range(-16, 16), -12)
	damage_numbers.append({
		"pos": world_pos + offset,
		"vel": Vector2(randf_range(-25, 25), -85.0 if is_crit else -55.0),
		"val": int(round(dmg)),
		"crit": is_crit,
		"life": 0.65 if is_crit else 0.45
	})

func spawn_boss() -> void:
	var ang = randf() * TAU
	var pos = segments[0] + Vector2(cos(ang), sin(ang)) * 620.0
	pos.x = clamp(pos.x, 150.0, WORLD_SIZE - 150.0)
	pos.y = clamp(pos.y, 150.0, WORLD_SIZE - 150.0)
	
	var scale_factor = pow(2.35, wave_num - 1)
	var boss_hp = 480.0 * scale_factor
	var boss_spd = min(225.0, 112.0 + (wave_num - 1) * 18.0)
	var boss_dmg = 24.0 + (wave_num - 1) * 8.0
	
	var boss_names = [
		"KADİM ORMAN MUHAFIZI",
		"GÖLGE KÖK EJDERİ",
		"KANLI AY TİTANI",
		"HİÇLİK ENGELENĞİ"
	]
	var b_name = boss_names[min(wave_num - 1, boss_names.size() - 1)]
	if wave_num > boss_names.size():
		b_name = "KADİM TİTAN LV.%d" % wave_num
		
	var archetype = "ring"
	if wave_num == 2:
		archetype = "laser"
	elif wave_num == 3:
		archetype = "summoner"
	elif wave_num >= 4:
		archetype = "hybrid"
		
	active_boss = {
		"name": b_name,
		"archetype": archetype,
		"pos": pos,
		"hp": boss_hp,
		"max_hp": boss_hp,
		"speed": boss_spd,
		"radius": 52.0,
		"dmg": boss_dmg,
		"flash": 0.0,
		"atk_timer": 2.2,
		"special_timer": 3.4,
		"dash_timer": 4.2,
		"dash_vel": Vector2.ZERO
	}
	synth.is_boss_fight = true
	boss_banner_timer = 3.2
	shake_amount = 22.0
	synth.play_boss_roar()
	shockwaves.append({"pos": pos, "radius": 25.0, "max_r": 320.0, "speed": 500.0, "life": 0.55, "color": Color(1.3, 0.25, 0.25)})

func spawn_enemy() -> void:
	if enemies.size() >= 140:
		return
	var ang = randf() * TAU
	var dist = randf_range(680.0, 920.0)
	var pos = segments[0] + Vector2(cos(ang), sin(ang)) * dist
	pos.x = clamp(pos.x, 80.0, WORLD_SIZE - 80.0)
	pos.y = clamp(pos.y, 80.0, WORLD_SIZE - 80.0)
	var diff = 1.0 + (wave_time / 40.0) + (wave_num - 1) * 0.45
	var roll = randf()
	var e_type = "beetle"
	var e_hp = 18.0 * diff
	var e_spd = randf_range(95.0, 130.0)
	var e_rad = 16.0
	var e_col = Color(0.85, 0.24, 0.32)
	var e_xp = 12.0
	if (wave_time > 25.0 or wave_num > 1) and roll > 0.85:
		e_type = "golem"
		e_hp = 85.0 * diff
		e_spd = 72.0
		e_rad = 28.0
		e_col = Color(0.65, 0.25, 0.85)
		e_xp = 40.0
	elif (wave_time > 10.0 or wave_num > 1) and roll > 0.60:
		e_type = "wolf"
		e_hp = 26.0 * diff
		e_spd = 168.0
		e_rad = 18.0
		e_col = Color(1.05, 0.52, 0.20)
		e_xp = 20.0
	enemies.append({"pos": pos, "type": e_type, "hp": e_hp, "max_hp": e_hp, "speed": e_spd, "radius": e_rad, "color": e_col, "xp": e_xp, "flash": 0.0, "phase": randf() * TAU})

func open_card_selection() -> void:
	current_state = State.CARD_SELECT
	joy_active = false
	synth.play_level_up()
	
	var pool: Array[Dictionary] = []
	for evo in CardData.get_evolution_cards():
		if get_upg(evo["id"]) == 0 and get_upg(evo["req1"]) >= 3 and get_upg(evo["req2"]) >= 3:
			pool.append(evo)
			
	var normal_pool: Array[Dictionary] = []
	for c in CardData.get_all_cards():
		if get_upg(c["id"]) < c["max_lvl"]:
			normal_pool.append(c)
	if normal_pool.is_empty():
		normal_pool = CardData.get_all_cards()
	normal_pool.shuffle()
	
	pool.append_array(normal_pool)
	current_choices = pool.slice(0, min(3, pool.size()))
	card_anim_timers = [0.0, 0.0, 0.0]

func apply_card(card: Dictionary) -> void:
	var id: String = card["id"]
	upgrades[id] = get_upg(id) + 1
	synth.play_card_pick()
	match id:
		"venom_node", "thorn_ring", "lightning_node":
			grow_snake(1)
		"swift_slither":
			move_speed *= 1.15
			turn_speed *= 1.12
			pickup_range += 35.0
		"vital_scales":
			max_hp += 25.0
			hp = min(max_hp, hp + 45.0)
			grow_snake(2)
		"amber_shield":
			shield_charges += 2
		"soul_magnet":
			pickup_range += 110.0
			grow_snake(1)
		"apex_serpent":
			grow_snake(3)
			hp = max_hp
			crit_chance += 0.12
		"evo_plague", "evo_storm", "evo_bloodthorn":
			grow_snake(2)
			shake_amount = 14.0
	current_state = State.PLAYING

func handle_ui_click(pos: Vector2) -> void:
	match current_state:
		State.MENU:
			if play_btn_rect.has_point(pos):
				current_state = State.CLASS_SELECT
				synth.play_xp(100.0)
			elif shrine_btn_rect.has_point(pos):
				current_state = State.SHRINE
				synth.play_xp(140.0)
			elif codex_btn_rect.has_point(pos):
				current_state = State.CODEX
				codex_page = 0
				synth.play_xp(180.0)
			elif sound_btn_rect.has_point(pos):
				synth.enabled = !synth.enabled
				save_data()
				if synth.enabled:
					synth.play_xp()
			elif music_btn_rect.has_point(pos):
				synth.music_enabled = !synth.music_enabled
				save_data()
				synth.play_xp(120.0)
		State.CLASS_SELECT:
			if back_btn_rect.has_point(pos):
				current_state = State.MENU
				return
			var classes = CardData.get_snake_classes()
			for i in range(class_rects.size()):
				if class_rects[i].has_point(pos):
					var cls = classes[i]
					if unlocked_classes.has(cls["id"]):
						start_game_with_class(i)
					else:
						var cost: int = cls["unlock_cost"]
						if soul_gold >= cost:
							soul_gold -= cost
							unlocked_classes.append(cls["id"])
							save_data()
							synth.play_level_up()
					break
		State.SHRINE:
			if back_btn_rect.has_point(pos):
				current_state = State.MENU
				return
			var metas = CardData.get_meta_upgrades()
			for i in range(shrine_rects.size()):
				if shrine_rects[i].has_point(pos):
					var m = metas[i]
					var lvl: int = meta_levels[m["id"]]
					var cost = get_meta_cost(m)
					if lvl < m["max_lvl"] and soul_gold >= cost:
						soul_gold -= cost
						meta_levels[m["id"]] = lvl + 1
						save_data()
						synth.play_card_pick()
					break
		State.CODEX:
			if back_btn_rect.has_point(pos):
				current_state = State.MENU
			elif prev_page_rect.has_point(pos):
				codex_page = max(0, codex_page - 1)
				synth.play_xp()
			elif next_page_rect.has_point(pos):
				var total_cards = CardData.get_all_cards().size() + CardData.get_evolution_cards().size()
				var max_page = int(ceil(float(total_cards) / 3.0))
				codex_page = min(max_page, codex_page + 1)
				synth.play_xp()
		State.PLAYING:
			if pause_btn_rect.has_point(pos):
				current_state = State.PAUSED
				joy_active = false
		State.PAUSED:
			if resume_btn_rect.has_point(pos):
				current_state = State.PLAYING
			elif menu_btn_rect.has_point(pos):
				soul_gold += run_gold
				save_data()
				current_state = State.MENU
				setup_demo_snake()
		State.CARD_SELECT:
			for i in range(current_choices.size()):
				if card_rects[i].has_point(pos) and card_anim_timers[i] > 0.35:
					apply_card(current_choices[i])
					break
		State.GAME_OVER:
			if menu_btn_rect.has_point(pos):
				current_state = State.MENU
				setup_demo_snake()
			else:
				start_game_with_class(selected_class_idx)

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if current_state != State.PLAYING or pause_btn_rect.has_point(event.position):
				handle_ui_click(event.position)
				return
			if not joy_active:
				joy_active = true
				joy_touch_id = event.index
				joy_origin = event.position
				joy_current = event.position
		else:
			if event.index == joy_touch_id:
				joy_active = false
				joy_touch_id = -1
	elif event is InputEventScreenDrag:
		if joy_active and event.index == joy_touch_id:
			joy_current = event.position
			var delta_vec = joy_current - joy_origin
			if delta_vec.length() > 10.0:
				target_angle = delta_vec.angle()
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				if current_state != State.PLAYING or pause_btn_rect.has_point(event.position):
					handle_ui_click(event.position)
					return
				joy_active = true
				joy_origin = event.position
				joy_current = event.position
			else:
				joy_active = false
	elif event is InputEventMouseMotion and joy_active and joy_touch_id == -1:
		joy_current = event.position
		var delta_vec = joy_current - joy_origin
		if delta_vec.length() > 10.0:
			target_angle = delta_vec.angle()

func _process(delta: float) -> void:
	anim_time += delta
	update_vignette_shader()
	
	for ff in fireflies:
		ff["pos"] += ff["vel"] * delta
		ff["pos"].x += sin(anim_time * 1.8 + ff["phase"]) * 16.0 * delta
		if ff["pos"].y < 0: ff["pos"].y = WORLD_SIZE
		if ff["pos"].x < 0: ff["pos"].x = WORLD_SIZE
		if ff["pos"].x > WORLD_SIZE: ff["pos"].x = 0
	if shake_amount > 0:
		shake_amount = max(0.0, shake_amount - delta * 36.0)
	if boss_banner_timer > 0:
		boss_banner_timer -= delta
	if ghost_hp > hp:
		ghost_hp = max(hp, ghost_hp - delta * 38.0)
	else:
		ghost_hp = hp

	for i in range(particles.size() - 1, -1, -1):
		particles[i]["pos"] += particles[i]["vel"] * delta
		particles[i]["vel"] *= 0.92
		particles[i]["life"] -= delta
		if particles[i]["life"] <= 0:
			particles.remove_at(i)
	for i in range(shockwaves.size() - 1, -1, -1):
		shockwaves[i]["radius"] += shockwaves[i]["speed"] * delta
		shockwaves[i]["life"] -= delta
		if shockwaves[i]["life"] <= 0:
			shockwaves.remove_at(i)
	for i in range(lightning_bolts.size() - 1, -1, -1):
		lightning_bolts[i]["life"] -= delta
		if lightning_bolts[i]["life"] <= 0:
			lightning_bolts.remove_at(i)
	for i in range(floating_texts.size() - 1, -1, -1):
		floating_texts[i]["pos"].y -= 45.0 * delta
		floating_texts[i]["life"] -= delta
		if floating_texts[i]["life"] <= 0:
			floating_texts.remove_at(i)
	for i in range(damage_numbers.size() - 1, -1, -1):
		damage_numbers[i]["pos"] += damage_numbers[i]["vel"] * delta
		damage_numbers[i]["vel"].y += 140.0 * delta
		damage_numbers[i]["life"] -= delta
		if damage_numbers[i]["life"] <= 0:
			damage_numbers.remove_at(i)

	if current_state in [State.MENU, State.CLASS_SELECT, State.SHRINE, State.CODEX]:
		head_angle += sin(anim_time * 0.9) * 0.8 * delta
		update_snake_kinematics(140.0 * delta)
		cam_pos = segments[0]
		queue_redraw()
		return
	if current_state == State.CARD_SELECT:
		for i in range(3):
			card_anim_timers[i] = min(1.0, card_anim_timers[i] + delta * (3.2 - i * 0.45))
		queue_redraw()
		return
	if current_state != State.PLAYING:
		queue_redraw()
		return

	if hit_stop_timer > 0:
		hit_stop_timer -= delta
		queue_redraw()
		return

	wave_time += delta
	if tutorial_step > 0 and tutorial_step <= 3:
		tutorial_timer += delta
		if tutorial_timer > 6.5:
			tutorial_timer = 0.0
			tutorial_step += 1

	if active_boss.is_empty():
		wave_countdown -= delta
		if wave_countdown <= 0.0:
			wave_countdown = 0.0
			spawn_boss()

	if invuln_timer > 0:
		invuln_timer -= delta
	if coil_cooldown > 0:
		coil_cooldown -= delta

	var kb_dir = Vector2.ZERO
	if Input.is_action_pressed("ui_right"): kb_dir.x += 1
	if Input.is_action_pressed("ui_left"): kb_dir.x -= 1
	if Input.is_action_pressed("ui_down"): kb_dir.y += 1
	if Input.is_action_pressed("ui_up"): kb_dir.y -= 1
	if kb_dir.length() > 0.1:
		target_angle = kb_dir.angle()

	head_angle = lerp_angle(head_angle, target_angle, turn_speed * delta)
	update_snake_kinematics(move_speed * delta)
	cam_pos = cam_pos.lerp(segments[0], 8.5 * delta)
	check_coil_attack()
	update_weapons(delta)
	update_projectiles(delta)
	update_acid_pools(delta)

	spawn_timer -= delta
	if spawn_timer <= 0:
		spawn_enemy()
		spawn_timer = max(0.28, 1.35 - (wave_time * 0.012))

	update_enemies(delta)
	update_boss(delta)
	update_xp_gems(delta)
	queue_redraw()

func update_vignette_shader() -> void:
	if vignette_mat == null:
		return
	var target_col = Color(0.0, 0.0, 0.0, 1.0)
	var target_int = 0.45
	if current_state == State.PLAYING:
		var hp_pct = hp / max(1.0, max_hp)
		if hp_pct < 0.30:
			var pulse = 0.5 + 0.5 * sin(anim_time * 8.0)
			target_col = Color(0.45, 0.02, 0.04, 1.0)
			target_int = 0.65 + pulse * 0.35
		elif not active_boss.is_empty():
			target_col = Color(0.22, 0.02, 0.05, 1.0)
			target_int = 0.62
	vignette_mat.set_shader_parameter("vignette_color", target_col)
	vignette_mat.set_shader_parameter("intensity", target_int)

func update_snake_kinematics(step: float) -> void:
	var dir = Vector2(cos(head_angle), sin(head_angle))
	var next_head = segments[0] + dir * step
	if next_head.x < 60.0:
		next_head.x = 60.0
		head_angle = Vector2(-dir.x, dir.y).angle()
		target_angle = head_angle
	elif next_head.x > WORLD_SIZE - 60.0:
		next_head.x = WORLD_SIZE - 60.0
		head_angle = Vector2(-dir.x, dir.y).angle()
		target_angle = head_angle
	if next_head.y < 60.0:
		next_head.y = 60.0
		head_angle = Vector2(dir.x, -dir.y).angle()
		target_angle = head_angle
	elif next_head.y > WORLD_SIZE - 60.0:
		next_head.y = WORLD_SIZE - 60.0
		head_angle = Vector2(dir.x, -dir.y).angle()
		target_angle = head_angle
	segments[0] = next_head
	for i in range(1, segments.size()):
		var prev = segments[i - 1]
		var curr = segments[i]
		var diff = prev - curr
		var dist = diff.length()
		if dist > SEGMENT_SPACING:
			segments[i] = prev - diff.normalized() * SEGMENT_SPACING

func check_coil_attack() -> void:
	if coil_cooldown > 0 or segments.size() < 9:
		return
	var head = segments[0]
	for i in range(7, segments.size()):
		if head.distance_to(segments[i]) < 34.0:
			var center = Vector2.ZERO
			for k in range(0, i + 1):
				center += segments[k]
			center /= float(i + 1)
			var max_r = 120.0
			for k in range(0, i + 1):
				max_r = max(max_r, center.distance_to(segments[k]) + 35.0)
			coil_cooldown = 1.6
			var dmg = (42.0 + level * 8.0) * coil_dmg_multiplier * dmg_multiplier * (1.0 + get_upg("coil_nova") * 0.45)
			shockwaves.append({"pos": center, "radius": 20.0, "max_r": max_r, "speed": max_r * 2.8, "life": 0.4, "color": Color(0.25, 1.25, 0.75)})
			synth.play_coil_blast()
			shake_amount = 14.0
			hit_stop_timer = 0.03
			add_floating_text(center, "ZEHİR GİRDABI!", Color(0.3, 1.3, 0.8))
			for e in enemies:
				if e["pos"].distance_to(center) <= max_r:
					damage_enemy(e, dmg, Color(0.3, 1.3, 0.8))
			for egg in boss_eggs:
				if egg["pos"].distance_to(center) <= max_r + 22.0:
					egg["hp"] -= dmg
			if not active_boss.is_empty() and active_boss["pos"].distance_to(center) <= max_r + active_boss["radius"]:
				damage_boss(dmg * 1.2, Color(0.3, 1.3, 0.8))
			break

func get_nearest_target(from_pos: Vector2, max_dist: float) -> Vector2:
	var best_pos: Vector2 = Vector2.INF
	var best_d = max_dist
	if not active_boss.is_empty():
		var bd = from_pos.distance_to(active_boss["pos"])
		if bd < best_d:
			best_d = bd
			best_pos = active_boss["pos"]
	for egg in boss_eggs:
		var ed = from_pos.distance_to(egg["pos"])
		if ed < best_d:
			best_d = ed
			best_pos = egg["pos"]
	for e in enemies:
		var d = from_pos.distance_to(e["pos"])
		if d < best_d:
			best_d = d
			best_pos = e["pos"]
	return best_pos

func update_weapons(delta: float) -> void:
	var haste = atk_speed_multiplier * (1.0 + get_upg("apex_serpent") * 0.30)
	var v_lvl = get_upg("venom_node")
	var has_plague = get_upg("evo_plague") > 0
	if v_lvl > 0:
		weapon_timers["venom"] -= delta * haste
		if weapon_timers["venom"] <= 0:
			var target_pos = get_nearest_target(segments[0], 560.0)
			if target_pos != Vector2.INF:
				weapon_timers["venom"] = max(0.28, 1.05 - v_lvl * 0.09)
				var dir = (target_pos - segments[0]).normalized()
				projectiles.append({
					"type": "venom",
					"pos": segments[0],
					"vel": dir * 560.0,
					"dmg": (14.0 + v_lvl * 7.0) * dmg_multiplier,
					"radius": 10.0 if has_plague else 8.0,
					"color": Color(0.45, 1.4, 0.35) if has_plague else Color(0.35, 1.3, 0.45),
					"life": 1.1,
					"pierce": 1 + int(v_lvl / 3),
					"evo_plague": has_plague
				})
	var t_lvl = get_upg("thorn_ring")
	var has_bloodthorn = get_upg("evo_bloodthorn") > 0
	if t_lvl > 0:
		weapon_timers["thorn"] -= delta * haste
		if weapon_timers["thorn"] <= 0:
			weapon_timers["thorn"] = max(0.60, 1.85 - t_lvl * 0.14)
			var count = 3 + t_lvl
			var origin_idx = min(2, segments.size() - 1)
			for k in range(count):
				var ang = head_angle + (k * TAU / float(count))
				projectiles.append({
					"type": "thorn",
					"pos": segments[origin_idx],
					"vel": Vector2(cos(ang), sin(ang)) * 480.0,
					"dmg": (11.0 + t_lvl * 5.0) * dmg_multiplier,
					"radius": 7.0 if has_bloodthorn else 6.0,
					"color": Color(1.3, 0.25, 0.35) if has_bloodthorn else Color(1.1, 0.85, 0.35),
					"life": 0.85,
					"pierce": 3 if has_bloodthorn else 1,
					"lifesteal": 1.5 if has_bloodthorn else 0.0
				})
	var l_lvl = get_upg("lightning_node")
	var has_storm = get_upg("evo_storm") > 0
	if l_lvl > 0:
		weapon_timers["lightning"] -= delta * haste
		if weapon_timers["lightning"] <= 0:
			var origin = segments[min(3, segments.size() - 1)]
			var first_pos = get_nearest_target(origin, 520.0)
			if first_pos != Vector2.INF:
				weapon_timers["lightning"] = max(0.65, 2.1 - l_lvl * 0.18)
				var bounces = (2 + l_lvl) * (2 if has_storm else 1)
				var curr_pos = origin
				var hit_list: Array = []
				var boss_hit = false
				for b in range(bounces):
					var nxt_enemy: Dictionary = {}
					var bd = 360.0
					var target_is_boss = false
					if not active_boss.is_empty() and not boss_hit and curr_pos.distance_to(active_boss["pos"]) < bd:
						bd = curr_pos.distance_to(active_boss["pos"])
						target_is_boss = true
					for e in enemies:
						if not hit_list.has(e) and curr_pos.distance_to(e["pos"]) < bd:
							bd = curr_pos.distance_to(e["pos"])
							nxt_enemy = e
							target_is_boss = false
					if target_is_boss:
						boss_hit = true
						lightning_bolts.append({"p1": curr_pos, "p2": active_boss["pos"], "life": 0.18})
						damage_boss((18.0 + l_lvl * 8.0) * dmg_multiplier, Color(0.4, 0.85, 1.4))
						curr_pos = active_boss["pos"]
						if has_storm:
							trigger_storm_nova(curr_pos, (14.0 + l_lvl * 5.0) * dmg_multiplier)
					elif not nxt_enemy.is_empty():
						hit_list.append(nxt_enemy)
						lightning_bolts.append({"p1": curr_pos, "p2": nxt_enemy["pos"], "life": 0.18})
						damage_enemy(nxt_enemy, (18.0 + l_lvl * 8.0) * dmg_multiplier, Color(0.4, 0.85, 1.4))
						curr_pos = nxt_enemy["pos"]
						if has_storm:
							trigger_storm_nova(curr_pos, (14.0 + l_lvl * 5.0) * dmg_multiplier)
					else:
						break
	var a_lvl = get_upg("venom_aura")
	if a_lvl > 0:
		weapon_timers["aura"] -= delta * haste
		if weapon_timers["aura"] <= 0:
			weapon_timers["aura"] = 0.45
			var aura_r = 68.0 + a_lvl * 14.0
			var aura_dmg = (7.0 + a_lvl * 4.5) * dmg_multiplier
			for e in enemies:
				for s_idx in range(0, segments.size(), 2):
					if e["pos"].distance_to(segments[s_idx]) <= aura_r:
						damage_enemy(e, aura_dmg, Color(0.65, 0.35, 1.2))
						break
			if not active_boss.is_empty():
				for s_idx in range(0, segments.size(), 2):
					if active_boss["pos"].distance_to(segments[s_idx]) <= aura_r + active_boss["radius"]:
						damage_boss(aura_dmg, Color(0.65, 0.35, 1.2))
						break

func trigger_storm_nova(pos: Vector2, dmg: float) -> void:
	shockwaves.append({"pos": pos, "radius": 8.0, "max_r": 85.0, "speed": 320.0, "life": 0.25, "color": Color(0.35, 0.9, 1.4)})
	for e in enemies:
		if e["pos"].distance_to(pos) <= 85.0:
			damage_enemy(e, dmg, Color(0.35, 0.9, 1.4))

func update_acid_pools(delta: float) -> void:
	for i in range(acid_pools.size() - 1, -1, -1):
		var pool = acid_pools[i]
		pool["life"] -= delta
		pool["tick"] -= delta
		if pool["life"] <= 0:
			acid_pools.remove_at(i)
			continue
		if pool["tick"] <= 0:
			pool["tick"] = 0.35
			for e in enemies:
				if e["pos"].distance_to(pool["pos"]) <= pool["radius"]:
					damage_enemy(e, pool["dmg"], Color(0.3, 1.3, 0.45))
			if not active_boss.is_empty() and active_boss["pos"].distance_to(pool["pos"]) <= pool["radius"] + active_boss["radius"]:
				damage_boss(pool["dmg"], Color(0.3, 1.3, 0.45))

func update_projectiles(delta: float) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var p = projectiles[i]
		p["pos"] += p["vel"] * delta
		p["life"] -= delta
		if p["life"] <= 0:
			projectiles.remove_at(i)
			continue
		if not active_boss.is_empty():
			if p["pos"].distance_to(active_boss["pos"]) <= p["radius"] + active_boss["radius"]:
				damage_boss(p["dmg"], p["color"])
				if p.get("evo_plague", false):
					acid_pools.append({"pos": p["pos"], "radius": 65.0, "dmg": p["dmg"] * 0.45, "life": 3.0, "tick": 0.1})
				if p.get("lifesteal", 0.0) > 0:
					hp = min(max_hp, hp + p["lifesteal"])
				p["pierce"] -= 1
				if p["pierce"] <= 0:
					projectiles.remove_at(i)
					continue
		var hit_egg = false
		for egg in boss_eggs:
			if p["pos"].distance_to(egg["pos"]) <= p["radius"] + 22.0:
				egg["hp"] -= p["dmg"]
				spawn_particles(egg["pos"], Color(1.2, 0.25, 0.35), 4, 130.0)
				add_damage_number(egg["pos"], p["dmg"], false)
				p["pierce"] -= 1
				if p["pierce"] <= 0:
					projectiles.remove_at(i)
					hit_egg = true
				break
		if hit_egg:
			continue
		for e in enemies:
			if p["pos"].distance_to(e["pos"]) <= p["radius"] + e["radius"]:
				damage_enemy(e, p["dmg"], p["color"])
				if p.get("evo_plague", false):
					acid_pools.append({"pos": p["pos"], "radius": 65.0, "dmg": p["dmg"] * 0.45, "life": 3.0, "tick": 0.1})
				if p.get("lifesteal", 0.0) > 0:
					hp = min(max_hp, hp + p["lifesteal"])
				p["pierce"] -= 1
				if p["pierce"] <= 0:
					projectiles.remove_at(i)
					break

func damage_enemy(e: Dictionary, amount: float, col: Color) -> void:
	var is_crit = randf() < crit_chance
	var final_dmg = amount * (2.0 if is_crit else 1.0)
	e["hp"] -= final_dmg
	e["flash"] = 0.12
	total_damage_dealt += final_dmg
	if is_crit:
		synth.play_crit_hit()
		hit_stop_timer = 0.022
	else:
		synth.play_hit()
	spawn_particles(e["pos"], col, 6 if is_crit else 3, 180.0 if is_crit else 130.0)
	add_damage_number(e["pos"], final_dmg, is_crit)

func damage_boss(amount: float, col: Color) -> void:
	if active_boss.is_empty():
		return
	var is_crit = randf() < crit_chance
	var final_dmg = amount * (2.0 if is_crit else 1.0)
	active_boss["hp"] -= final_dmg
	active_boss["flash"] = 0.10
	total_damage_dealt += final_dmg
	if is_crit:
		synth.play_crit_hit()
	else:
		synth.play_hit()
	spawn_particles(active_boss["pos"] + Vector2(randf_range(-25, 25), randf_range(-25, 25)), col, 6, 190.0)
	add_damage_number(active_boss["pos"] + Vector2(0, -25), final_dmg, is_crit)
	if active_boss["hp"] <= 0:
		var b_pos: Vector2 = active_boss["pos"]
		var b_name: String = active_boss["name"]
		active_boss.clear()
		synth.is_boss_fight = false
		boss_projectiles.clear()
		boss_lasers.clear()
		boss_eggs.clear()
		
		var gold_reward = int(round((75 + wave_num * 45) * gold_multiplier))
		run_gold += gold_reward
		kills += 1
		score += 1000 * wave_num
		wave_num += 1
		wave_countdown = WAVE_DURATION
		
		shake_amount = 26.0
		hit_stop_timer = 0.045
		synth.play_coil_blast()
		shockwaves.append({"pos": b_pos, "radius": 30.0, "max_r": 420.0, "speed": 650.0, "life": 0.6, "color": Color(1.3, 0.95, 0.25)})
		spawn_particles(b_pos, Color(1.3, 0.95, 0.25), 35, 340.0)
		add_floating_text(b_pos, "%s YOK EDİLDİ! +%d ALTIN" % [b_name, gold_reward], Color(1.3, 1.0, 0.3))
		
		for k in range(12):
			var off = Vector2(randf_range(-70, 70), randf_range(-70, 70))
			xp_gems.append({"pos": b_pos + off, "val": 25.0, "phase": randf() * TAU})
		level += 1
		xp_to_next = round(xp_to_next * 1.25 + 15.0)
		open_card_selection()

func point_to_segment_distance(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab = b - a
	var len_sq = ab.length_squared()
	if len_sq == 0.0:
		return p.distance_to(a)
	var t = clamp((p - a).dot(ab) / len_sq, 0.0, 1.0)
	return p.distance_to(a + ab * t)

func update_boss(delta: float) -> void:
	for i in range(boss_projectiles.size() - 1, -1, -1):
		var bp = boss_projectiles[i]
		bp["pos"] += bp["vel"] * delta
		bp["life"] -= delta
		if bp["life"] <= 0:
			boss_projectiles.remove_at(i)
			continue
		if bp["pos"].distance_to(segments[0]) < bp["radius"] + 16.0 and invuln_timer <= 0:
			apply_player_damage(bp["dmg"])
			boss_projectiles.remove_at(i)

	for i in range(boss_lasers.size() - 1, -1, -1):
		var lz = boss_lasers[i]
		lz["timer"] -= delta
		if lz["timer"] <= 0.45 and not lz["fired"]:
			lz["fired"] = true
			shake_amount = 14.0
			synth.play_coil_blast()
			var dist_to_beam = point_to_segment_distance(segments[0], lz["p1"], lz["p2"])
			if dist_to_beam < 28.0 and invuln_timer <= 0:
				apply_player_damage(lz["dmg"])
		if lz["timer"] <= 0:
			boss_lasers.remove_at(i)

	for i in range(boss_eggs.size() - 1, -1, -1):
		var egg = boss_eggs[i]
		egg["hatch_timer"] -= delta
		if egg["hp"] <= 0:
			spawn_particles(egg["pos"], Color(1.2, 0.3, 0.4), 12, 180.0)
			add_floating_text(egg["pos"], "YUMURTA KIRILDI!", Color(0.4, 1.25, 0.75))
			boss_eggs.remove_at(i)
			continue
		if egg["hatch_timer"] <= 0:
			spawn_particles(egg["pos"], Color(1.3, 0.25, 0.25), 16, 220.0)
			for w in range(2):
				var off = Vector2(randf_range(-25, 25), randf_range(-25, 25))
				enemies.append({
					"pos": egg["pos"] + off,
					"type": "wolf",
					"hp": 32.0 * wave_num,
					"max_hp": 32.0 * wave_num,
					"speed": 185.0,
					"radius": 18.0,
					"color": Color(1.25, 0.28, 0.32),
					"xp": 15.0,
					"flash": 0.0,
					"phase": randf() * TAU
				})
			boss_eggs.remove_at(i)

	if active_boss.is_empty():
		return
	if active_boss["flash"] > 0:
		active_boss["flash"] -= delta

	var head = segments[0]
	var to_head = (head - active_boss["pos"]).normalized()
	var arch: String = active_boss["archetype"]
	
	active_boss["dash_timer"] -= delta
	if active_boss["dash_timer"] <= 0:
		active_boss["dash_timer"] = max(2.8, 4.6 - wave_num * 0.2)
		active_boss["dash_vel"] = to_head * (active_boss["speed"] * 2.7)
		add_floating_text(active_boss["pos"] - Vector2(0, 60), "!", Color(1.3, 0.2, 0.2))
		
	if active_boss["dash_vel"].length() > 10.0:
		active_boss["pos"] += active_boss["dash_vel"] * delta
		active_boss["dash_vel"] *= 0.93
	else:
		active_boss["pos"] += to_head * active_boss["speed"] * delta

	active_boss["atk_timer"] -= delta
	if active_boss["atk_timer"] <= 0:
		active_boss["atk_timer"] = max(2.1, 3.4 - wave_num * 0.18)
		var ring_count = 8 + min(8, wave_num * 2)
		for k in range(ring_count):
			var ang = (k * TAU / float(ring_count)) + anim_time
			boss_projectiles.append({
				"pos": active_boss["pos"],
				"vel": Vector2(cos(ang), sin(ang)) * 250.0,
				"radius": 9.0,
				"dmg": active_boss["dmg"] * 0.65,
				"life": 2.4
			})

	active_boss["special_timer"] -= delta
	if active_boss["special_timer"] <= 0:
		active_boss["special_timer"] = 4.2
		if arch == "laser" or (arch == "hybrid" and randf() < 0.5):
			var aim_dir = (head - active_boss["pos"]).normalized()
			boss_lasers.append({
				"p1": active_boss["pos"],
				"p2": active_boss["pos"] + aim_dir * 950.0,
				"timer": 1.65,
				"fired": false,
				"dmg": active_boss["dmg"] * 1.15
			})
			add_floating_text(active_boss["pos"] - Vector2(0, 70), "LAZER ODAKLANIYOR!", Color(1.35, 0.25, 0.25))
		elif arch == "summoner" or arch == "hybrid":
			for e_idx in range(2):
				var egg_pos = active_boss["pos"] + Vector2(randf_range(-160, 160), randf_range(-160, 160))
				egg_pos.x = clamp(egg_pos.x, 120.0, WORLD_SIZE - 120.0)
				egg_pos.y = clamp(egg_pos.y, 120.0, WORLD_SIZE - 120.0)
				boss_eggs.append({
					"pos": egg_pos,
					"hp": 65.0 * wave_num,
					"max_hp": 65.0 * wave_num,
					"hatch_timer": 4.2
				})
			add_floating_text(active_boss["pos"] - Vector2(0, 70), "SÜRÜ YUMURTALARI!", Color(1.25, 0.35, 0.85))

	if active_boss["pos"].distance_to(head) < active_boss["radius"] + 16.0 and invuln_timer <= 0:
		apply_player_damage(active_boss["dmg"])

func apply_player_damage(dmg: float) -> void:
	var head = segments[0]
	if shield_charges > 0:
		shield_charges -= 1
		invuln_timer = 1.0
		shake_amount = 12.0
		add_floating_text(head, "KEHRİBAR KORUMA!", Color(1.25, 0.85, 0.25))
		spawn_particles(head, Color(1.25, 0.85, 0.25), 16)
	else:
		hp -= dmg
		invuln_timer = 0.8
		shake_amount = 15.0
		spawn_particles(head, Color(1.2, 0.25, 0.25), 14)
		if hp <= 0:
			trigger_game_over()

func update_enemies(delta: float) -> void:
	var head = segments[0]
	for i in range(enemies.size() - 1, -1, -1):
		var e = enemies[i]
		if e["flash"] > 0:
			e["flash"] -= delta
		if e["hp"] <= 0:
			kills += 1
			score += int(e["xp"] * 5)
			if randf() < 0.35:
				run_gold += max(1, int(round(2.0 * gold_multiplier)))
			spawn_particles(e["pos"], e["color"], 12, 230.0)
			xp_gems.append({"pos": e["pos"], "val": e["xp"], "phase": randf() * TAU})
			enemies.remove_at(i)
			continue
		var to_head = (head - e["pos"]).normalized()
		e["pos"] += to_head * e["speed"] * delta
		for s_idx in range(2, segments.size()):
			var d_seg = e["pos"].distance_to(segments[s_idx])
			var min_d = e["radius"] + 13.0
			if d_seg < min_d and d_seg > 0.01:
				e["pos"] += (e["pos"] - segments[s_idx]).normalized() * (min_d - d_seg)
				e["hp"] -= 8.0 * delta
		if e["pos"].distance_to(head) < e["radius"] + 16.0 and invuln_timer <= 0:
			apply_player_damage(18.0)
			if current_state == State.GAME_OVER:
				return

func update_xp_gems(delta: float) -> void:
	var head = segments[0]
	for pr in props:
		if pr["type"] == "mushroom":
			if pr["cooldown"] > 0:
				pr["cooldown"] -= delta
			elif head.distance_to(pr["pos"]) < 36.0:
				pr["cooldown"] = 20.0
				pr["pos"] = Vector2(randf_range(120, WORLD_SIZE - 120), randf_range(120, WORLD_SIZE - 120))
				hp = min(max_hp, hp + 15.0)
				xp += 15.0
				score += 30
				run_gold += max(1, int(round(3.0 * gold_multiplier)))
				synth.play_xp(180.0)
				spawn_particles(head, Color(0.28, 1.15, 0.9), 12, 180.0)
				add_floating_text(head, "+15 CAN  +15 XP", Color(0.3, 1.25, 0.95))
				if xp >= xp_to_next:
					xp -= xp_to_next
					level += 1
					xp_to_next = round(xp_to_next * 1.28 + 15.0)
					open_card_selection()
					return

	for i in range(xp_gems.size() - 1, -1, -1):
		var g = xp_gems[i]
		var d = head.distance_to(g["pos"])
		if d < pickup_range:
			g["pos"] = g["pos"].lerp(head, 9.5 * delta)
		if d < 28.0:
			xp += g["val"]
			score += int(g["val"] * 2)
			synth.play_xp(min(400.0, (xp / xp_to_next) * 350.0))
			xp_gems.remove_at(i)
			if xp >= xp_to_next:
				xp -= xp_to_next
				level += 1
				xp_to_next = round(xp_to_next * 1.28 + 15.0)
				open_card_selection()
				return

func trigger_game_over() -> void:
	current_state = State.GAME_OVER
	synth.is_boss_fight = false
	joy_active = false
	shake_amount = 20.0
	soul_gold += run_gold
	if score > high_score:
		high_score = score
	save_data()

func world_to_screen(w_pos: Vector2, shake: Vector2) -> Vector2:
	return w_pos - cam_pos + Vector2(VIEW_W * 0.5, VIEW_H * 0.5) + shake

func _draw() -> void:
	var font_ui = assets.font_ui if assets else ThemeDB.fallback_font
	var font_title = assets.font_title if assets else font_ui
	var shake = Vector2.ZERO
	if shake_amount > 0:
		shake = Vector2(randf_range(-shake_amount, shake_amount), randf_range(-shake_amount, shake_amount))

	draw_rect(Rect2(0, 0, VIEW_W, VIEW_H), Color(0.04, 0.08, 0.06))
	
	# Zemin Karosu (grass_tile.png varsa gercek doku doser, yoksa izgara cizer)
	var grass_tex = assets.get_tex("grass_tile") if assets else null
	var tile_step = 180.0 if grass_tex != null else 120.0
	var start_x = floor((cam_pos.x - VIEW_W * 0.65) / tile_step) * tile_step
	var end_x = cam_pos.x + VIEW_W * 0.65
	var start_y = floor((cam_pos.y - VIEW_H * 0.65) / tile_step) * tile_step
	var end_y = cam_pos.y + VIEW_H * 0.65
	
	if grass_tex != null:
		var gx = start_x
		while gx <= end_x:
			var gy = start_y
			while gy <= end_y:
				var sp = world_to_screen(Vector2(gx, gy), shake)
				draw_texture_rect(grass_tex, Rect2(sp, Vector2(tile_step, tile_step)), false, Color(0.55, 0.65, 0.58))
				gy += tile_step
			gx += tile_step
	else:
		var gx = start_x
		while gx <= end_x:
			draw_line(world_to_screen(Vector2(gx, start_y), shake), world_to_screen(Vector2(gx, end_y), shake), Color(0.08, 0.14, 0.10, 0.45), 1.5)
			gx += tile_step
		var gy = start_y
		while gy <= end_y:
			draw_line(world_to_screen(Vector2(start_x, gy), shake), world_to_screen(Vector2(end_x, gy), shake), Color(0.08, 0.14, 0.10, 0.45), 1.5)
			gy += tile_step

	var tl = world_to_screen(Vector2(40, 40), shake)
	draw_rect(Rect2(tl, Vector2(WORLD_SIZE - 80, WORLD_SIZE - 80)), Color(0.35, 0.85, 0.55, 0.55), false, 8.0)

	var mush_tex = assets.get_tex("mushroom") if assets else null
	var stone_tex = assets.get_tex("rune_stone") if assets else null
	for pr in props:
		var sp = world_to_screen(pr["pos"], shake)
		if sp.x < -60 or sp.x > VIEW_W + 60 or sp.y < -60 or sp.y > VIEW_H + 60:
			continue
		if pr["type"] == "grass":
			var sway = sin(anim_time * 2.5 + pr["phase"]) * 4.0
			draw_line(sp, sp + Vector2(-5 + sway, -12), Color(0.14, 0.28, 0.18, 0.7), 2.0)
			draw_line(sp, sp + Vector2(4 + sway, -14), Color(0.18, 0.34, 0.22, 0.7), 2.0)
		elif pr["type"] == "moss":
			draw_circle(sp, pr["size"], Color(0.08, 0.16, 0.11, 0.55))
		elif pr["type"] == "mushroom":
			var glow = 0.6 + 0.4 * sin(anim_time * 3.0 + pr["phase"])
			draw_circle(sp, pr["size"] * 0.85, Color(0.18, 0.85, 0.70, 0.28 * glow))
			if mush_tex != null:
				VFXRenderer.draw_tex_centered(self, mush_tex, sp, pr["size"] * 1.6)
			else:
				draw_circle(sp, pr["size"] * 0.35, Color(0.28, 1.05, 0.85, 0.85))
		elif pr["type"] == "rune_stone":
			if stone_tex != null:
				VFXRenderer.draw_tex_centered(self, stone_tex, sp, pr["size"] * 2.2)
			else:
				draw_circle(sp, pr["size"], Color(0.13, 0.16, 0.15))
				draw_arc(sp, pr["size"] * 0.55, 0, TAU, 16, Color(0.3, 0.95, 0.75, 0.45), 2.0)

	for pool in acid_pools:
		var sp = world_to_screen(pool["pos"], shake)
		var alpha = clamp(pool["life"] * 0.8, 0.0, 0.38)
		draw_circle(sp, pool["radius"], Color(0.25, 1.25, 0.35, alpha))
		draw_arc(sp, pool["radius"], 0, TAU, 28, Color(0.45, 1.4, 0.55, alpha * 1.5), 2.5)

	for egg in boss_eggs:
		var sp = world_to_screen(egg["pos"], shake)
		var pulse_r = 22.0 + sin(anim_time * 10.0) * 3.0
		draw_circle(sp, pulse_r * 1.4, Color(1.2, 0.15, 0.25, 0.25))
		draw_circle(sp, pulse_r, Color(0.75, 0.12, 0.22))
		draw_arc(sp, pulse_r, 0, TAU, 20, Color(1.3, 0.4, 0.45), 2.5)
		draw_string(font_ui, sp + Vector2(-14, 6), "%.1f" % egg["hatch_timer"], HORIZONTAL_ALIGNMENT_CENTER, 28, 16, Color.WHITE)

	for lz in boss_lasers:
		var p1 = world_to_screen(lz["p1"], shake)
		var p2 = world_to_screen(lz["p2"], shake)
		if not lz["fired"]:
			var warn_alpha = 0.35 + 0.35 * sin(anim_time * 18.0)
			draw_line(p1, p2, Color(1.35, 0.15, 0.15, warn_alpha), 5.0)
		else:
			draw_line(p1, p2, Color(1.4, 0.2, 0.2, 0.45), 42.0)
			draw_line(p1, p2, Color(1.5, 0.9, 0.9, 0.95), 14.0)

	var xp_tex = assets.get_tex("xp_gem") if assets else null
	for g in xp_gems:
		var sp = world_to_screen(g["pos"], shake)
		if sp.x < -30 or sp.x > VIEW_W + 30 or sp.y < -30 or sp.y > VIEW_H + 30:
			continue
		var bob = sin(anim_time * 5.0 + g["phase"]) * 3.0
		draw_circle(sp + Vector2(0, bob), 10.0, Color(0.25, 1.15, 0.85, 0.25))
		if xp_tex != null:
			VFXRenderer.draw_tex_centered(self, xp_tex, sp + Vector2(0, bob), 22.0)
		else:
			var pts = PackedVector2Array([sp + Vector2(0, -8 + bob), sp + Vector2(6, bob), sp + Vector2(0, 8 + bob), sp + Vector2(-6, bob)])
			draw_colored_polygon(pts, Color(0.35, 1.3, 0.95))

	var a_lvl = get_upg("venom_aura")
	if a_lvl > 0 and current_state == State.PLAYING:
		var aura_r = 68.0 + a_lvl * 14.0
		for s_idx in range(0, segments.size(), 3):
			draw_circle(world_to_screen(segments[s_idx], shake), aura_r, Color(0.55, 0.25, 1.1, 0.07))

	for sw in shockwaves:
		var sp = world_to_screen(sw["pos"], shake)
		var c: Color = sw["color"]
		c.a = clamp(sw["life"] * 2.5, 0.0, 1.0)
		draw_arc(sp, sw["radius"], 0, TAU, 48, c, 6.0)

	for e in enemies:
		var sp = world_to_screen(e["pos"], shake)
		if sp.x < -60 or sp.x > VIEW_W + 60 or sp.y < -60 or sp.y > VIEW_H + 60:
			continue
		VFXRenderer.draw_enemy_detailed(self, e, sp, anim_time, assets)

	if not active_boss.is_empty():
		var b_sp = world_to_screen(active_boss["pos"], shake)
		var b_r: float = active_boss["radius"]
		var is_b_flash: bool = active_boss["flash"] > 0
		draw_circle(b_sp, b_r * 1.4, Color(1.2, 0.15, 0.2, 0.16 + 0.08 * sin(anim_time * 6.0)))
		var boss_tex = assets.get_tex("boss") if assets else null
		if boss_tex != null:
			var b_tint = Color(2.5, 2.5, 2.5, 1.0) if is_b_flash else Color.WHITE
			VFXRenderer.draw_tex_centered(self, boss_tex, b_sp, b_r * 2.7, sin(anim_time * 3.0) * 0.08, b_tint)
		else:
			var b_col = Color.WHITE if is_b_flash else Color(0.85, 0.15, 0.22)
			var spikes = PackedVector2Array()
			for k in range(16):
				var ang = (k * TAU / 16.0) + anim_time * 1.2
				var rad = (b_r + 13.0) if k % 2 == 0 else (b_r - 4.0)
				spikes.append(b_sp + Vector2(cos(ang), sin(ang)) * rad)
			draw_colored_polygon(spikes, Color(0.35, 0.05, 0.1))
			draw_circle(b_sp, b_r, b_col)
			draw_arc(b_sp, b_r, 0, TAU, 32, Color(1.3, 0.75, 0.2), 4.0)
			draw_circle(b_sp + Vector2(-16, -8), 8.5, Color(1.4, 1.1, 0.2))
			draw_circle(b_sp + Vector2(16, -8), 8.5, Color(1.4, 1.1, 0.2))

		if b_sp.x < 0 or b_sp.x > VIEW_W or b_sp.y < 0 or b_sp.y > VIEW_H:
			var center_scr = Vector2(VIEW_W * 0.5, VIEW_H * 0.5)
			var dir_to_boss = (b_sp - center_scr).normalized()
			var ind_pos = center_scr + dir_to_boss * 310.0
			ind_pos.x = clamp(ind_pos.x, 45.0, VIEW_W - 45.0)
			ind_pos.y = clamp(ind_pos.y, 210.0, VIEW_H - 90.0)
			draw_circle(ind_pos, 18.0, Color(1.2, 0.18, 0.22, 0.9))
			draw_string(font_ui, ind_pos + Vector2(-12, 7), "!", HORIZONTAL_ALIGNMENT_CENTER, 24, 24, Color.WHITE)

	for bp in boss_projectiles:
		var sp = world_to_screen(bp["pos"], shake)
		draw_circle(sp, bp["radius"] * 1.5, Color(1.3, 0.2, 0.2, 0.35))
		draw_circle(sp, bp["radius"], Color(1.4, 0.35, 0.25))

	if current_state == State.PLAYING and coil_cooldown <= 0 and segments.size() >= 9:
		var head_w = segments[0]
		for i in range(7, segments.size()):
			var d_coil = head_w.distance_to(segments[i])
			if d_coil < 115.0:
				var bond_alpha = (1.0 - (d_coil / 115.0)) * 0.85
				draw_line(world_to_screen(head_w, shake), world_to_screen(segments[i], shake), Color(0.3, 1.35, 0.85, bond_alpha), 3.5)
				break

	VFXRenderer.draw_snake_detailed(self, segments, head_angle, snake_main_col, snake_dark_col, shield_charges, invuln_timer, anim_time, Callable(self, "world_to_screen"), shake, assets)

	var venom_tex = assets.get_tex("venom_orb") if assets else null
	var thorn_tex = assets.get_tex("thorn") if assets else null
	for p in projectiles:
		var sp = world_to_screen(p["pos"], shake)
		draw_circle(sp, p["radius"] * 1.6, Color(p["color"].r, p["color"].g, p["color"].b, 0.3))
		if p["type"] == "venom" and venom_tex != null:
			VFXRenderer.draw_tex_centered(self, venom_tex, sp, p["radius"] * 2.8, p["vel"].angle(), p["color"])
		elif p["type"] == "thorn" and thorn_tex != null:
			VFXRenderer.draw_tex_centered(self, thorn_tex, sp, p["radius"] * 3.0, p["vel"].angle() + PI * 0.5, p["color"])
		else:
			draw_circle(sp, p["radius"], p["color"])

	for lb in lightning_bolts:
		var p1 = world_to_screen(lb["p1"], shake)
		var p2 = world_to_screen(lb["p2"], shake)
		var mid = (p1 + p2) * 0.5 + Vector2(randf_range(-18, 18), randf_range(-18, 18))
		draw_line(p1, mid, Color(0.45, 0.9, 1.4), 4.0)
		draw_line(mid, p2, Color(0.45, 0.9, 1.4), 4.0)

	for ff in fireflies:
		var sp = world_to_screen(ff["pos"], shake)
		if sp.x < -20 or sp.x > VIEW_W + 20 or sp.y < -20 or sp.y > VIEW_H + 20:
			continue
		var alpha = 0.4 + 0.4 * sin(anim_time * 4.0 + ff["phase"])
		draw_circle(sp, ff["size"], Color(0.95, 1.35, 0.45, alpha))

	for pt in particles:
		var sp = world_to_screen(pt["pos"], shake)
		var c: Color = pt["color"]
		c.a = clamp(pt["life"] * 2.2, 0.0, 1.0)
		draw_circle(sp, pt["size"], c)

	for dn in damage_numbers:
		var sp = world_to_screen(dn["pos"], shake)
		var alpha = clamp(dn["life"] * 2.0, 0.0, 1.0)
		if dn["crit"]:
			draw_string(font_ui, sp, "%d!" % dn["val"], HORIZONTAL_ALIGNMENT_CENTER, -1, 24, Color(1.35, 0.95, 0.2, alpha))
		else:
			draw_string(font_ui, sp, "%d" % dn["val"], HORIZONTAL_ALIGNMENT_CENTER, -1, 17, Color(0.95, 0.98, 0.95, alpha))

	for ft in floating_texts:
		var sp = world_to_screen(ft["pos"], shake)
		var c: Color = ft["color"]
		c.a = clamp(ft["life"] * 1.5, 0.0, 1.0)
		draw_string(font_ui, sp, ft["text"], HORIZONTAL_ALIGNMENT_CENTER, -1, 22, c)

	if current_state == State.MENU:
		draw_menu_ui(font_ui, font_title)
		return
	elif current_state == State.CLASS_SELECT:
		draw_class_select_ui(font_ui, font_title)
		return
	elif current_state == State.SHRINE:
		draw_shrine_ui(font_ui, font_title)
		return
	elif current_state == State.CODEX:
		draw_codex_ui(font_ui, font_title)
		return

	draw_hud_ui(font_ui)

	if joy_active and current_state == State.PLAYING:
		draw_circle(joy_origin, JOY_MAX_RADIUS, Color(0.2, 0.45, 0.3, 0.22))
		draw_arc(joy_origin, JOY_MAX_RADIUS, 0, TAU, 36, Color(0.35, 1.15, 0.65, 0.55), 3.0)
		var knob_offset = (joy_current - joy_origin).limit_length(JOY_MAX_RADIUS)
		draw_circle(joy_origin + knob_offset, 28.0, Color(0.35, 1.15, 0.65, 0.75))

	if current_state == State.PAUSED:
		draw_pause_ui(font_ui, font_title)
	elif current_state == State.CARD_SELECT:
		draw_card_select_ui(font_ui, font_title)
	elif current_state == State.GAME_OVER:
		draw_game_over_ui(font_ui, font_title)

func draw_hud_ui(font: Font) -> void:
	var xp_ratio = clamp(xp / xp_to_next, 0.0, 1.0)
	draw_rect(Rect2(0, 0, VIEW_W, 18), Color(0.05, 0.08, 0.07, 0.95))
	draw_rect(Rect2(0, 0, VIEW_W * xp_ratio, 18), Color(0.28, 1.15, 0.85))
	
	draw_rect(Rect2(18, 32, 460, 125), Color(0.07, 0.08, 0.06, 0.85))
	draw_rect(Rect2(18, 32, 460, 125), Color(0.75, 0.58, 0.25, 0.7), false, 2.5)
	
	var hp_ratio = clamp(hp / max_hp, 0.0, 1.0)
	var ghost_ratio = clamp(ghost_hp / max_hp, 0.0, 1.0)
	draw_rect(Rect2(34, 48, 220, 16), Color(0.2, 0.06, 0.06))
	draw_rect(Rect2(34, 48, 220 * ghost_ratio, 16), Color(1.25, 0.65, 0.2))
	draw_rect(Rect2(34, 48, 220 * hp_ratio, 16), Color(0.25, 0.95, 0.42))
	
	draw_string(font, Vector2(266, 62), "SV.%d  |  KABUK:%d" % [level, shield_charges], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.2, 0.95, 0.3))
	draw_string(font, Vector2(34, 98), "SKOR: %d   •   ALTIN: +%d" % [score, run_gold], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.96, 0.95, 0.88))

	if active_boss.is_empty():
		var secs = int(ceil(wave_countdown))
		var timer_col = Color(1.3, 0.3, 0.3) if secs <= 10 else Color(0.45, 1.15, 0.85)
		draw_string(font, Vector2(34, 136), "DALGA %d  •  BOSS GELİŞİ: 00:%02d" % [wave_num, secs], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, timer_col)
	else:
		draw_string(font, Vector2(34, 136), "DALGA %d  •  BOSS SAVAŞI AKTİF!" % wave_num, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1.3, 0.3, 0.3))

	var active_slots: Array[Dictionary] = []
	for evo in CardData.get_evolution_cards():
		if get_upg(evo["id"]) > 0:
			active_slots.append({"icon": evo["icon"], "col": Color(1.35, 0.25, 0.32), "tag": "EVRİM"})
	for c in CardData.get_all_cards():
		var l = get_upg(c["id"])
		if l > 0:
			var r_col = CardData.get_rarity_info(c["rarity"])["color"]
			active_slots.append({"icon": c["icon"], "col": r_col, "tag": "Lv.%d" % l})
			
	for s_i in range(min(6, active_slots.size())):
		var sl = active_slots[s_i]
		var box_x = 18 + s_i * 76
		var box_r = Rect2(box_x, 166, 68, 42)
		draw_rect(box_r, Color(0.06, 0.09, 0.07, 0.88))
		draw_rect(box_r, sl["col"], false, 1.8)
		draw_circle(Vector2(box_x + 16, 187), 7.0, sl["col"])
		draw_string(font, Vector2(box_x + 26, 192), sl["tag"], HORIZONTAL_ALIGNMENT_LEFT, 40, 13, Color.WHITE)

	if not active_boss.is_empty():
		var bar_rect = Rect2(45, 220, 630, 48)
		draw_rect(bar_rect, Color(0.12, 0.03, 0.05, 0.92))
		var b_ratio = clamp(active_boss["hp"] / active_boss["max_hp"], 0.0, 1.0)
		draw_rect(Rect2(bar_rect.position.x + 4, bar_rect.position.y + 4, (bar_rect.size.x - 8) * b_ratio, bar_rect.size.y - 8), Color(1.15, 0.18, 0.24))
		draw_rect(bar_rect, Color(1.3, 0.75, 0.25), false, 2.5)
		draw_string(font, Vector2(0, bar_rect.position.y + 31), "%s  (%d / %d)" % [active_boss["name"], int(ceil(active_boss["hp"])), int(active_boss["max_hp"])], HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 20, Color.WHITE)

	if boss_banner_timer > 0:
		var alpha = clamp(boss_banner_timer, 0.0, 1.0)
		draw_rect(Rect2(0, 290, VIEW_W, 84), Color(0.35, 0.02, 0.04, 0.78 * alpha))
		draw_string(font, Vector2(0, 345), "KADİM BOSS UYANDI!", HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 42, Color(1.35, 0.3, 0.3, alpha))

	if current_state == State.PLAYING and tutorial_step >= 1 and tutorial_step <= 3 and active_boss.is_empty():
		var tut_texts = [
			"1/3: Ekrana dokunup sürükleyerek yılanı yönlendir. Silahlar otomatik ateş eder!",
			"2/3: Parlayan turkuaz mantarları toplayarak +15 Can, XP ve Ruh Altını kazan!",
			"3/3: Kuyruğuna yaklaştığında beliren turkuaz bağı birleştirerek Zehir Girdabı patlat!"
		]
		var box = Rect2(45, 1135, 630, 82)
		draw_rect(box, Color(0.06, 0.11, 0.08, 0.92))
		draw_rect(box, Color(0.35, 1.15, 0.75, 0.8), false, 2.5)
		draw_multiline_string(font, Vector2(65, 1168), tut_texts[tutorial_step - 1], HORIZONTAL_ALIGNMENT_LEFT, 590, 19, -1, Color(0.95, 0.98, 0.92))

	var radar_rect = Rect2(495, 32, 125, 125)
	draw_rect(radar_rect, Color(0.05, 0.09, 0.07, 0.88))
	draw_rect(radar_rect, Color(0.35, 0.85, 0.55, 0.75), false, 2.0)
	for e in enemies:
		var rx = radar_rect.position.x + (e["pos"].x / WORLD_SIZE) * radar_rect.size.x
		var ry = radar_rect.position.y + (e["pos"].y / WORLD_SIZE) * radar_rect.size.y
		draw_circle(Vector2(rx, ry), 2.0, Color(1.1, 0.28, 0.28))
	if not active_boss.is_empty():
		var bx = radar_rect.position.x + (active_boss["pos"].x / WORLD_SIZE) * radar_rect.size.x
		var by = radar_rect.position.y + (active_boss["pos"].y / WORLD_SIZE) * radar_rect.size.y
		draw_circle(Vector2(bx, by), 5.5, Color(1.4, 0.2, 0.2))
	var hx = radar_rect.position.x + (segments[0].x / WORLD_SIZE) * radar_rect.size.x
	var hy = radar_rect.position.y + (segments[0].y / WORLD_SIZE) * radar_rect.size.y
	draw_circle(Vector2(hx, hy), 3.8, Color(0.35, 1.3, 0.65))

	draw_rect(pause_btn_rect, Color(0.07, 0.08, 0.06, 0.88))
	draw_rect(pause_btn_rect, Color(0.75, 0.58, 0.25, 0.7), false, 2.5)
	draw_rect(Rect2(pause_btn_rect.position.x + 21, pause_btn_rect.position.y + 18, 7, 28), Color.WHITE)
	draw_rect(Rect2(pause_btn_rect.position.x + 36, pause_btn_rect.position.y + 18, 7, 28), Color.WHITE)

func draw_menu_ui(font_ui: Font, font_title: Font) -> void:
	draw_rect(Rect2(0, 0, VIEW_W, VIEW_H), Color(0.02, 0.04, 0.03, 0.62))
	var logo_center = Vector2(VIEW_W * 0.5, 250)
	draw_arc(logo_center, 115.0, anim_time * 0.4, anim_time * 0.4 + TAU * 0.85, 48, Color(0.3, 1.15, 0.55, 0.22), 3.0)
	draw_arc(logo_center, 95.0, -anim_time * 0.6, -anim_time * 0.6 + TAU * 0.75, 40, Color(1.25, 0.95, 0.28, 0.22), 2.5)
	
	draw_string(font_title, Vector2(0, 275), "VIPERA", HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 88, Color(0.3, 1.2, 0.55))
	draw_string(font_ui, Vector2(0, 330), "K A D İ M   S Ü R Ü   A V C I S I", HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 24, Color(1.25, 0.95, 0.28))
	
	draw_rect(Rect2(130, 395, 460, 110), Color(0.08, 0.10, 0.07, 0.90))
	draw_rect(Rect2(130, 395, 460, 110), Color(0.75, 0.58, 0.25, 0.75), false, 2.0)
	draw_string(font_ui, Vector2(0, 438), "EN YÜKSEK SKOR: %d" % high_score, HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 23, Color(0.98, 0.95, 0.85))
	draw_string(font_ui, Vector2(0, 480), "RUH ALTINI: %d" % soul_gold, HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 25, Color(1.3, 1.0, 0.25))
	
	var pulse = sin(anim_time * 4.0) * 4.0
	var p_rect = Rect2(play_btn_rect.position - Vector2(pulse, pulse * 0.5), play_btn_rect.size + Vector2(pulse * 2.0, pulse))
	draw_rect(p_rect, Color(0.14, 0.38, 0.19, 0.96))
	draw_rect(p_rect, Color(1.25, 0.95, 0.25), false, 4.0)
	draw_string(font_title, Vector2(0, p_rect.position.y + 58), "AVLANMAYA BAŞLA", HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 31, Color(1.3, 1.1, 0.4))
	
	draw_rect(shrine_btn_rect, Color(0.22, 0.16, 0.06, 0.96))
	draw_rect(shrine_btn_rect, Color(1.25, 0.88, 0.22), false, 3.0)
	draw_string(font_ui, Vector2(0, shrine_btn_rect.position.y + 51), "KADİM TAPINAK (KALICI GÜÇ)", HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 25, Color(1.3, 1.0, 0.3))
	
	draw_rect(codex_btn_rect, Color(0.09, 0.16, 0.22, 0.95))
	draw_rect(codex_btn_rect, Color(0.30, 0.85, 1.25), false, 3.0)
	draw_string(font_ui, Vector2(0, codex_btn_rect.position.y + 47), "RÜN & EVRİM REHBERİ", HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 24, Color(0.45, 0.95, 1.3))
	
	draw_rect(sound_btn_rect, Color(0.10, 0.13, 0.09, 0.92))
	draw_rect(sound_btn_rect, Color(0.45, 0.65, 0.45), false, 2.5)
	var s_txt = "SES: AÇIK" if synth.enabled else "SES: KAPALI"
	var s_col = Color(0.4, 1.15, 0.5) if synth.enabled else Color(0.9, 0.35, 0.35)
	draw_string(font_ui, Vector2(sound_btn_rect.position.x, sound_btn_rect.position.y + 39), s_txt, HORIZONTAL_ALIGNMENT_CENTER, sound_btn_rect.size.x, 20, s_col)

	draw_rect(music_btn_rect, Color(0.10, 0.13, 0.09, 0.92))
	draw_rect(music_btn_rect, Color(0.45, 0.65, 0.45), false, 2.5)
	var m_txt = "MÜZİK: AÇIK" if synth.music_enabled else "MÜZİK: KAPALI"
	var m_col = Color(0.4, 1.15, 0.5) if synth.music_enabled else Color(0.9, 0.35, 0.35)
	draw_string(font_ui, Vector2(music_btn_rect.position.x, music_btn_rect.position.y + 39), m_txt, HORIZONTAL_ALIGNMENT_CENTER, music_btn_rect.size.x, 20, m_col)

func draw_shrine_ui(font_ui: Font, font_title: Font) -> void:
	draw_rect(Rect2(0, 0, VIEW_W, VIEW_H), Color(0.02, 0.04, 0.03, 0.92))
	draw_rect(back_btn_rect, Color(0.12, 0.14, 0.11, 0.95))
	draw_rect(back_btn_rect, Color(0.65, 0.55, 0.35), false, 2.5)
	draw_string(font_ui, Vector2(back_btn_rect.position.x, back_btn_rect.position.y + 38), "← GERİ", HORIZONTAL_ALIGNMENT_CENTER, back_btn_rect.size.x, 22, Color.WHITE)
	
	draw_string(font_title, Vector2(0, 155), "KADİM TAPINAK", HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 44, Color(1.3, 0.98, 0.25))
	draw_string(font_ui, Vector2(0, 202), "MEVCUT RUH ALTINI: %d" % soul_gold, HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 26, Color(0.4, 1.25, 0.85))
	
	var metas = CardData.get_meta_upgrades()
	for i in range(metas.size()):
		var m = metas[i]
		var r = shrine_rects[i]
		var lvl: int = meta_levels[m["id"]]
		var max_l: int = m["max_lvl"]
		var cost = get_meta_cost(m)
		var can_afford = (lvl < max_l) and (soul_gold >= cost)
		
		draw_rect(r, Color(0.09, 0.11, 0.08, 0.96))
		var border_col = Color(1.25, 0.95, 0.25) if can_afford else Color(0.4, 0.45, 0.4)
		draw_rect(r, border_col, false, 3.0)
		
		draw_string(font_ui, Vector2(r.position.x + 28, r.position.y + 44), m["title"], HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color.WHITE)
		draw_string(font_ui, Vector2(r.position.x + r.size.x - 160, r.position.y + 44), "SV. %d / %d" % [lvl, max_l], HORIZONTAL_ALIGNMENT_RIGHT, 132, 22, Color(1.2, 0.95, 0.3))
		draw_string(font_ui, Vector2(r.position.x + 28, r.position.y + 84), m["desc"], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 56, 20, Color(0.84, 0.92, 0.85))
		
		for b in range(max_l):
			var bx = r.position.x + 28 + b * 46
			var b_col = Color(0.3, 1.2, 0.65) if b < lvl else Color(0.18, 0.22, 0.2)
			draw_rect(Rect2(bx, r.position.y + 115, 38, 12), b_col)
			
		var btn_txt = "MAKSİMUM SEVİYE" if lvl >= max_l else "GELİŞTİR (%d ALTIN)" % cost
		var btn_col = Color(0.45, 1.25, 0.55) if can_afford else Color(0.6, 0.6, 0.6)
		draw_string(font_ui, Vector2(r.position.x + r.size.x - 310, r.position.y + 165), btn_txt, HORIZONTAL_ALIGNMENT_RIGHT, 282, 22, btn_col)

func draw_class_select_ui(font_ui: Font, font_title: Font) -> void:
	draw_rect(Rect2(0, 0, VIEW_W, VIEW_H), Color(0.02, 0.04, 0.03, 0.88))
	draw_rect(back_btn_rect, Color(0.12, 0.14, 0.11, 0.95))
	draw_rect(back_btn_rect, Color(0.65, 0.55, 0.35), false, 2.5)
	draw_string(font_ui, Vector2(back_btn_rect.position.x, back_btn_rect.position.y + 38), "← GERİ", HORIZONTAL_ALIGNMENT_CENTER, back_btn_rect.size.x, 22, Color.WHITE)
	
	draw_string(font_title, Vector2(0, 148), "YILAN TÜRÜNÜ SEÇ", HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 42, Color(1.25, 0.95, 0.25))
	draw_string(font_ui, Vector2(0, 186), "Mevcut Ruh Altını: %d" % soul_gold, HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 22, Color(0.4, 1.25, 0.85))
	
	var classes = CardData.get_snake_classes()
	for i in range(classes.size()):
		var cls = classes[i]
		var r = class_rects[i]
		var is_unlocked = unlocked_classes.has(cls["id"])
		var col: Color = cls["main_col"] if is_unlocked else Color(0.45, 0.48, 0.46)
		
		draw_rect(r, Color(0.08, 0.11, 0.09, 0.96))
		draw_rect(Rect2(r.position.x, r.position.y, 12, r.size.y), col)
		draw_rect(r, col, false, 3.0)
		
		var preview_center = Vector2(r.position.x + 68, r.position.y + r.size.y * 0.5)
		draw_circle(preview_center + Vector2(-18, 12), 14.0, cls["dark_col"] if is_unlocked else Color(0.2, 0.2, 0.2))
		draw_circle(preview_center + Vector2(-6, -6), 16.0, col)
		draw_circle(preview_center + Vector2(14, 4), 19.0, col)
		draw_circle(preview_center + Vector2(20, -2), 4.0, Color(1.3, 1.0, 0.2) if is_unlocked else Color.GRAY)
		
		var tx = r.position.x + 125
		draw_string(font_ui, Vector2(tx, r.position.y + 36), cls["role"], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, col)
		draw_string(font_ui, Vector2(tx, r.position.y + 72), cls["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color.WHITE if is_unlocked else Color(0.7, 0.7, 0.7))
		draw_string(font_ui, Vector2(tx, r.position.y + 110), cls["stats_txt"], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(1.1, 0.95, 0.45))
		
		if is_unlocked:
			draw_string(font_ui, Vector2(tx, r.position.y + 148), cls["perk_txt"], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 145, 18, Color(0.82, 0.9, 0.84))
		else:
			var cost: int = cls["unlock_cost"]
			var lock_col = Color(0.4, 1.25, 0.65) if soul_gold >= cost else Color(1.2, 0.35, 0.35)
			draw_string(font_ui, Vector2(tx, r.position.y + 152), "KİLİTLİ — AÇMAK İÇİN DOKUN (%d RUH ALTINI)" % cost, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, lock_col)

func draw_codex_ui(font_ui: Font, font_title: Font) -> void:
	draw_rect(Rect2(0, 0, VIEW_W, VIEW_H), Color(0.02, 0.04, 0.03, 0.90))
	draw_rect(back_btn_rect, Color(0.12, 0.14, 0.11, 0.95))
	draw_rect(back_btn_rect, Color(0.65, 0.55, 0.35), false, 2.5)
	draw_string(font_ui, Vector2(back_btn_rect.position.x, back_btn_rect.position.y + 38), "← GERİ", HORIZONTAL_ALIGNMENT_CENTER, back_btn_rect.size.x, 22, Color.WHITE)
	
	if codex_page == 0:
		draw_string(font_title, Vector2(0, 155), "NASIL OYNANIR & EVRİMLER", HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 38, Color(0.35, 1.2, 0.85))
		var guides = [
			{"t": "1. 360° HAREKET & KRİTİK VURUŞLAR", "d": "Ekrana dokunup sürükleyerek yılanı yönlendir. Silahlar otomatik\nateş eder ve kritik şansına göre 2 kat altın hasar vurur."},
			{"t": "2. KUYRUK GİRDABI ENERJİ BAĞI", "d": "Kafan kuyruğuna yaklaştığında aralarında parlayan bir enerji\nhattı çıkar. Bağı birleştirip tam daire çizdiğinde içerideki tüm\ndüşmanlara devasa alan hasarı vuran Zehir Girdabı patlar!"},
			{"t": "3. SİLAH EVRİMLERİ (SİNERJİ)", "d": "İki uyumlu rünü Sv.3 yaptığında özel Evrim kartı açılır:\n• Zehir + Rüzgar = Veba Taşkınları (Asit Gölleri)\n• Yıldırım + Girdap = Kıyamet Paratoneri (Şok Dalgaları)\n• Diken + Yaşam = Kan Dikeni Fırtınası (Can Çalma)"},
			{"t": "4. DALGA BOSSLARI & KADİM TAPINAK", "d": "1. Boss diken saçar, 2. Boss kırmızı uyarı çizgisiyle lazer atar,\n3. Boss ise sürü yumurtaları bırakır! Yumurtaları hızlıca kır."}
		]
		for i in range(guides.size()):
			var box = Rect2(45, 210 + i * 225, 630, 200)
			draw_rect(box, Color(0.08, 0.12, 0.10, 0.95))
			draw_rect(box, Color(0.35, 0.85, 0.65, 0.75), false, 2.5)
			draw_string(font_ui, Vector2(70, box.position.y + 38), guides[i]["t"], HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color(1.25, 0.95, 0.25))
			draw_multiline_string(font_ui, Vector2(70, box.position.y + 72), guides[i]["d"], HORIZONTAL_ALIGNMENT_LEFT, 580, 18, -1, Color(0.9, 0.95, 0.92))
	else:
		var all_c: Array[Dictionary] = []
		all_c.append_array(CardData.get_all_cards())
		all_c.append_array(CardData.get_evolution_cards())
		var start_idx = (codex_page - 1) * 3
		draw_string(font_title, Vector2(0, 155), "RÜN & EVRİM ANSİKLOPEDİSİ", HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 36, Color(1.25, 0.95, 0.25))
		draw_string(font_ui, Vector2(0, 192), "Sayfa %d / %d" % [codex_page, int(ceil(float(all_c.size()) / 3.0))], HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 20, Color(0.7, 0.88, 0.7))
		for k in range(3):
			var idx = start_idx + k
			if idx < all_c.size():
				var r = Rect2(45, 240 + k * 230, 630, 205)
				VFXRenderer.draw_rune_card(self, r, all_c[idx], 0, 1.0, anim_time, font_ui)

	draw_rect(prev_page_rect, Color(0.10, 0.14, 0.12, 0.95))
	draw_rect(prev_page_rect, Color(0.45, 0.75, 0.55), false, 2.5)
	draw_string(font_ui, Vector2(prev_page_rect.position.x, prev_page_rect.position.y + 45), "← ÖNCEKİ SAYFA", HORIZONTAL_ALIGNMENT_CENTER, prev_page_rect.size.x, 21, Color.WHITE)

	draw_rect(next_page_rect, Color(0.10, 0.14, 0.12, 0.95))
	draw_rect(next_page_rect, Color(0.45, 0.75, 0.55), false, 2.5)
	draw_string(font_ui, Vector2(next_page_rect.position.x, next_page_rect.position.y + 45), "SONRAKİ SAYFA →", HORIZONTAL_ALIGNMENT_CENTER, next_page_rect.size.x, 21, Color.WHITE)

func draw_pause_ui(font_ui: Font, font_title: Font) -> void:
	draw_rect(Rect2(0, 0, VIEW_W, VIEW_H), Color(0.02, 0.04, 0.03, 0.82))
	draw_string(font_title, Vector2(0, 460), "OYUN DURAKLATILDI", HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 44, Color(1.25, 0.95, 0.25))
	draw_rect(resume_btn_rect, Color(0.14, 0.36, 0.18, 0.96))
	draw_rect(resume_btn_rect, Color(1.25, 0.95, 0.25), false, 3.0)
	draw_string(font_ui, Vector2(0, resume_btn_rect.position.y + 56), "DEVAM ET", HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 32, Color.WHITE)
	draw_rect(menu_btn_rect, Color(0.12, 0.12, 0.10, 0.96))
	draw_rect(menu_btn_rect, Color(0.65, 0.55, 0.35), false, 3.0)
	draw_string(font_ui, Vector2(0, menu_btn_rect.position.y + 50), "ANA MENÜ (ALTINI KAYDET)", HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 24, Color(0.85, 0.85, 0.8))

func draw_card_select_ui(font_ui: Font, font_title: Font) -> void:
	draw_rect(Rect2(0, 0, VIEW_W, VIEW_H), Color(0.02, 0.04, 0.03, 0.88))
	draw_string(font_title, Vector2(0, 235), "SEVİYE %d — RÜN SEÇİMİ" % level, HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 42, Color(1.25, 0.95, 0.25))
	draw_string(font_ui, Vector2(0, 278), "Yılanını evrimleştirmek için bir kadim güç seç", HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 20, Color(0.72, 0.9, 0.72))
	for i in range(current_choices.size()):
		var c = current_choices[i]
		VFXRenderer.draw_rune_card(self, card_rects[i], c, get_upg(c["id"]), card_anim_timers[i], anim_time, font_ui)

func draw_game_over_ui(font_ui: Font, font_title: Font) -> void:
	draw_rect(Rect2(0, 0, VIEW_W, VIEW_H), Color(0.02, 0.04, 0.03, 0.88))
	draw_string(font_title, Vector2(0, 340), "ORMANA YENİLDİN", HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 52, Color(1.15, 0.3, 0.3))
	
	var mins = int(wave_time / 60.0)
	var secs = int(fmod(wave_time, 60.0))
	draw_rect(Rect2(90, 385, 540, 225), Color(0.08, 0.11, 0.09, 0.92))
	draw_rect(Rect2(90, 385, 540, 225), Color(0.45, 0.65, 0.50), false, 2.0)
	draw_string(font_ui, Vector2(0, 425), "Hayatta Kalma: %02d:%02d  •  Dalga: %d" % [mins, secs, wave_num], HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 24, Color(0.95, 0.95, 0.9))
	draw_string(font_ui, Vector2(0, 468), "Toplam Hasar: %d  •  Avlanan: %d" % [int(total_damage_dealt), kills], HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 24, Color(0.45, 1.15, 0.85))
	draw_string(font_ui, Vector2(0, 515), "Kazanılan Ruh Altını: +%d  (Toplam: %d)" % [run_gold, soul_gold], HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 25, Color(1.3, 1.0, 0.25))
	draw_string(font_ui, Vector2(0, 565), "Skor: %d   |   En Yüksek: %d" % [score, high_score], HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 23, Color(0.85, 0.9, 0.85))
	
	draw_string(font_ui, Vector2(0, 645), "Aynı yılanla tekrar oynamak için ekrana dokun", HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 21, Color(0.7, 0.88, 0.7))
	draw_rect(menu_btn_rect, Color(0.12, 0.12, 0.10, 0.96))
	draw_rect(menu_btn_rect, Color(0.65, 0.55, 0.35), false, 3.0)
	draw_string(font_ui, Vector2(0, menu_btn_rect.position.y + 50), "ANA MENÜ", HORIZONTAL_ALIGNMENT_CENTER, VIEW_W, 28, Color(0.85, 0.85, 0.8))
