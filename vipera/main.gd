extends Node2D

# Oyun Alanı Ayarları (720x1280 ekrana tam oturan 18x32 ızgara)
const GRID_SIZE = 40
const COLS = 18
const ROWS = 32

# Oyun Durumları (Ana Menü, Oynanış, Duraklatma, Kart Seçimi, Oyun Sonu)
enum State { MENU, PLAYING, PAUSED, CARD_SELECT, GAME_OVER }
var current_state: State = State.MENU

# Yılan ve Oyun Değişkenleri
var snake: Array[Vector2i] = []
var prev_snake: Array[Vector2i] = []
var direction: Vector2i = Vector2i.RIGHT
var next_direction: Vector2i = Vector2i.RIGHT

# Yem ve Engeller
var foods: Array[Dictionary] = []
var obstacles: Array[Vector2i] = []

# Hız ve Zamanlayıcı
var move_timer: float = 0.0
var move_delay: float = 0.14
var anim_time: float = 0.0

# Skor, Kombo ve Kayıt
var score: int = 0
var high_score: int = 0
var food_count: int = 0
var combo: int = 1
var combo_timer: float = 0.0
const MAX_COMBO_TIME: float = 4.0

# Ses Sistemi (Dosyasız Procedural Synth)
var sound_enabled: bool = true
var sfx_player: AudioStreamPlayer

# Efektler ve Orman Atmosferi
var shake_amount: float = 0.0
var particles: Array[Dictionary] = []
var floating_texts: Array[Dictionary] = []
var fireflies: Array[Dictionary] = []
var forest_tiles: Array[Array] = []

# Roguelike Yetenekler
var has_wall_wrap: bool = false
var magnet_range: int = 0
var score_multiplier: int = 1
var shield_charges: int = 0
var max_foods: int = 1
var diet_food_remaining: int = 0

# Mistik Orman Rün Kartları
var all_cards = [
	{"id": "wall_wrap", "tag": "KADİM RÜN", "title": "RUH GEÇİDİ", "desc": "Orman sınırlarından geçip\nkarşı taraftan çıkarsın.", "unique": true, "color": Color(0.3, 0.95, 0.85)},
	{"id": "shield", "tag": "DOĞA ZIRHI", "title": "KEHRİBAR KABUK (+2)", "desc": "Dikenli sarmaşıkları kırar\nveya kuyruğundan 2 kez korur.", "unique": false, "color": Color(1.1, 0.75, 0.2)},
	{"id": "multi_food", "tag": "BEREKET", "title": "ORMANIN LÜTFU", "desc": "Haritada aynı anda +2\nsihirli meyve daha belirir.", "unique": false, "color": Color(0.4, 1.1, 0.4)},
	{"id": "clear_obstacles", "tag": "FIRTINA", "title": "YAPRAK KASIRGASI", "desc": "Tüm dikenli tuzakları\ntemizler ve +100 puan verir.", "unique": false, "color": Color(0.9, 0.5, 1.1)},
	{"id": "trim_tail", "tag": "ÇEVİKLİK", "title": "DERİ DEĞİŞTİRME", "desc": "Kuyruğun 5 parça kısalır,\nmanevra alanın açılır.", "unique": false, "color": Color(0.4, 1.1, 0.4)},
	{"id": "double_score", "tag": "SİMYA", "title": "ALTIN NEKTAR", "desc": "Kalıcı puan çarpanın\n+1 artar.", "unique": false, "color": Color(1.2, 0.95, 0.25)},
	{"id": "gold_rush", "tag": "EFSANEVİ", "title": "GÜNEŞ MEYVESİ", "desc": "Anında +200 Puan ve tüm\nmeyveler ALTIN elmaya dönüşür!", "unique": false, "color": Color(1.2, 0.95, 0.25)},
	{"id": "slow_time", "tag": "BÜYÜ", "title": "ZAMAN YOSUNU", "desc": "Yılanın hareket hızı\n%25 yavaşlar.", "unique": false, "color": Color(0.3, 0.95, 0.85)},
	{"id": "magnet", "tag": "ÇEKİM", "title": "RÜZGAR ÇAĞRISI", "desc": "Meyve çekim menzilin\n+2 kare artar.", "unique": false, "color": Color(0.4, 1.1, 0.4)},
	{"id": "super_magnet", "tag": "NADİR", "title": "KADİM GİRDAP", "desc": "Meyve çekim menzilin\n+4 kare birden artar!", "unique": false, "color": Color(0.9, 0.5, 1.1)},
	{"id": "diet_mode", "tag": "DENGE", "title": "HAFİF ADIM", "desc": "Sonraki 10 meyve boyunca\nyılanın hiç uzamaz!", "unique": false, "color": Color(0.3, 0.95, 0.85)},
	{"id": "turbo_greed", "tag": "LANET", "title": "VAHŞİ İÇGÜDÜ", "desc": "Hız %20 artar ama puan\nçarpanı +2 yükselir!", "unique": false, "color": Color(1.2, 0.35, 0.3)}
]

var current_choices: Array = []

