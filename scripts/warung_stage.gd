class_name WarungStage
extends Control

var _anim_time: float = 0.0
var _rain_drops: Array = []

func _ready() -> void:
	custom_minimum_size = Vector2(0, 235)
	clip_contents = true
	for i in range(28):
		_rain_drops.append(Vector2(randf(), randf()))

func _process(delta: float) -> void:
	_anim_time += delta
	if GameState.weather == "Hujan":
		for i in range(_rain_drops.size()):
			var p: Vector2 = _rain_drops[i]
			p.y += delta * 1.35
			p.x -= delta * 0.2
			if p.y > 1.0:
				p.y = 0.0
				p.x = randf()
			_rain_drops[i] = p
	queue_redraw()

func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 10.0 or h <= 10.0:
		return

	# Langit sesuai jam & cuaca
	var sky_col := Color("#2B5C78")
	if GameState.current_hour >= 17.5:
		sky_col = Color("#4A314D")
	elif GameState.current_hour >= 15.0:
		sky_col = Color("#8D563B")
	if GameState.weather == "Hujan":
		sky_col = sky_col.darkened(0.35)
	elif GameState.weather == "Mendung":
		sky_col = sky_col.darkened(0.18)

	draw_rect(Rect2(0, 0, w, h), sky_col)

	# Dinding warung
	var wall_rect := Rect2(14, 48, w - 28, h - 56)
	draw_rect(wall_rect, Color("#3B2B23"))
	draw_rect(Rect2(24, 58, w - 48, h - 76), Color("#263830"))

	# Rak barang (visual stok real-time)
	var etalase_lv := int(GameState.upgrades["etalase"]["level"])
	var shelf_bg := Color("#35564A") if etalase_lv > 0 else Color("#4E342E")
	draw_rect(Rect2(34, 72, w - 68, 86), shelf_bg)
	draw_rect(Rect2(34, 113, w - 68, 6), Color("#8D6E63"))
	draw_rect(Rect2(34, 154, w - 68, 6), Color("#8D6E63"))

	var keys := GameState.products.keys()
	var slot_w := (w - 92.0) / 5.0
	for idx in range(mini(10, keys.size())):
		var p: Dictionary = GameState.products[keys[idx]]
		var row := idx / 5
		var col := idx % 5
		var stock := int(p["stock"])
		var bx := 46.0 + float(col) * slot_w
		var by := 82.0 + float(row) * 41.0
		var item_col := Color(str(p["color"]))
		if stock <= 0:
			draw_rect(Rect2(bx, by + 10, slot_w - 14, 18), Color(0.15, 0.15, 0.15, 0.55))
		else:
			var count_draw := mini(3, maxi(1, int(ceil(float(stock) / 5.0))))
			for j in range(count_draw):
				var iw := (slot_w - 22.0) / 3.0
				draw_rect(Rect2(bx + j * (iw + 3.0), by + 4, iw, 25), item_col)

	# Meja kasir
	draw_rect(Rect2(22, h - 62, w - 44, 54), Color("#6D4C41"))
	draw_rect(Rect2(22, h - 66, w - 44, 9), Color("#A1887F"))

	# Penjaga warung di balik meja
	var penjaga := GameState.get_penjaga()
	var p_col := Color(str(penjaga.get("color", "#81C784")))
	var bob := sin(_anim_time * 3.2) * 2.5
	var cx := w * 0.5
	draw_circle(Vector2(cx, h - 78 + bob), 18.0, Color("#FFCC99"))
	draw_rect(Rect2(cx - 22, h - 62 + bob * 0.5, 44, 24), p_col)

	# Stand QRIS (jika upgrade)
	if int(GameState.upgrades["qris"]["level"]) > 0:
		draw_rect(Rect2(cx + 58, h - 86, 26, 24), Color("#ECEFF1"))
		draw_rect(Rect2(cx + 62, h - 82, 18, 14), Color("#263238"))

	# Kipas angin (jika upgrade)
	if int(GameState.upgrades["kipas"]["level"]) > 0:
		var fx := w - 68.0
		var fy := h - 88.0
		draw_circle(Vector2(fx, fy), 16.0, Color("#455A64"))
		for b in range(3):
			var ang := _anim_time * 9.0 + float(b) * TAU / 3.0
			draw_line(Vector2(fx, fy), Vector2(fx + cos(ang) * 12.0, fy + sin(ang) * 12.0), Color("#80DEEA"), 3.0)

	# Indikator lampu AUTO di meja kasir
	var auto_col := UiTheme.COL_ACCENT_GREEN if GameState.auto_serve_enabled else Color("#546E7A")
	var pulse := 1.0 + (sin(_anim_time * 6.0) * 0.18 if GameState.auto_serve_enabled else 0.0)
	draw_circle(Vector2(66, h - 42), 9.0 * pulse, auto_col)

	# Atap / Spanduk Warung bergaris
	var stripe_count := 10
	var sw := w / float(stripe_count)
	for i in range(stripe_count):
		var sc := Color("#D84315") if i % 2 == 0 else Color("#FF8F00")
		if int(GameState.upgrades["spanduk"]["level"]) > 0 and i % 2 == 1:
			sc = Color("#FFD54F")
		draw_rect(Rect2(float(i) * sw, 0, sw + 1.0, 44), sc)
		draw_circle(Vector2(float(i) * sw + sw * 0.5, 44), sw * 0.5, sc)

	# Papan nama warung di tengah atap
	var sign_w := minf(w - 80.0, 340.0)
	var sign_x := (w - sign_w) * 0.5
	draw_rect(Rect2(sign_x, 8, sign_w, 30), Color("#1B2E26"))
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(sign_x + 12, 29), GameState.warung_name.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, sign_w - 24, 17, UiTheme.COL_ACCENT_GOLD)

	# Rintik hujan
	if GameState.weather == "Hujan":
		for p in _rain_drops:
			var rx: float = p.x * w
			var ry: float = p.y * h
			draw_line(Vector2(rx, ry), Vector2(rx - 4.0, ry + 14.0), Color(0.65, 0.85, 1.0, 0.55), 1.8)
