class_name VFXRenderer
extends RefCounted

static func draw_tex_centered(canvas: CanvasItem, tex: Texture2D, pos: Vector2, target_size: float, rot: float = 0.0, tint: Color = Color.WHITE) -> void:
	if tex == null:
		return
	var tex_size = tex.get_size()
	if tex_size.x <= 0 or tex_size.y <= 0:
		return
	var scale_f = target_size / max(tex_size.x, tex_size.y)
	var draw_size = tex_size * scale_f
	canvas.draw_set_transform(pos, rot, Vector2.ONE)
	canvas.draw_texture_rect(tex, Rect2(-draw_size * 0.5, draw_size), false, tint)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

static func draw_snake_detailed(canvas: CanvasItem, segments: Array[Vector2], head_angle: float, main_col: Color, dark_col: Color, shields: int, invuln_timer: float, time: float, world_to_screen: Callable, shake: Vector2, assets: AssetManager = null) -> void:
	if segments.is_empty():
		return
	var col_m = main_col
	var col_d = dark_col
	if shields > 0:
		col_m = col_m.lerp(Color(1.08, 0.80, 0.25), 0.28)
	if invuln_timer > 0.0 and fmod(time * 18.0, 2.0) < 1.0:
		col_m = Color.WHITE

	var head_tex = assets.get_tex("snake_head") if assets else null
	var scale_tex = assets.get_tex("scale_tex") if assets else null

	# 1. Yumusak zemin golgesi
	for i in range(segments.size() - 1):
		var p1 = world_to_screen.call(segments[i], shake) + Vector2(0, 10)
		var p2 = world_to_screen.call(segments[i + 1], shake) + Vector2(0, 10)
		var r = max(7.0, 22.0 * (1.0 - float(i) / (segments.size() + 8.0)))
		canvas.draw_line(p1, p2, Color(0.0, 0.0, 0.0, 0.32), r * 1.85, true)

	# 2. Govde dis hat ve ic dolgu
	for i in range(segments.size() - 1):
		var p1 = world_to_screen.call(segments[i], shake)
		var p2 = world_to_screen.call(segments[i + 1], shake)
		var r = max(7.0, 22.0 * (1.0 - float(i) / (segments.size() + 8.0)))
		canvas.draw_line(p1, p2, col_d, r * 1.95 + 5.0, true)
		canvas.draw_line(p1, p2, col_m, r * 1.80, true)

	# 3. Bogum detaylari (Gercek pul dokusu varsa onu kullanir)
	for i in range(segments.size() - 1, -1, -1):
		var sp = world_to_screen.call(segments[i], shake)
		var r = 21.0 if i == 0 else max(6.5, 19.0 * (1.0 - float(i) / (segments.size() + 8.0)))
		if i == 0:
			var dir = Vector2(cos(head_angle), sin(head_angle))
			var perp = Vector2(-dir.y, dir.x)
			
			# Catal dil animasyonu
			var tongue_cycle = fmod(time * 1.4, 3.2)
			if tongue_cycle < 0.45:
				var t_len = sin((tongue_cycle / 0.45) * PI) * 24.0
				var t_base = sp + dir * 22.0
				var t_mid = t_base + dir * t_len
				canvas.draw_line(t_base, t_mid, Color(1.25, 0.22, 0.32), 2.5, true)
				canvas.draw_line(t_mid, t_mid + dir * 7.0 + perp * 4.5, Color(1.25, 0.22, 0.32), 2.0, true)
				canvas.draw_line(t_mid, t_mid + dir * 7.0 - perp * 4.5, Color(1.25, 0.22, 0.32), 2.0, true)

			if head_tex != null:
				draw_tex_centered(canvas, head_tex, sp + dir * 4.0, 56.0, head_angle + PI * 0.5, col_m if invuln_timer > 0 else Color.WHITE)
			else:
				var head_pts = PackedVector2Array([
					sp + dir * 27.0,
					sp + dir * 6.0 + perp * 16.0,
					sp - dir * 12.0 + perp * 19.0,
					sp - dir * 17.0,
					sp - dir * 12.0 - perp * 19.0,
					sp + dir * 6.0 - perp * 16.0
				])
				canvas.draw_colored_polygon(head_pts, col_d)
				canvas.draw_circle(sp + dir * 2.0, r * 0.88, col_m)
				var eye_l = sp + dir * 7.0 + perp * 9.5
				var eye_r = sp + dir * 7.0 - perp * 9.5
				canvas.draw_circle(eye_l, 5.2, Color(1.35, 1.05, 0.2))
				canvas.draw_circle(eye_r, 5.2, Color(1.35, 1.05, 0.2))
				canvas.draw_line(eye_l - perp * 3.0, eye_l + perp * 3.0, Color(0.05, 0.05, 0.05), 2.0)
				canvas.draw_line(eye_r - perp * 3.0, eye_r + perp * 3.0, Color(0.05, 0.05, 0.05), 2.0)

			if shields > 0:
				var s_ang = time * 2.5
				canvas.draw_arc(sp, 32.0, s_ang, s_ang + PI * 0.7, 16, Color(1.3, 0.9, 0.25, 0.75), 3.0)
				canvas.draw_arc(sp, 32.0, s_ang + PI, s_ang + PI * 1.7, 16, Color(1.3, 0.9, 0.25, 0.75), 3.0)
		else:
			if scale_tex != null:
				var seg_ang = (segments[i - 1] - segments[i]).angle()
				draw_tex_centered(canvas, scale_tex, sp, r * 2.1, seg_ang + PI * 0.5, col_m)
			else:
				canvas.draw_circle(sp, r, col_m)
				if i % 2 == 1:
					var scale_pulse = 0.38 + sin(time * 5.0 - i * 0.5) * 0.06
					canvas.draw_circle(sp, r * scale_pulse, Color(0.95, 0.85, 0.32, 0.85))