# UI Buton Dikdörtgenleri
var play_btn_rect: Rect2 = Rect2(160, 680, 400, 100)
var sound_btn_rect: Rect2 = Rect2(235, 810, 250, 64)
var pause_btn_rect: Rect2 = Rect2(636, 26, 64, 76)
var resume_btn_rect: Rect2 = Rect2(160, 560, 400, 90)
var menu_btn_rect: Rect2 = Rect2(160, 680, 400, 80)

var card_rects: Array[Rect2] = [
	Rect2(55, 340, 610, 180),
	Rect2(55, 545, 610, 180),
	Rect2(55, 750, 610, 180)
]

var swipe_start: Vector2 = Vector2.ZERO
var min_swipe_distance: float = 40.0

func _ready() -> void:
	randomize()
	setup_audio()
	generate_forest_floor()
	init_fireflies()
	load_data()
	setup_demo_snake()

func setup_audio() -> void:
	sfx_player = AudioStreamPlayer.new()
	add_child(sfx_player)

func play_tone(freq_start: float, freq_end: float, duration: float, wave_type: String = "sine", volume: float = 0.25) -> void:
	if not sound_enabled:
		return
	var sample_rate = 22050
	var num_samples = int(sample_rate * duration)
	var data = PackedByteArray()
	data.resize(num_samples * 2)
	
	var phase = 0.0
	for i in range(num_samples):
		var progress = float(i) / float(num_samples)
		var current_freq = lerp(freq_start, freq_end, progress)
		phase += current_freq / float(sample_rate)
		
		var sample_val = 0.0
		if wave_type == "sine":
			sample_val = sin(phase * TAU)
		elif wave_type == "square":
			sample_val = 1.0 if fmod(phase, 1.0) < 0.5 else -1.0
		elif wave_type == "noise":
			sample_val = randf_range(-1.0, 1.0)
			
		var env = sin(progress * PI) if progress < 0.1 else (1.0 - progress)
		var pcm = int(clamp(sample_val * env * volume, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, pcm)
		
	var stream = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.data = data
	sfx_player.stream = stream
	sfx_player.play()

func generate_forest_floor() -> void:
	forest_tiles.clear()
	for x in range(COLS):
		var col_arr = []
		for y in range(ROWS):
			var shade = randf_range(-0.015, 0.015)
			var has_moss = randf() > 0.72
			var moss_offset = Vector2(randf_range(6, 26), randf_range(6, 26))
			var moss_radius = randf_range(4.0, 9.0)
			col_arr.append({
				"shade": shade,
				"has_moss": has_moss,
				"moss_pos": moss_offset,
				"moss_rad": moss_radius
			})
		forest_tiles.append(col_arr)

func init_fireflies() -> void:
	fireflies.clear()
	for i in range(32):
		fireflies.append({
			"pos": Vector2(randf_range(0, 720), randf_range(0, 1280)),
			"vel": Vector2(randf_range(-18, 18), randf_range(-25, -8)),
			"phase": randf() * TAU,
			"size": randf_range(2.0, 4.2)
		})

func load_data() -> void:
	var config = ConfigFile.new()
	if config.load("user://savegame.cfg") == OK:
		high_score = config.get_value("stats", "high_score", 0)
		sound_enabled = config.get_value("settings", "sound_enabled", true)

func save_data() -> void:
	var config = ConfigFile.new()
	config.set_value("stats", "high_score", high_score)
	config.set_value("settings", "sound_enabled", sound_enabled)
	config.save("user://savegame.cfg")

func setup_demo_snake() -> void:
	snake = [Vector2i(10, 14), Vector2i(9, 14), Vector2i(8, 14), Vector2i(7, 14), Vector2i(6, 14)]
	prev_snake = snake.duplicate()
	direction = Vector2i.RIGHT

func start_game() -> void:
	snake = [
		Vector2i(8, 15),
		Vector2i(7, 15),
		Vector2i(6, 15)
	]
	prev_snake = snake.duplicate()
	direction = Vector2i.RIGHT
	next_direction = Vector2i.RIGHT
	score = 0
	food_count = 0
	combo = 1
	combo_timer = 0.0
	move_delay = 0.14
	current_state = State.PLAYING
	
	has_wall_wrap = false
	magnet_range = 0
	score_multiplier = 1
	shield_charges = 1
	max_foods = 1
	diet_food_remaining = 0
	foods.clear()
	obstacles.clear()
	particles.clear()
	floating_texts.clear()
	
	play_tone(330.0, 660.0, 0.22, "sine", 0.25)
	maintain_foods()
	queue_redraw()

func is_cell_occupied(pos: Vector2i) -> bool:
	if snake.has(pos) or obstacles.has(pos):
		return true
	for f in foods:
		if f["pos"] == pos:
			return true
	return false

func maintain_foods() -> void:
	while foods.size() < max_foods:
		var attempts = 0
		while attempts < 100:
			var candidate = Vector2i(randi() % COLS, randi() % ROWS)
			if not is_cell_occupied(candidate):
				var roll = randf()
				var f_type = "normal"
				var f_timer = 0.0
				if roll > 0.90 and obstacles.size() > 0:
					f_type = "bomb"
					f_timer = 8.0
				elif roll > 0.72:
					f_type = "gold"
					f_timer = 6.5
				
				foods.append({"pos": candidate, "type": f_type, "timer": f_timer})
				break
			attempts += 1
		if attempts >= 100:
			break

func spawn_obstacle() -> void:
	var attempts = 0
	while attempts < 100:
		var candidate = Vector2i(randi() % COLS, randi() % ROWS)
		var dist_to_head = abs(candidate.x - snake[0].x) + abs(candidate.y - snake[0].y)
		if not is_cell_occupied(candidate) and dist_to_head > 4:
			obstacles.append(candidate)
			spawn_particles(candidate, Color(0.85, 0.25, 0.35), 12)
			break
		attempts += 1

func spawn_particles(grid_pos: Vector2i, col: Color, count: int) -> void:
	var center = Vector2(grid_pos.x * GRID_SIZE + GRID_SIZE / 2.0, grid_pos.y * GRID_SIZE + GRID_SIZE / 2.0)
	for i in range(count):
		var angle = randf() * TAU
		var speed = randf_range(60.0, 220.0)
		particles.append({
			"pos": center,
			"vel": Vector2(cos(angle), sin(angle)) * speed,
			"color": col,
			"size": randf_range(2.5, 5.5),
			"life": randf_range(0.25, 0.55)
		})

func add_floating_text(grid_pos: Vector2i, txt: String, col: Color) -> void:
	var pos = Vector2(grid_pos.x * GRID_SIZE + GRID_SIZE / 2.0, grid_pos.y * GRID_SIZE)
	floating_texts.append({
		"pos": pos,
		"text": txt,
		"color": col,
		"life": 0.9
	})

func open_card_selection() -> void:
	current_state = State.CARD_SELECT
	play_tone(440.0, 880.0, 0.3, "sine", 0.25)
	var pool: Array = []
	for card in all_cards:
		if card["id"] == "wall_wrap" and has_wall_wrap:
			continue
		pool.append(card)
		
	pool.shuffle()
	current_choices = pool.slice(0, 3)
	queue_redraw()

func apply_card(card_id: String) -> void:
	play_tone(520.0, 1040.0, 0.2, "sine", 0.28)
	match card_id:
		"wall_wrap":
			has_wall_wrap = true
		"shield":
			shield_charges += 2
		"multi_food":
			max_foods += 2
			maintain_foods()
		"clear_obstacles":
			for obs in obstacles:
				spawn_particles(obs, Color(0.5, 1.1, 0.5), 14)
			obstacles.clear()
			score += 100
			shake_amount = 10.0
		"trim_tail":
			var remove_count = min(5, snake.size() - 2)
			for i in range(remove_count):
				snake.pop_back()
			prev_snake = snake.duplicate()
		"double_score":
			score_multiplier += 1
		"gold_rush":
			score += 200
			for f in foods:
				f["type"] = "gold"
				f["timer"] = 8.0
		"slow_time":
			move_delay *= 1.25
		"magnet":
			magnet_range += 2
		"super_magnet":
			magnet_range += 4
		"diet_mode":
			diet_food_remaining += 10
		"turbo_greed":
			move_delay = max(0.055, move_delay * 0.8)
			score_multiplier += 2
	
	current_state = State.PLAYING
	queue_redraw()

func handle_pointer_click(pos: Vector2) -> void:
	match current_state:
		State.MENU:
			if play_btn_rect.has_point(pos):
				start_game()
			elif sound_btn_rect.has_point(pos):
				sound_enabled = !sound_enabled
				save_data()
				if sound_enabled:
					play_tone(500.0, 700.0, 0.12)
		State.PLAYING:
			if pause_btn_rect.has_point(pos):
				current_state = State.PAUSED
				play_tone(400.0, 300.0, 0.1)
		State.PAUSED:
			if resume_btn_rect.has_point(pos):
				current_state = State.PLAYING
				play_tone(300.0, 450.0, 0.1)
			elif menu_btn_rect.has_point(pos):
				current_state = State.MENU
				setup_demo_snake()
		State.CARD_SELECT:
			for i in range(current_choices.size()):
				if card_rects[i].has_point(pos):
					apply_card(current_choices[i]["id"])
					break
		State.GAME_OVER:
			if menu_btn_rect.has_point(pos):
				current_state = State.MENU
				setup_demo_snake()
			else:
				start_game()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		if current_state != State.PLAYING or pause_btn_rect.has_point(event.position):
			handle_pointer_click(event.position)
			return
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if current_state != State.PLAYING or pause_btn_rect.has_point(event.position):
			handle_pointer_click(event.position)
			return

	if current_state == State.GAME_OVER and event.is_action_pressed("ui_accept"):
		start_game()
		return
		
	if current_state == State.MENU and event.is_action_pressed("ui_accept"):
		start_game()
		return

	if current_state != State.PLAYING:
		return

	if event.is_action_pressed("ui_up") and direction != Vector2i.DOWN:
		next_direction = Vector2i.UP
	elif event.is_action_pressed("ui_down") and direction != Vector2i.UP:
		next_direction = Vector2i.DOWN
	elif event.is_action_pressed("ui_left") and direction != Vector2i.RIGHT:
		next_direction = Vector2i.LEFT
	elif event.is_action_pressed("ui_right") and direction != Vector2i.LEFT:
		next_direction = Vector2i.RIGHT

	if event is InputEventScreenTouch:
		if event.pressed:
			swipe_start = event.position
		else:
			var swipe_delta = event.position - swipe_start
			if swipe_delta.length() >= min_swipe_distance:
				if abs(swipe_delta.x) > abs(swipe_delta.y):
					if swipe_delta.x > 0 and direction != Vector2i.LEFT:
						next_direction = Vector2i.RIGHT
					elif swipe_delta.x < 0 and direction != Vector2i.RIGHT:
						next_direction = Vector2i.LEFT
				else:
					if swipe_delta.y > 0 and direction != Vector2i.UP:
						next_direction = Vector2i.DOWN
					elif swipe_delta.y < 0 and direction != Vector2i.DOWN:
						next_direction = Vector2i.UP

func _process(delta: float) -> void:
	anim_time += delta
	
	for ff in fireflies:
		ff["pos"] += ff["vel"] * delta
		ff["pos"].x += sin(anim_time * 2.0 + ff["phase"]) * 12.0 * delta
		if ff["pos"].y < -10:
			ff["pos"].y = 1290
			ff["pos"].x = randf_range(0, 720)
		if ff["pos"].x < -10: ff["pos"].x = 730
		if ff["pos"].x > 730: ff["pos"].x = -10
	
	if shake_amount > 0:
		shake_amount = max(0.0, shake_amount - delta * 35.0)
	
	for i in range(particles.size() - 1, -1, -1):
		particles[i]["pos"] += particles[i]["vel"] * delta
		particles[i]["vel"] *= 0.94
		particles[i]["life"] -= delta
		if particles[i]["life"] <= 0:
			particles.remove_at(i)
			
	for i in range(floating_texts.size() - 1, -1, -1):
		floating_texts[i]["pos"].y -= 50.0 * delta
		floating_texts[i]["life"] -= delta
		if floating_texts[i]["life"] <= 0:
			floating_texts.remove_at(i)

	if current_state != State.PLAYING:
		queue_redraw()
		return
	
	if combo > 1:
		combo_timer -= delta
		if combo_timer <= 0:
			combo = 1

	var food_expired = false
	for i in range(foods.size() - 1, -1, -1):
		if foods[i]["type"] != "normal":
			foods[i]["timer"] -= delta
			if foods[i]["timer"] <= 0:
				foods.remove_at(i)
				food_expired = true
	if food_expired:
		maintain_foods()

	move_timer += delta
	if move_timer >= move_delay:
		move_timer = 0.0
		move_snake()
		
	queue_redraw()

func trigger_game_over() -> void:
	current_state = State.GAME_OVER
	shake_amount = 18.0
	play_tone(240.0, 65.0, 0.45, "square", 0.25)
	for part in snake:
		spawn_particles(part, Color(0.4, 1.1, 0.5), 6)
	if score > high_score:
		high_score = score
		save_data()

func move_snake() -> void:
	prev_snake = snake.duplicate()
	direction = next_direction
	var new_head = snake[0] + direction

	if has_wall_wrap:
		new_head.x = (new_head.x + COLS) % COLS
		new_head.y = (new_head.y + ROWS) % ROWS
	else:
		if new_head.x < 0 or new_head.x >= COLS or new_head.y < 0 or new_head.y >= ROWS:
			trigger_game_over()
			return

	if obstacles.has(new_head):
		if shield_charges > 0:
			shield_charges -= 1
			obstacles.erase(new_head)
			shake_amount = 12.0
			play_tone(180.0, 420.0, 0.2, "square", 0.28)
			spawn_particles(new_head, Color(1.1, 0.75, 0.2), 20)
			add_floating_text(new_head, "KIRILDI! +50", Color(1.2, 0.85, 0.3))
			score += 50
		else:
			trigger_game_over()
			return

	if snake.has(new_head):
		if shield_charges > 0:
			shield_charges -= 1
			shake_amount = 9.0
			play_tone(300.0, 500.0, 0.16, "sine", 0.25)
			add_floating_text(new_head, "KABUK!", Color(1.1, 0.75, 0.2))
		else:
			trigger_game_over()
			return

	snake.insert(0, new_head)
	prev_snake.insert(0, snake[1])

	var eaten_indices: Array[int] = []
	for i in range(foods.size()):
		var f_pos = foods[i]["pos"]
		var dist = abs(new_head.x - f_pos.x) + abs(new_head.y - f_pos.y)
		if new_head == f_pos or (magnet_range > 0 and dist <= magnet_range):
			eaten_indices.append(i)

	if eaten_indices.size() > 0:
		eaten_indices.reverse()
		for idx in eaten_indices:
			var eaten_food = foods[idx]
			foods.remove_at(idx)
			
			if combo_timer > 0:
				combo = min(10, combo + 1)
			else:
				combo = 1
			combo_timer = MAX_COMBO_TIME
			
			var base_pts = 10
			var p_color = Color(1.1, 0.25, 0.35)
			
			if eaten_food["type"] == "gold":
				base_pts = 30
				p_color = Color(1.3, 1.0, 0.2)
				shake_amount = 8.0
				play_tone(660.0, 1180.0, 0.22, "sine", 0.28)
			elif eaten_food["type"] == "bomb":
				base_pts = 25
				p_color = Color(0.8, 0.4, 1.2)
				shake_amount = 14.0
				play_tone(160.0, 45.0, 0.35, "noise", 0.32)
				for obs in obstacles:
					spawn_particles(obs, Color(0.5, 1.1, 0.4), 14)
				obstacles.clear()
				add_floating_text(eaten_food["pos"], "DOĞA GÜCÜ!", Color(0.8, 0.4, 1.2))
			else:
				shake_amount = 4.0
				var pitch = 420.0 + (combo * 55.0)
				play_tone(pitch, pitch * 1.25, 0.11, "sine", 0.22)

			var gained = base_pts * score_multiplier * combo
			score += gained
			food_count += 1
			move_delay = max(0.055, move_delay * 0.99)
			
			spawn_particles(eaten_food["pos"], p_color, 16)
			var label_txt = "+%d" % gained if combo == 1 else "+%d (x%d)" % [gained, combo]
			add_floating_text(eaten_food["pos"], label_txt, p_color)
			
			if diet_food_remaining > 0:
				diet_food_remaining -= 1
				snake.pop_back()
				prev_snake.pop_back()
			
			if food_count % 4 == 0:
				spawn_obstacle()
				
			if food_count % 5 == 0:
				open_card_selection()
				
		maintain_foods()
	else:
		snake.pop_back()
		prev_snake.pop_back()

func get_interpolated_point(index: int, t: float) -> Vector2:
	var curr = Vector2(snake[index].x * GRID_SIZE + GRID_SIZE / 2.0, snake[index].y * GRID_SIZE + GRID_SIZE / 2.0)
	if index >= prev_snake.size():
		return curr
	var prev = Vector2(prev_snake[index].x * GRID_SIZE + GRID_SIZE / 2.0, prev_snake[index].y * GRID_SIZE + GRID_SIZE / 2.0)
	if curr.distance_to(prev) > GRID_SIZE * 2.0:
		return curr
	return prev.lerp(curr, t)

func draw_snake_entity(t: float) -> void:
	var main_col = Color(0.18, 0.88, 0.78) if has_wall_wrap else Color(0.16, 0.72, 0.34)
	var dark_scale = Color(0.08, 0.42, 0.38) if has_wall_wrap else Color(0.07, 0.38, 0.16)
	var belly_gold = Color(0.85, 0.75, 0.25)
	
	if shield_charges > 0:
		main_col = main_col.lerp(Color(1.0, 0.72, 0.2), 0.4)

	for i in range(snake.size() - 1):
		var p1 = get_interpolated_point(i, t) + Vector2(0, 6)
		var p2 = get_interpolated_point(i + 1, t) + Vector2(0, 6)
		if p1.distance_to(p2) <= GRID_SIZE * 1.8:
			var thickness = max(12.0, (GRID_SIZE * 0.78) * (1.0 - float(i) / (snake.size() + 6.0)))
			draw_line(p1, p2, Color(0, 0, 0, 0.35), thickness, true)

	for i in range(snake.size() - 1):
		var p1 = get_interpolated_point(i, t)
		var p2 = get_interpolated_point(i + 1, t)
		if p1.distance_to(p2) <= GRID_SIZE * 1.8:
			var thickness = max(12.0, (GRID_SIZE * 0.78) * (1.0 - float(i) / (snake.size() + 6.0)))
			draw_line(p1, p2, dark_scale, thickness + 4.0, true)
			draw_line(p1, p2, main_col, thickness, true)

	for i in range(snake.size() - 1, -1, -1):
		var center = get_interpolated_point(i, t)
		var radius = (GRID_SIZE * 0.44) if i == 0 else max(6.0, (GRID_SIZE * 0.38) * (1.0 - float(i) / (snake.size() + 6.0)))
		
		if i == 0:
			var dir_vec = Vector2(direction.x, direction.y)
			var perp = Vector2(-dir_vec.y, dir_vec.x)
			var head_pts = PackedVector2Array([
				center + dir_vec * 20.0,
				center - dir_vec * 10.0 + perp * 17.0,
				center - dir_vec * 15.0,
				center - dir_vec * 10.0 - perp * 17.0
			])
			draw_colored_polygon(head_pts, dark_scale)
			draw_circle(center, radius * 0.92, main_col)
			
			if sin(anim_time * 6.0) > 0.65:
				var tongue_base = center + dir_vec * 18.0
				var tongue_mid = tongue_base + dir_vec * 8.0
				draw_line(tongue_base, tongue_mid, Color(1.2, 0.2, 0.3), 2.5)
				draw_line(tongue_mid, tongue_mid + dir_vec * 5.0 + perp * 4.0, Color(1.2, 0.2, 0.3), 2.0)
				draw_line(tongue_mid, tongue_mid + dir_vec * 5.0 - perp * 4.0, Color(1.2, 0.2, 0.3), 2.0)
			
			var eye_1 = center + dir_vec * 4.0 + perp * 9.0
			var eye_2 = center + dir_vec * 4.0 - perp * 9.0
			draw_circle(eye_1, 4.8, Color(1.3, 1.0, 0.15))
			draw_circle(eye_2, 4.8, Color(1.3, 1.0, 0.15))
			draw_line(eye_1 - dir_vec * 3.0, eye_1 + dir_vec * 3.0, Color.BLACK, 2.0)
			draw_line(eye_2 - dir_vec * 3.0, eye_2 + dir_vec * 3.0, Color.BLACK, 2.0)
		else:
			draw_circle(center, radius, main_col)
			if i % 2 == 1:
				draw_circle(center, radius * 0.42, belly_gold)

func _draw() -> void:
	var font = ThemeDB.fallback_font
	var t = clamp(move_timer / move_delay, 0.0, 1.0)
	if current_state != State.PLAYING:
		t = 1.0

	var offset = Vector2.ZERO
	if shake_amount > 0:
		offset = Vector2(randf_range(-shake_amount, shake_amount), randf_range(-shake_amount, shake_amount))
	draw_set_transform(offset, 0.0, Vector2.ONE)

	# 1. Kadim Yosunlu Orman Zemini
	for x in range(COLS):
		for y in range(ROWS):
			var tile = forest_tiles[x][y]
			var s = tile["shade"]
			var base_col = Color(0.07 + s, 0.11 + s, 0.09 + s)
			var rect = Rect2(x * GRID_SIZE, y * GRID_SIZE, GRID_SIZE, GRID_SIZE)
			draw_rect(rect, base_col)
			draw_rect(rect, Color(0.04, 0.07, 0.05, 0.5), false, 1.0)
			if tile["has_moss"]:
				var m_pos = rect.position + tile["moss_pos"]
				draw_circle(m_pos, tile["moss_rad"], Color(0.11, 0.22, 0.14, 0.45))

	# 2. Orman Sınırı
	var border_col = Color(0.25, 0.95, 0.85, 0.8) if has_wall_wrap else Color(0.35, 0.55, 0.35, 0.85)
	draw_rect(Rect2(3, 3, 714, 1274), border_col, false, 6.0)

	# 3. ANA MENÜ EKRANI
	if current_state == State.MENU:
		draw_snake_entity(1.0)
		for ff in fireflies:
			var alpha = 0.45 + 0.45 * sin(anim_time * 4.0 + ff["phase"])
			draw_circle(ff["pos"], ff["size"] * 2.5, Color(0.7, 1.2, 0.3, alpha * 0.35))
			draw_circle(ff["pos"], ff["size"], Color(0.95, 1.35, 0.45, alpha))
			
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_rect(Rect2(0, 0, 720, 1280), Color(0.02, 0.04, 0.02, 0.55))
		
		# Başlık Logosu
		draw_string(font, Vector2(0, 310), "VIPERA", HORIZONTAL_ALIGNMENT_CENTER, 720, 84, Color(0.3, 1.15, 0.55))
		draw_string(font, Vector2(0, 365), "M İ S T İ K   O R M A N", HORIZONTAL_ALIGNMENT_CENTER, 720, 28, Color(1.2, 0.95, 0.3))
		
		# Rekor Kartı
		draw_rect(Rect2(200, 430, 320, 64), Color(0.08, 0.10, 0.07, 0.85))
		draw_rect(Rect2(200, 430, 320, 64), Color(0.75, 0.58, 0.25, 0.7), false, 2.0)
		draw_string(font, Vector2(0, 471), "EN YÜKSEK SKOR: %d" % high_score, HORIZONTAL_ALIGNMENT_CENTER, 720, 24, Color(0.98, 0.95, 0.85))
		
		# OYNA Butonu
		var pulse = sin(anim_time * 4.0) * 4.0
		var p_rect = Rect2(play_btn_rect.position - Vector2(pulse, pulse/2.0), play_btn_rect.size + Vector2(pulse*2.0, pulse))
		draw_rect(p_rect, Color(0.14, 0.36, 0.18, 0.96))
		draw_rect(p_rect, Color(1.2, 0.95, 0.25), false, 4.0)
		draw_string(font, Vector2(0, p_rect.position.y + 64), "OYNA", HORIZONTAL_ALIGNMENT_CENTER, 720, 42, Color(1.3, 1.1, 0.4))
		
		# SES Butonu
		draw_rect(sound_btn_rect, Color(0.10, 0.13, 0.09, 0.9))
		draw_rect(sound_btn_rect, Color(0.45, 0.65, 0.45), false, 2.5)
		var s_txt = "SES: AÇIK" if sound_enabled else "SES: KAPALI"
		var s_col = Color(0.4, 1.1, 0.5) if sound_enabled else Color(0.85, 0.35, 0.35)
		draw_string(font, Vector2(0, sound_btn_rect.position.y + 41), s_txt, HORIZONTAL_ALIGNMENT_CENTER, 720, 24, s_col)
		
		draw_string(font, Vector2(0, 1180), "Parmağını kaydırarak yön ver • Her 5 meyvede Rün seç", HORIZONTAL_ALIGNMENT_CENTER, 720, 19, Color(0.65, 0.82, 0.65))
		return

	# 4. OYUN İÇİ VARLIKLAR
	var head_pos = get_interpolated_point(0, t)
	if magnet_range > 0:
		var pulse = sin(anim_time * 4.0) * 4.0
		draw_arc(head_pos, magnet_range * GRID_SIZE + pulse, 0, TAU, 40, Color(0.4, 1.0, 0.6, 0.22), 2.0)

	for obs in obstacles:
		var center = Vector2(obs.x * GRID_SIZE + GRID_SIZE / 2.0, obs.y * GRID_SIZE + GRID_SIZE / 2.0)
		var r = GRID_SIZE * 0.40
		var pts = PackedVector2Array()
		for k in range(8):
			var ang = (k * PI / 4.0) + sin(anim_time * 2.0) * 0.1
			var rad = r if k % 2 == 0 else r * 0.48
			pts.append(center + Vector2(cos(ang), sin(ang)) * rad)
		draw_colored_polygon(pts, Color(0.35, 0.1, 0.18))
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.85, 0.25, 0.35), 2.0)
		draw_circle(center, 5.0, Color(1.1, 0.3, 0.3))

	for f in foods:
		var pos = f["pos"]
		var center = Vector2(pos.x * GRID_SIZE + GRID_SIZE / 2.0, pos.y * GRID_SIZE + GRID_SIZE / 2.0)
		var bob = sin(anim_time * 5.0 + pos.x) * 2.5
		var f_center = center + Vector2(0, bob)
		
		draw_circle(center + Vector2(0, 12), 10.0, Color(0, 0, 0, 0.35))
		
		if f["type"] == "gold":
			draw_circle(f_center, 15.0, Color(1.3, 1.0, 0.2, 0.25))
			draw_circle(f_center, 12.0, Color(1.3, 1.05, 0.2))
			draw_circle(f_center + Vector2(-3, -3), 4.0, Color(1.5, 1.4, 0.8))
			draw_line(f_center + Vector2(0, -11), f_center + Vector2(5, -17), Color(0.3, 0.8, 0.3), 3.0)
			draw_arc(f_center, 19.0, -PI/2, -PI/2 + (f["timer"] / 6.5) * TAU, 28, Color(1.4, 1.2, 0.4), 2.5)
		elif f["type"] == "bomb":
			draw_circle(f_center, 16.0, Color(0.8, 0.3, 1.3, 0.3))
			draw_circle(f_center, 13.0, Color(0.75, 0.25, 1.15))
			draw_circle(f_center + Vector2(-4, -3), 3.0, Color(1.3, 0.9, 1.5))
			draw_circle(f_center + Vector2(4, 2), 2.5, Color(1.3, 0.9, 1.5))
		else:
			draw_circle(f_center, 14.0, Color(1.1, 0.2, 0.3, 0.22))
			draw_circle(f_center, 11.5, Color(1.05, 0.22, 0.32))
			draw_circle(f_center + Vector2(-3, -3), 3.5, Color(1.4, 0.6, 0.65))
			var leaf_pts = PackedVector2Array([
				f_center + Vector2(0, -10),
				f_center + Vector2(8, -16),
				f_center + Vector2(10, -10)
			])
			draw_colored_polygon(leaf_pts, Color(0.25, 0.95, 0.4))

	draw_snake_entity(t)

	for ff in fireflies:
		var alpha = 0.35 + 0.45 * sin(anim_time * 4.0 + ff["phase"])
		draw_circle(ff["pos"], ff["size"] * 2.2, Color(0.7, 1.2, 0.3, alpha * 0.3))
		draw_circle(ff["pos"], ff["size"], Color(0.95, 1.35, 0.45, alpha))

	for p in particles:
		var c = p["color"]
		c.a = clamp(p["life"] * 2.2, 0.0, 1.0)
		draw_circle(p["pos"], p["size"], c)

	for ft in floating_texts:
		var c = ft["color"]
		c.a = clamp(ft["life"] * 1.5, 0.0, 1.0)
		draw_string(font, ft["pos"], ft["text"], HORIZONTAL_ALIGNMENT_CENTER, -1, 24, c)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 5. ÜST BİLGİ PANELİ + DURAKLATMA BUTONU (Çakışmasız Hizalı)
	draw_rect(Rect2(16, 16, 606, 96), Color(0.08, 0.06, 0.04, 0.85))
	draw_rect(Rect2(16, 16, 606, 96), Color(0.75, 0.58, 0.25, 0.7), false, 3.0)
	
	draw_string(font, Vector2(34, 54), "SKOR: %d" % score, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(0.98, 0.95, 0.85))
	draw_string(font, Vector2(390, 52), "REKOR: %d" % high_score, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1.2, 0.95, 0.3))
	draw_string(font, Vector2(34, 88), "Çarpan: x%d  •  Kabuk: %d  •  Rün: %d/5" % [score_multiplier, shield_charges, food_count % 5], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.65, 0.85, 0.65))

	# Duraklat (||) Butonu
	draw_rect(pause_btn_rect, Color(0.08, 0.06, 0.04, 0.85))
	draw_rect(pause_btn_rect, Color(0.75, 0.58, 0.25, 0.7), false, 3.0)
	draw_rect(Rect2(pause_btn_rect.position.x + 21, pause_btn_rect.position.y + 24, 7, 28), Color(0.98, 0.95, 0.85))
	draw_rect(Rect2(pause_btn_rect.position.x + 36, pause_btn_rect.position.y + 24, 7, 28), Color(0.98, 0.95, 0.85))

	if combo > 1:
		var bar_width = (combo_timer / MAX_COMBO_TIME) * 240.0
		draw_rect(Rect2(34, 122, 240, 8), Color(0.1, 0.15, 0.1, 0.6))
		draw_rect(Rect2(34, 122, bar_width, 8), Color(1.2, 0.9, 0.2))
		draw_string(font, Vector2(285, 132), "KOMBO x%d!" % combo, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.2, 0.95, 0.25))

	# 6. DURAKLATMA EKRANI
	if current_state == State.PAUSED:
		draw_rect(Rect2(0, 0, 720, 1280), Color(0.02, 0.04, 0.02, 0.82))
		draw_string(font, Vector2(0, 460), "OYUN DURAKLATILDI", HORIZONTAL_ALIGNMENT_CENTER, 720, 44, Color(1.2, 0.95, 0.25))
		
		draw_rect(resume_btn_rect, Color(0.14, 0.36, 0.18, 0.95))
		draw_rect(resume_btn_rect, Color(1.2, 0.95, 0.25), false, 3.0)
		draw_string(font, Vector2(0, resume_btn_rect.position.y + 56), "DEVAM ET", HORIZONTAL_ALIGNMENT_CENTER, 720, 32, Color.WHITE)
		
		draw_rect(menu_btn_rect, Color(0.12, 0.12, 0.10, 0.95))
		draw_rect(menu_btn_rect, Color(0.65, 0.55, 0.35), false, 3.0)
		draw_string(font, Vector2(0, menu_btn_rect.position.y + 50), "ANA MENÜ", HORIZONTAL_ALIGNMENT_CENTER, 720, 28, Color(0.85, 0.85, 0.8))

	# 7. RÜN KARTI SEÇİM EKRANI
	if current_state == State.CARD_SELECT:
		draw_rect(Rect2(0, 0, 720, 1280), Color(0.02, 0.04, 0.02, 0.86))
		draw_string(font, Vector2(0, 265), "ORMANIN LÜTFU", HORIZONTAL_ALIGNMENT_CENTER, 720, 44, Color(1.2, 0.95, 0.25))
		draw_string(font, Vector2(0, 302), "Kadim bir rün seçerek güçlen", HORIZONTAL_ALIGNMENT_CENTER, 720, 20, Color(0.7, 0.88, 0.7))
		
		for i in range(current_choices.size()):
			var r = card_rects[i]
			var c_color = current_choices[i]["color"]
			draw_rect(r, Color(0.11, 0.13, 0.10, 0.96))
			draw_rect(Rect2(r.position.x, r.position.y, 12, r.size.y), c_color)
			draw_rect(r, c_color, false, 3.0)
			
			draw_string(font, Vector2(r.position.x + 30, r.position.y + 38), "[%s]" % current_choices[i]["tag"], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.65, 0.85, 0.65))
			draw_string(font, Vector2(r.position.x + 30, r.position.y + 72), current_choices[i]["title"], HORIZONTAL_ALIGNMENT_LEFT, -1, 28, c_color)
			draw_multiline_string(font, Vector2(r.position.x + 30, r.position.y + 112), current_choices[i]["desc"], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 50, 21, -1, Color(0.92, 0.94, 0.90))

	# 8. GAME OVER EKRANI
	if current_state == State.GAME_OVER:
		draw_rect(Rect2(0, 0, 720, 1280), Color(0.02, 0.04, 0.02, 0.84))
		draw_string(font, Vector2(0, 440), "ORMANA YENİLDİN", HORIZONTAL_ALIGNMENT_CENTER, 720, 52, Color(1.1, 0.3, 0.3))
		draw_string(font, Vector2(0, 510), "Skorun: %d" % score, HORIZONTAL_ALIGNMENT_CENTER, 720, 36, Color(0.98, 0.95, 0.85))
		draw_string(font, Vector2(0, 560), "En Yüksek Skor: %d" % high_score, HORIZONTAL_ALIGNMENT_CENTER, 720, 26, Color(1.2, 0.95, 0.25))
		draw_string(font, Vector2(0, 625), "Tekrar oynamak için ekrana dokun", HORIZONTAL_ALIGNMENT_CENTER, 720, 24, Color(0.7, 0.88, 0.7))
		
		draw_rect(menu_btn_rect, Color(0.12, 0.12, 0.10, 0.95))
		draw_rect(menu_btn_rect, Color(0.65, 0.55, 0.35), false, 3.0)
		draw_string(font, Vector2(0, menu_btn_rect.position.y + 50), "ANA MENÜ", HORIZONTAL_ALIGNMENT_CENTER, 720, 28, Color(0.85, 0.85, 0.8))