static func draw_enemy_detailed(canvas: CanvasItem, e: Dictionary, sp: Vector2, time: float, assets: AssetManager = null) -> void:
	var r: float = e["radius"]
	var is_flashing: bool = e["flash"] > 0
	var col: Color = Color.WHITE if is_flashing else e["color"]
	var e_type: String = e["type"]
	var phase: float = e["phase"]
	
	# Zemin golgesi
	canvas.draw_circle(sp + Vector2(0, 7), r * 0.95, Color(0, 0, 0, 0.36))
	
	var tex = assets.get_tex(e_type) if assets else null
	if tex != null:
		var walk_wobble = sin(time * 14.0 + phase) * 0.14
		var squash = 1.0 + sin(time * 14.0 + phase) * 0.06
		var tint = Color(2.5, 2.5, 2.5, 1.0) if is_flashing else Color.WHITE
		draw_tex_centered(canvas, tex, sp, r * 2.5 * squash, walk_wobble, tint)
	else:
		if e_type == "beetle":
			var leg_swing = sin(time * 16.0 + phase) * 4.0
			for side in [-1.0, 1.0]:
				for b in [-1, 0, 1]:
					var start_p = sp + Vector2(b * 6.0, side * r * 0.6)
					var end_p = sp + Vector2(b * 9.0 + leg_swing * (1 if b % 2 == 0 else -1), side * (r + 8.0))
					canvas.draw_line(start_p, end_p, Color(0.25, 0.06, 0.1), 2.5, true)
			canvas.draw_circle(sp, r, col)
			canvas.draw_circle(sp, r * 0.55, Color(1.1, 0.38, 0.45, 0.6))
			canvas.draw_line(sp + Vector2(-5, -r), sp + Vector2(-2, -r - 7), Color(0.9, 0.8, 0.7), 2.5)
			canvas.draw_line(sp + Vector2(5, -r), sp + Vector2(2, -r - 7), Color(0.9, 0.8, 0.7), 2.5)
		elif e_type == "wolf":
			var ears_l = PackedVector2Array([sp + Vector2(-12, -8), sp + Vector2(-16, -24), sp + Vector2(-3, -13)])
			var ears_r = PackedVector2Array([sp + Vector2(12, -8), sp + Vector2(16, -24), sp + Vector2(3, -13)])
			canvas.draw_colored_polygon(ears_l, col.darkened(0.3))
			canvas.draw_colored_polygon(ears_r, col.darkened(0.3))
			canvas.draw_circle(sp, r, col)
			canvas.draw_circle(sp + Vector2(-6, -3), 3.2, Color(1.4, 1.2, 0.2))
			canvas.draw_circle(sp + Vector2(6, -3), 3.2, Color(1.4, 1.2, 0.2))
		elif e_type == "golem":
			var oct = PackedVector2Array()
			for k in range(8):
				var ang = k * TAU / 8.0 + sin(time * 2.0 + phase) * 0.08
				oct.append(sp + Vector2(cos(ang), sin(ang)) * r)
			canvas.draw_colored_polygon(oct, col.darkened(0.25))
			canvas.draw_polyline(oct + PackedVector2Array([oct[0]]), Color(0.85, 0.45, 1.25), 3.0)
			canvas.draw_circle(sp, r * 0.48, Color(0.95, 0.45, 1.4, 0.75 + 0.25 * sin(time * 5.0)))

	# Mini Can Bari
	if e["hp"] < e["max_hp"]:
		var bw = r * 1.9
		var ratio = clamp(e["hp"] / e["max_hp"], 0.0, 1.0)
		canvas.draw_rect(Rect2(sp.x - bw * 0.5, sp.y - r - 12, bw, 4.5), Color(0.08, 0.08, 0.08, 0.85))
		canvas.draw_rect(Rect2(sp.x - bw * 0.5, sp.y - r - 12, bw * ratio, 4.5), Color(1.2, 0.28, 0.28))

static func draw_card_icon(canvas: CanvasItem, icon_id: String, center: Vector2, col: Color, time: float) -> void:
	var pulse = 1.0 + sin(time * 4.0) * 0.06
	canvas.draw_circle(center, 34.0 * pulse, Color(col.r, col.g, col.b, 0.14))
	canvas.draw_arc(center, 30.0, 0, TAU, 32, Color(col.r, col.g, col.b, 0.55), 2.0)
	match icon_id:
		"venom":
			var drop = PackedVector2Array([center + Vector2(0, -18), center + Vector2(13, 4), center + Vector2(0, 18), center + Vector2(-13, 4)])
			canvas.draw_colored_polygon(drop, col)
			canvas.draw_circle(center + Vector2(-3, 2), 4.0, Color.WHITE)
		"thorn":
			for k in range(6):
				var ang = k * TAU / 6.0 + time * 0.8
				canvas.draw_line(center + Vector2(cos(ang), sin(ang)) * 6.0, center + Vector2(cos(ang), sin(ang)) * 22.0, col, 3.5, true)
			canvas.draw_circle(center, 7.0, Color(1.0, 0.9, 0.7))
		"lightning":
			var bolt = PackedVector2Array([center + Vector2(4, -20), center + Vector2(-10, 2), center + Vector2(0, 2), center + Vector2(-5, 20), center + Vector2(11, -2), center + Vector2(1, -2)])
			canvas.draw_colored_polygon(bolt, col)
		"coil":
			canvas.draw_arc(center, 18.0, 0.3, TAU - 0.3, 28, col, 4.5)
			canvas.draw_circle(center + Vector2(16, 4), 5.5, Color.WHITE)
		"shield":
			var sh = PackedVector2Array([center + Vector2(-15, -14), center + Vector2(15, -14), center + Vector2(15, 2), center + Vector2(0, 20), center + Vector2(-15, 2)])
			canvas.draw_colored_polygon(sh, Color(col.r, col.g, col.b, 0.35))
			canvas.draw_polyline(sh + PackedVector2Array([sh[0]]), col, 3.0)
		"speed":
			for i in range(-1, 2):
				var y_off = i * 9.0
				canvas.draw_line(center + Vector2(-16, y_off), center + Vector2(6, y_off), col, 3.0)
				canvas.draw_line(center + Vector2(6, y_off), center + Vector2(0, y_off - 4), col, 2.5)
				canvas.draw_line(center + Vector2(6, y_off), center + Vector2(0, y_off + 4), col, 2.5)
		"heal":
			canvas.draw_rect(Rect2(center.x - 5, center.y - 16, 10, 32), col)
			canvas.draw_rect(Rect2(center.x - 16, center.y - 5, 32, 10), col)
		"magnet":
			canvas.draw_arc(center + Vector2(0, -2), 14.0, PI, TAU, 20, col, 5.0)
			canvas.draw_line(center + Vector2(-14, -2), center + Vector2(-14, 14), col, 5.0)
			canvas.draw_line(center + Vector2(14, -2), center + Vector2(14, 14), col, 5.0)
		"aura":
			canvas.draw_arc(center, 12.0, 0, TAU, 24, col, 2.5)
			canvas.draw_arc(center, 21.0, 0, TAU, 28, Color(col.r, col.g, col.b, 0.6), 2.0)
		"apex":
			var crown = PackedVector2Array([center + Vector2(-18, 12), center + Vector2(-18, -10), center + Vector2(-7, 2), center + Vector2(0, -16), center + Vector2(7, 2), center + Vector2(18, -10), center + Vector2(18, 12)])
			canvas.draw_colored_polygon(crown, col)

static func draw_rune_card(canvas: CanvasItem, rect: Rect2, card: Dictionary, lvl: int, anim_progress: float, time: float, custom_font: Font = null) -> void:
	var r_info = CardData.get_rarity_info(card["rarity"])
	var col: Color = r_info["color"]
	var bg: Color = r_info["bg"]
	var font = custom_font if custom_font != null else ThemeDB.fallback_font
	var slide_offset = (1.0 - anim_progress) * 90.0
	var alpha = clamp(anim_progress * 1.4, 0.0, 1.0)
	var r = Rect2(rect.position + Vector2(0, slide_offset), rect.size)
	canvas.draw_rect(Rect2(r.position + Vector2(0, 8), r.size), Color(0, 0, 0, 0.55 * alpha))
	canvas.draw_rect(r, Color(bg.r, bg.g, bg.b, 0.96 * alpha))
	canvas.draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 6), Color(col.r, col.g, col.b, alpha))
	canvas.draw_rect(r, Color(col.r, col.g, col.b, 0.85 * alpha), false, 3.0)
	var icon_center = Vector2(r.position.x + 68, r.position.y + r.size.y * 0.5)
	draw_card_icon(canvas, card["icon"], icon_center, Color(col.r, col.g, col.b, alpha), time)
	var text_x = r.position.x + 132
	canvas.draw_string(font, Vector2(text_x, r.position.y + 32), r_info["label"], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(col.r, col.g, col.b, alpha))
	var lvl_txt = "EVRİM!" if card["rarity"] == CardData.Rarity.EVOLUTION else ("YENİ" if lvl == 0 else "SV. %d -> %d" % [lvl, lvl + 1])
	canvas.draw_string(font, Vector2(r.position.x + r.size.x - 135, r.position.y + 32), lvl_txt, HORIZONTAL_ALIGNMENT_RIGHT, 115, 15, Color(1.0, 0.95, 0.75, alpha))
	canvas.draw_string(font, Vector2(text_x, r.position.y + 64), card["title"], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1.0, 0.98, 0.92, alpha))
	canvas.draw_multiline_string(font, Vector2(text_x, r.position.y + 94), card["desc"], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 150, 19, -1, Color(0.84, 0.90, 0.85, alpha))
	if card.has("tip"):
		canvas.draw_string(font, Vector2(text_x, r.position.y + 165), card["tip"], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 150, 15, Color(col.r, col.g, col.b, 0.85 * alpha))
