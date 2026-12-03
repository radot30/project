extends Control

const CUSTOMER_POOL := [
	{"name": "Pak RT", "icon": "👴", "color": "#8D6E63"},
	{"name": "Ibu Ani", "icon": "👩", "color": "#EC407A"},
	{"name": "Bang Ojek", "icon": "🏍", "color": "#43A047"},
	{"name": "Anak Sekolah", "icon": "🎒", "color": "#42A5F5"},
	{"name": "Mas Kantoran", "icon": "💼", "color": "#5C6BC0"},
	{"name": "Nenek Siti", "icon": "👵", "color": "#AB47BC"},
	{"name": "Kang Tukang", "icon": "🧢", "color": "#FB8C00"},
	{"name": "Mbak Kos", "icon": "👜", "color": "#26A69A"},
	{"name": "Pak Haji", "icon": "🕌", "color": "#66BB6A"},
	{"name": "Dek Budi", "icon": "👦", "color": "#FFA726"},
]

# State antrean pembeli
# Tiap item: {uid, name, icon, color, items: [{id, qty}], patience, max_patience, auto_progress}
var _queue: Array = []
var _next_uid: int = 1
var _spawn_timer: float = 1.4
var _paused: bool = false
var _day_ended: bool = false
var _active_auto_uid: int = -1
var _low_stock_warned: bool = false

# Referensi UI HUD
var _lbl_day_time: Label
var _lbl_cash: Label
var _lbl_profit: Label
var _lbl_rating: Label
var _energy_bar: ProgressBar
var _btn_auto_pill: Button
var _queue_container: VBoxContainer
var _queue_header_lbl: Label
var _toast_panel: PanelContainer
var _toast_lbl: Label
var _toast_timer: float = 0.0
var _modal_layer: Control

# Cache bar per customer uid agar update 60 FPS ringan tanpa rebuild node
var _patience_bars: Dictionary = {}
var _auto_bars: Dictionary = {}

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	GameState.state_changed.connect(_refresh_hud)
	GameState.auto_serve_changed.connect(_on_auto_serve_changed)
	GameState.notification_pushed.connect(_show_toast)
	GameState.sale_completed.connect(_on_sale_completed)
	_refresh_hud()
	_spawn_customer()

func _exit_tree() -> void:
	if GameState.state_changed.is_connected(_refresh_hud):
		GameState.state_changed.disconnect(_refresh_hud)
	if GameState.auto_serve_changed.is_connected(_on_auto_serve_changed):
		GameState.auto_serve_changed.disconnect(_on_auto_serve_changed)
	if GameState.notification_pushed.is_connected(_show_toast):
		GameState.notification_pushed.disconnect(_show_toast)
	if GameState.sale_completed.is_connected(_on_sale_completed):
		GameState.sale_completed.disconnect(_on_sale_completed)

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = UiTheme.COL_BG_DARK
	add_child(bg)

	var main_v := VBoxContainer.new()
	main_v.set_anchors_preset(Control.PRESET_FULL_RECT)
	main_v.add_theme_constant_override("separation", 8)
	add_child(main_v)

	# 1. TOP HUD BAR
	var hud_panel := PanelContainer.new()
	hud_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.COL_BG_PANEL, 0, UiTheme.COL_BORDER, 0, 14, 10))
	main_v.add_child(hud_panel)

	var hud_v := VBoxContainer.new()
	hud_v.add_theme_constant_override("separation", 6)
	hud_panel.add_child(hud_v)

	# Baris atas HUD: Hari/Jam/Cuaca + Tombol Auto Pill + Tombol Menu
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 8)
	hud_v.add_child(top_row)

	_lbl_day_time = UiTheme.make_label("Hari 1 • 07:00 • ☀ Cerah", 18, UiTheme.COL_ACCENT_GOLD)
	_lbl_day_time.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(_lbl_day_time)

	_btn_auto_pill = Button.new()
	_btn_auto_pill.custom_minimum_size = Vector2(142, 38)
	_btn_auto_pill.pressed.connect(_open_settings_menu)
	top_row.add_child(_btn_auto_pill)

	var btn_menu := Button.new()
	btn_menu.text = "⚙ Menu"
	btn_menu.custom_minimum_size = Vector2(104, 38)
	UiTheme.style_button(btn_menu, Color("#35564A"), UiTheme.COL_CREAM, 10, 16)
	btn_menu.pressed.connect(_open_settings_menu)
	top_row.add_child(btn_menu)

	# Baris kedua HUD: Kas, Laba Harian, Rating, Energi
	var stats_row := HBoxContainer.new()
	stats_row.add_theme_constant_override("separation", 10)
	hud_v.add_child(stats_row)

	_lbl_cash = UiTheme.make_label("💰 Rp 250.000", 20, Color.WHITE)
	_lbl_cash.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_row.add_child(_lbl_cash)

	_lbl_profit = UiTheme.make_label("Laba: Rp 0", 16, UiTheme.COL_ACCENT_GREEN)
	stats_row.add_child(_lbl_profit)

	_lbl_rating = UiTheme.make_label("★ 4.6", 17, UiTheme.COL_ACCENT_GOLD)
	stats_row.add_child(_lbl_rating)

	var energy_row := HBoxContainer.new()
	energy_row.add_theme_constant_override("separation", 8)
	hud_v.add_child(energy_row)
	energy_row.add_child(UiTheme.make_label("⚡ Energi", 14, UiTheme.COL_WARM_SUB))

	_energy_bar = ProgressBar.new()
	_energy_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_energy_bar.custom_minimum_size = Vector2(0, 16)
	_energy_bar.max_value = 100.0
	_energy_bar.value = 100.0
	_energy_bar.show_percentage = false
	_energy_bar.add_theme_stylebox_override("background", UiTheme.make_panel(Color("#121D18"), 6, Color(0, 0, 0, 0), 0, 0, 0))
	_energy_bar.add_theme_stylebox_override("fill", UiTheme.make_panel(UiTheme.COL_ACCENT_BLUE, 6, Color(0, 0, 0, 0), 0, 0, 0))
	energy_row.add_child(_energy_bar)

	# 2. VISUAL WARUNG STAGE
	var stage_margin := MarginContainer.new()
	stage_margin.add_theme_constant_override("margin_left", 12)
	stage_margin.add_theme_constant_override("margin_right", 12)
	main_v.add_child(stage_margin)

	var stage := WarungStage.new()
	stage_margin.add_child(stage)

	# 3. ANTREAN PEMBELI SECTION
	var q_header_m := MarginContainer.new()
	q_header_m.add_theme_constant_override("margin_left", 16)
	q_header_m.add_theme_constant_override("margin_right", 16)
	main_v.add_child(q_header_m)

	var q_hdr := HBoxContainer.new()
	q_header_m.add_child(q_hdr)
	_queue_header_lbl = UiTheme.make_label("👥 Antrean Pembeli (0/3) • Kasir Uang Pas", 18, UiTheme.COL_ACCENT_GOLD)
	_queue_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	q_hdr.add_child(_queue_header_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main_v.add_child(scroll)

	var q_margin := MarginContainer.new()
	q_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	q_margin.add_theme_constant_override("margin_left", 12)
	q_margin.add_theme_constant_override("margin_right", 12)
	q_margin.add_theme_constant_override("margin_bottom", 8)
	scroll.add_child(q_margin)

	_queue_container = VBoxContainer.new()
	_queue_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_queue_container.add_theme_constant_override("separation", 10)
	q_margin.add_child(_queue_container)

	# 4. BOTTOM ACTION BAR (HP WARUNG)
	var nav_panel := PanelContainer.new()
	nav_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.COL_BG_PANEL, 0, UiTheme.COL_BORDER, 0, 10, 10))
	main_v.add_child(nav_panel)

	var nav_row := HBoxContainer.new()
	nav_row.add_theme_constant_override("separation", 8)
	nav_panel.add_child(nav_row)

	var tabs := [
		["🛒\nKulakan", _open_kulakan_modal, Color("#2E7D32")],
		["📦\nStok", _open_stok_modal, Color("#0277BD")],
		["📊\nLaba", _open_laba_modal, Color("#F57C00")],
		["⬆\nUpgrade", _open_upgrade_modal, Color("#6A1B9A")],
		["🎯\nMisi", _open_misi_modal, Color("#00695C")],
	]
	for t in tabs:
		var b := Button.new()
		b.text = str(t[0])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 66)
		UiTheme.style_button(b, t[2], Color.WHITE, 12, 15)
		b.pressed.connect(func():
			SoundManager.play_click()
			t[1].call()
		)
		nav_row.add_child(b)

	# Toast Notification Layer
	_toast_panel = PanelContainer.new()
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_toast_panel.offset_top = 116
	_toast_panel.offset_left = 24
	_toast_panel.offset_right = -24
	_toast_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(Color("#1B5E20"), 12, UiTheme.COL_ACCENT_GOLD, 2, 16, 10))
	add_child(_toast_panel)

	_toast_lbl = UiTheme.make_label("", 17, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_toast_panel.add_child(_toast_lbl)

	# Modal Layer
	_modal_layer = Control.new()
	_modal_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_modal_layer)

func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_panel.visible = false

	if _paused or _day_ended:
		return

	# Waktu warung berjalan (07:00 -> 21:00, 1 jam game ~ 12 detik nyata)
	GameState.current_hour += delta / 12.0
	if GameState.current_hour >= 21.0:
		GameState.current_hour = 21.0
		_trigger_end_day()
		return

	_lbl_day_time.text = "Hari %d • %s • %s" % [GameState.day, GameState.format_clock(), _weather_icon() + " " + GameState.weather]

	# Spawn pembeli acak
	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		if _queue.size() < GameState.get_max_queue_size():
			_spawn_customer()
		_spawn_timer = GameState.get_spawn_interval() * randf_range(0.8, 1.2)

	# Update kesabaran pembeli
	var left_indices: Array = []
	for i in range(_queue.size()):
		var c: Dictionary = _queue[i]
		c["patience"] = float(c["patience"]) - delta
		var uid: int = int(c["uid"])
		if _patience_bars.has(uid) and is_instance_valid(_patience_bars[uid]):
			var bar: ProgressBar = _patience_bars[uid]
			bar.value = maxf(0.0, float(c["patience"]))
		if float(c["patience"]) <= 0.0:
			left_indices.append(i)

	if left_indices.size() > 0:
		for idx in range(left_indices.size() - 1, -1, -1):
			var c_left: Dictionary = _queue[left_indices[idx]]
			var reason := "stok barang habis" if not GameState.has_stock_for_order(c_left["items"]) else "kelamaan menunggu"
			_queue.remove_at(left_indices[idx])
			GameState.record_missed_customer(str(c_left["name"]), reason)
			_show_toast("%s pergi (%s)!" % [str(c_left["name"]), reason], true)
		_rebuild_queue_ui()
		return

	# FITUR AUTO MELAYANI PEMBELI (ketika toggle ON di Menu)
	if GameState.auto_serve_enabled and _queue.size() > 0:
		_process_auto_serve(delta)

func _process_auto_serve(delta: float) -> void:
	# Cari pembeli pertama di antrean yang stok pesanannya tersedia
	var target_idx := -1
	for i in range(_queue.size()):
		if GameState.has_stock_for_order(_queue[i]["items"]):
			target_idx = i
			break

	if target_idx == -1:
		_active_auto_uid = -1
		if not _low_stock_warned:
			_low_stock_warned = true
			_show_toast("Auto Melayani menunggu: stok pesanan habis, silakan Kulakan!", true)
		return

	_low_stock_warned = false
	var c: Dictionary = _queue[target_idx]
	var uid: int = int(c["uid"])
	if _active_auto_uid != uid:
		_active_auto_uid = uid
		c["auto_progress"] = 0.0
		_rebuild_queue_ui()

	var duration := GameState.get_auto_serve_duration()
	c["auto_progress"] = float(c.get("auto_progress", 0.0)) + delta
	if _auto_bars.has(uid) and is_instance_valid(_auto_bars[uid]):
		var ab: ProgressBar = _auto_bars[uid]
		ab.max_value = duration
		ab.value = minf(duration, float(c["auto_progress"]))

	if float(c["auto_progress"]) >= duration:
		_active_auto_uid = -1
		_serve_customer_by_uid(uid, true)

func _spawn_customer() -> void:
	var profile: Dictionary = CUSTOMER_POOL[randi() % CUSTOMER_POOL.size()]
	var product_keys := GameState.products.keys()
	var item_count := randi_range(1, 3)
	var chosen_ids: Array = []
	var order_items: Array = []

	for _i in range(item_count):
		var pid: String = str(product_keys[randi() % product_keys.size()])
		if pid in chosen_ids:
			continue
		chosen_ids.append(pid)
		order_items.append({"id": pid, "qty": randi_range(1, 2)})

	var max_p := randf_range(24.0, 34.0) * GameState.get_patience_multiplier()
	var customer := {
		"uid": _next_uid,
		"name": str(profile["name"]),
		"icon": str(profile["icon"]),
		"color": str(profile["color"]),
		"items": order_items,
		"patience": max_p,
		"max_patience": max_p,
		"auto_progress": 0.0,
	}
	_next_uid += 1
	_queue.append(customer)
	SoundManager.play_customer()
	_rebuild_queue_ui()

func _serve_customer_by_uid(uid: int, is_auto: bool) -> void:
	for i in range(_queue.size()):
		if int(_queue[i]["uid"]) == uid:
			var c: Dictionary = _queue[i]
			if GameState.process_sale(str(c["name"]), c["items"], is_auto):
				_queue.remove_at(i)
				_rebuild_queue_ui()
			return

func _dismiss_customer_by_uid(uid: int) -> void:
	for i in range(_queue.size()):
		if int(_queue[i]["uid"]) == uid:
			var c: Dictionary = _queue[i]
			_queue.remove_at(i)
			GameState.record_missed_customer(str(c["name"]), "pesanan ditolak")
			_rebuild_queue_ui()
			return

func _rebuild_queue_ui() -> void:
	_patience_bars.clear()
	_auto_bars.clear()
	for child in _queue_container.get_children():
		child.queue_free()

	_queue_header_lbl.text = "👥 Antrean Pembeli (%d/%d) • Kasir Uang Pas" % [_queue.size(), GameState.get_max_queue_size()]

	if _queue.is_empty():
		var empty_card := PanelContainer.new()
		empty_card.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.COL_BG_PANEL, 14, UiTheme.COL_BORDER, 1, 18, 22))
		_queue_container.add_child(empty_card)
		empty_card.add_child(UiTheme.make_label("Menunggu pembeli datang ke warung...", 18, UiTheme.COL_WARM_SUB, HORIZONTAL_ALIGNMENT_CENTER))
		return

	for c in _queue:
		var uid: int = int(c["uid"])
		var has_stock := GameState.has_stock_for_order(c["items"])
		var total_price := GameState.get_order_total(c["items"])
		var is_auto_target := GameState.auto_serve_enabled and _active_auto_uid == uid and has_stock

		var border_col := UiTheme.COL_ACCENT_GREEN if is_auto_target else (UiTheme.COL_BORDER if has_stock else UiTheme.COL_ACCENT_RED)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.COL_BG_CARD, 16, border_col, 2, 16, 12))
		_queue_container.add_child(card)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 8)
		card.add_child(cv)

		# Baris nama pembeli + total uang pas
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 10)
		cv.add_child(top)

		var name_lbl := UiTheme.make_label("%s %s" % [str(c["icon"]), str(c["name"])], 21, Color.WHITE)
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(name_lbl)

		var price_lbl := UiTheme.make_label("%s (Uang Pas)" % UiTheme.format_rp(total_price), 18, UiTheme.COL_ACCENT_GOLD)
		top.add_child(price_lbl)

		# Daftar barang pesanan
		var items_flow := HFlowContainer.new()
		items_flow.add_theme_constant_override("h_separation", 8)
		items_flow.add_theme_constant_override("v_separation", 6)
		cv.add_child(items_flow)

		for entry in c["items"]:
			var pid: String = str(entry["id"])
			var qty: int = int(entry["qty"])
			var p: Dictionary = GameState.products[pid]
			var enough := int(p["stock"]) >= qty
			var chip := PanelContainer.new()
			var chip_bg := Color("#1E3B2F") if enough else Color("#5C1F1F")
			chip.add_theme_stylebox_override("panel", UiTheme.make_panel(chip_bg, 8, Color(0, 0, 0, 0), 0, 10, 5))
			var status_txt := "" if enough else " (Habis!)"
			chip.add_child(UiTheme.make_label("%s %s x%d%s" % [str(p["icon"]), str(p["name"]), qty, status_txt], 15, Color.WHITE if enough else Color("#FFCDD2")))
			items_flow.add_child(chip)

		# Bar Kesabaran
		var p_bar := ProgressBar.new()
		p_bar.custom_minimum_size = Vector2(0, 10)
		p_bar.max_value = float(c["max_patience"])
		p_bar.value = float(c["patience"])
		p_bar.show_percentage = false
		p_bar.add_theme_stylebox_override("background", UiTheme.make_panel(Color("#121D18"), 5, Color(0, 0, 0, 0), 0, 0, 0))
		p_bar.add_theme_stylebox_override("fill", UiTheme.make_panel(UiTheme.COL_ACCENT_ORANGE, 5, Color(0, 0, 0, 0), 0, 0, 0))
		cv.add_child(p_bar)
		_patience_bars[uid] = p_bar

		# Indikator Auto Melayani Pembeli jika aktif pada pembeli ini
		if is_auto_target:
			var auto_row := VBoxContainer.new()
			auto_row.add_theme_constant_override("separation", 4)
			cv.add_child(auto_row)
			auto_row.add_child(UiTheme.make_label("🤖 Auto Melayani Pembeli sedang memproses uang pas...", 14, UiTheme.COL_ACCENT_GREEN))
			var a_bar := ProgressBar.new()
			a_bar.custom_minimum_size = Vector2(0, 10)
			a_bar.max_value = GameState.get_auto_serve_duration()
			a_bar.value = float(c.get("auto_progress", 0.0))
			a_bar.show_percentage = false
			a_bar.add_theme_stylebox_override("background", UiTheme.make_panel(Color("#121D18"), 5, Color(0, 0, 0, 0), 0, 0, 0))
			a_bar.add_theme_stylebox_override("fill", UiTheme.make_panel(UiTheme.COL_ACCENT_GREEN, 5, Color(0, 0, 0, 0), 0, 0, 0))
			auto_row.add_child(a_bar)
			_auto_bars[uid] = a_bar

		# Tombol Aksi Manual
		var act_row := HBoxContainer.new()
		act_row.add_theme_constant_override("separation", 8)
		cv.add_child(act_row)

		if has_stock:
			var btn_serve := Button.new()
			btn_serve.text = "✅ Layani Sekarang (%s)" % UiTheme.format_rp(total_price)
			btn_serve.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn_serve.custom_minimum_size = Vector2(0, 48)
			UiTheme.style_button(btn_serve, UiTheme.COL_ACCENT_GREEN, Color.WHITE, 12, 17)
			btn_serve.pressed.connect(_serve_customer_by_uid.bind(uid, false))
			act_row.add_child(btn_serve)
		else:
			var btn_restock := Button.new()
			btn_restock.text = "🛒 Stok Habis — Buka Kulakan"
			btn_restock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn_restock.custom_minimum_size = Vector2(0, 48)
			UiTheme.style_button(btn_restock, UiTheme.COL_ACCENT_ORANGE, Color.WHITE, 12, 16)
			btn_restock.pressed.connect(func():
				SoundManager.play_click()
				_open_kulakan_modal()
			)
			act_row.add_child(btn_restock)

			var btn_reject := Button.new()
			btn_reject.text = "Tolak"
			btn_reject.custom_minimum_size = Vector2(96, 48)
			UiTheme.style_button(btn_reject, Color("#5C2B2B"), Color.WHITE, 12, 16)
			btn_reject.pressed.connect(_dismiss_customer_by_uid.bind(uid))
			act_row.add_child(btn_reject)

func _refresh_hud() -> void:
	if _lbl_cash == null:
		return
	_lbl_day_time.text = "Hari %d • %s • %s" % [GameState.day, GameState.format_clock(), _weather_icon() + " " + GameState.weather]
	_lbl_cash.text = "💰 " + UiTheme.format_rp(GameState.cash)
	var net := GameState.get_today_net_profit()
	_lbl_profit.text = "Laba: " + UiTheme.format_rp(net)
	_lbl_profit.add_theme_color_override("font_color", UiTheme.COL_ACCENT_GREEN if net >= 0 else UiTheme.COL_ACCENT_RED)
	_lbl_rating.text = "★ %.1f" % GameState.rating
	_energy_bar.value = GameState.energy

	if GameState.auto_serve_enabled:
		_btn_auto_pill.text = "🤖 AUTO: ON"
		UiTheme.style_button(_btn_auto_pill, UiTheme.COL_ACCENT_GREEN, Color.WHITE, 10, 15)
	else:
		_btn_auto_pill.text = "🤖 AUTO: OFF"
		UiTheme.style_button(_btn_auto_pill, Color("#3F4C46"), UiTheme.COL_WARM_SUB, 10, 15)

func _on_auto_serve_changed(_enabled: bool) -> void:
	_active_auto_uid = -1
	_low_stock_warned = false
	_refresh_hud()
	_rebuild_queue_ui()

func _on_sale_completed(customer_name: String, total_price: int, is_auto: bool) -> void:
	var prefix := "🤖 Auto: " if is_auto else "✅ "
	_show_toast("%s%s bayar pas %s" % [prefix, customer_name, UiTheme.format_rp(total_price)], false)

func _show_toast(msg: String, is_error: bool) -> void:
	_toast_lbl.text = msg
	var bg_col := Color("#8E2424") if is_error else Color("#1B5E20")
	_toast_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(bg_col, 12, UiTheme.COL_ACCENT_GOLD, 2, 16, 10))
	_toast_panel.visible = true
	_toast_timer = 2.6

func _weather_icon() -> String:
	match GameState.weather:
		"Hujan":
			return "🌧"
		"Mendung":
			return "⛅"
		_:
			return "☀"

# =========================================================
# MENU & PENGATURAN OVERLAY (TOGGLE AUTO MELAYANI PEMBELI)
# =========================================================
func _open_settings_menu() -> void:
	SoundManager.play_click()
	_clear_modals()
	_paused = true
	var overlay := SettingsOverlay.new()
	overlay.in_game_mode = true
	overlay.closed.connect(func():
		_paused = false
		_rebuild_queue_ui()
	)
	overlay.request_end_day.connect(_trigger_end_day)
	overlay.request_main_menu.connect(func():
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	_modal_layer.add_child(overlay)

# =========================================================
# HELPER MODAL UMUM (HP WARUNG)
# =========================================================
func _clear_modals() -> void:
	for child in _modal_layer.get_children():
		child.queue_free()

func _create_modal_shell(title_text: String) -> VBoxContainer:
	_clear_modals()
	_paused = true

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.06, 0.05, 0.8)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_layer.add_child(dim)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 46)
	margin.add_theme_constant_override("margin_bottom", 46)
	dim.add_child(margin)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.COL_BG_PANEL, 20, UiTheme.COL_BORDER, 2, 18, 18))
	margin.add_child(card)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 12)
	card.add_child(outer)

	var hdr := HBoxContainer.new()
	outer.add_child(hdr)
	var lbl := UiTheme.make_label(title_text, 24, UiTheme.COL_ACCENT_GOLD)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(lbl)

	var btn_x := Button.new()
	btn_x.text = "✕ Tutup"
	btn_x.custom_minimum_size = Vector2(110, 44)
	UiTheme.style_button(btn_x, Color("#3B4D45"), Color.WHITE, 10, 17)
	btn_x.pressed.connect(func():
		SoundManager.play_click()
		_clear_modals()
		_paused = false
		_rebuild_queue_ui()
	)
	hdr.add_child(btn_x)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)

	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 10)
	scroll.add_child(content)
	return content

# =========================================================
# 1. MODAL KULAKAN (BELANJA STOK GROSIR)
# =========================================================
func _open_kulakan_modal() -> void:
	var content := _create_modal_shell("🛒 Belanja Kulakan Grosir")
	var max_s := GameState.get_max_stock_per_item()
	content.add_child(UiTheme.make_label("Saldo Kas: %s • Maks Stok/Barang: %d" % [UiTheme.format_rp(GameState.cash), max_s], 16, UiTheme.COL_WARM_SUB))

	for pid in GameState.products.keys():
		var p: Dictionary = GameState.products[pid]
		var buy_p := GameState.get_buy_price(pid)
		var stock := int(p["stock"])

		var row_card := PanelContainer.new()
		var b_col := UiTheme.COL_ACCENT_RED if stock <= 2 else UiTheme.COL_BORDER
		row_card.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.COL_BG_CARD, 14, b_col, 1, 14, 10))
		content.add_child(row_card)

		var rv := VBoxContainer.new()
		rv.add_theme_constant_override("separation", 6)
		row_card.add_child(rv)

		var top := HBoxContainer.new()
		rv.add_child(top)
		var name_l := UiTheme.make_label("%s %s" % [str(p["icon"]), str(p["name"])], 19, Color.WHITE)
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(name_l)
		top.add_child(UiTheme.make_label("Stok: %d/%d" % [stock, max_s], 16, UiTheme.COL_ACCENT_RED if stock <= 2 else UiTheme.COL_ACCENT_GREEN))

		rv.add_child(UiTheme.make_label("Modal Kulak: %s  •  Harga Jual: %s" % [UiTheme.format_rp(buy_p), UiTheme.format_rp(int(p["sell"]))], 15, UiTheme.COL_WARM_SUB))

		var btns := HBoxContainer.new()
		btns.add_theme_constant_override("separation", 8)
		rv.add_child(btns)

		for qty in [5, 10]:
			var b := Button.new()
			b.text = "+%d (%s)" % [qty, UiTheme.format_rp(buy_p * qty)]
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.custom_minimum_size = Vector2(0, 42)
			UiTheme.style_button(b, UiTheme.COL_ACCENT_GREEN, Color.WHITE, 10, 14)
			b.pressed.connect(func():
				if GameState.buy_stock(pid, qty):
					_open_kulakan_modal()
			)
			btns.add_child(b)

		var fill_qty := max_s - stock
		var b_full := Button.new()
		b_full.text = "Penuh (+%d)" % fill_qty if fill_qty > 0 else "Penuh"
		b_full.disabled = fill_qty <= 0
		b_full.custom_minimum_size = Vector2(130, 42)
		UiTheme.style_button(b_full, UiTheme.COL_ACCENT_ORANGE, Color.WHITE, 10, 14)
		b_full.pressed.connect(func():
			if GameState.buy_stock(pid, fill_qty):
				_open_kulakan_modal()
		)
		btns.add_child(b_full)

# =========================================================
# 2. MODAL STOK & ATUR HARGA JUAL
# =========================================================
func _open_stok_modal() -> void:
	var content := _create_modal_shell("📦 Stok & Atur Harga Jual")
	content.add_child(UiTheme.make_label("Atur margin untung tiap barang. Harga terlalu mahal bisa menurunkan rating warung.", 15, UiTheme.COL_WARM_SUB))

	for pid in GameState.products.keys():
		var p: Dictionary = GameState.products[pid]
		var buy_p := int(p["buy"])
		var sell_p := int(p["sell"])
		var margin := sell_p - buy_p
		var status := "Pas"
		var status_col := UiTheme.COL_ACCENT_GREEN
		if sell_p > int(round(float(buy_p) * 1.45)):
			status = "Agak Mahal"
			status_col = UiTheme.COL_ACCENT_RED
		elif margin <= 500:
			status = "Murah"
			status_col = UiTheme.COL_ACCENT_BLUE

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.COL_BG_CARD, 14, UiTheme.COL_BORDER, 1, 14, 10))
		content.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)

		var info_v := VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info_v)
		info_v.add_child(UiTheme.make_label("%s %s (Stok: %d)" % [str(p["icon"]), str(p["name"]), int(p["stock"])], 18, Color.WHITE))
		info_v.add_child(UiTheme.make_label("Jual: %s • Untung: +%s (%s)" % [UiTheme.format_rp(sell_p), UiTheme.format_rp(margin), status], 15, status_col))

		var btn_min := Button.new()
		btn_min.text = "-500"
		btn_min.custom_minimum_size = Vector2(76, 44)
		UiTheme.style_button(btn_min, Color("#455A64"), Color.WHITE, 10, 15)
		btn_min.pressed.connect(func():
			SoundManager.play_click()
			GameState.set_sell_price(pid, sell_p - 500)
			_open_stok_modal()
		)
		row.add_child(btn_min)

		var btn_plus := Button.new()
		btn_plus.text = "+500"
		btn_plus.custom_minimum_size = Vector2(76, 44)
		UiTheme.style_button(btn_plus, UiTheme.COL_ACCENT_GREEN, Color.WHITE, 10, 15)
		btn_plus.pressed.connect(func():
			SoundManager.play_click()
			GameState.set_sell_price(pid, sell_p + 500)
			_open_stok_modal()
		)
		row.add_child(btn_plus)

# =========================================================
# 3. MODAL BUKU KAS & LABA HARIAN
# =========================================================
func _open_laba_modal() -> void:
	var content := _create_modal_shell("📊 Buku Kas & Laba Harian")

	var sum_card := PanelContainer.new()
	sum_card.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.COL_BG_CARD, 14, UiTheme.COL_ACCENT_GOLD, 1, 16, 14))
	content.add_child(sum_card)

	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 6)
	sum_card.add_child(sv)
	sv.add_child(UiTheme.make_label("Ringkasan Hari ke-%d" % GameState.day, 20, UiTheme.COL_ACCENT_GOLD))
	sv.add_child(UiTheme.make_label("Pembeli Dilayani: %d  •  Terlewat: %d" % [GameState.today_served, GameState.today_missed], 16, UiTheme.COL_CREAM))
	sv.add_child(UiTheme.make_label("Omzet Penjualan: +%s" % UiTheme.format_rp(GameState.today_revenue), 17, UiTheme.COL_ACCENT_GREEN))
	sv.add_child(UiTheme.make_label("HPP Barang Terjual: -%s" % UiTheme.format_rp(GameState.today_cogs), 16, UiTheme.COL_WARM_SUB))
	sv.add_child(UiTheme.make_label("Belanja Kulakan Hari Ini: -%s" % UiTheme.format_rp(GameState.today_restock_cost), 16, UiTheme.COL_WARM_SUB))
	sv.add_child(UiTheme.make_label("Estimasi Sewa & Listrik: -%s" % UiTheme.format_rp(GameState.daily_rent), 16, UiTheme.COL_WARM_SUB))

	var net := GameState.get_today_net_profit()
	sv.add_child(UiTheme.make_label("Laba Bersih Hari Ini: %s" % UiTheme.format_rp(net), 21, UiTheme.COL_ACCENT_GREEN if net >= 0 else UiTheme.COL_ACCENT_RED))

	# Riwayat Laba Harian
	content.add_child(UiTheme.make_label("Riwayat Laba Harian", 19, UiTheme.COL_ACCENT_GOLD))
	if GameState.daily_history.is_empty():
		content.add_child(UiTheme.make_label("Belum ada hari yang selesai. Tutup warung di jam 21:00 atau lewat Menu.", 15, UiTheme.COL_WARM_SUB))
	else:
		for i in range(GameState.daily_history.size() - 1, -1, -1):
			var h: Dictionary = GameState.daily_history[i]
			var h_net := int(h.get("net_profit", 0))
			var h_card := PanelContainer.new()
			h_card.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.COL_BG_CARD, 10, UiTheme.COL_BORDER, 1, 12, 8))
			content.add_child(h_card)
			h_card.add_child(UiTheme.make_label(
				"Hari %d • Omzet %s • Laba Bersih %s • %d pembeli" % [
					int(h["day"]), UiTheme.format_rp(int(h["revenue"])), UiTheme.format_rp(h_net), int(h["served"])
				],
				15,
				UiTheme.COL_ACCENT_GREEN if h_net >= 0 else UiTheme.COL_ACCENT_RED
			))

	# Transaksi Terbaru
	content.add_child(UiTheme.make_label("Catatan Transaksi Terbaru", 19, UiTheme.COL_ACCENT_GOLD))
	for tx in GameState.recent_transactions:
		var amt := int(tx["amount"])
		var tx_lbl := UiTheme.make_label(
			"[%s] %s  →  %s" % [str(tx["time"]), str(tx["label"]), UiTheme.format_rp(amt)],
			15,
			UiTheme.COL_ACCENT_GREEN if amt >= 0 else Color("#EF9A9A")
		)
		content.add_child(tx_lbl)

# =========================================================
# 4. MODAL UPGRADE WARUNG & KOPI ENERGI
# =========================================================
func _open_upgrade_modal() -> void:
	var content := _create_modal_shell("⬆ Upgrade Fasilitas Warung")
	content.add_child(UiTheme.make_label("Saldo Kas: %s" % UiTheme.format_rp(GameState.cash), 17, UiTheme.COL_ACCENT_GOLD))

	# Kopi Penjaga
	var coffee_card := PanelContainer.new()
	coffee_card.add_theme_stylebox_override("panel", UiTheme.make_panel(Color("#3E2723"), 14, UiTheme.COL_ACCENT_ORANGE, 1, 14, 12))
	content.add_child(coffee_card)
	var crow := HBoxContainer.new()
	coffee_card.add_child(crow)
	var clbl := UiTheme.make_label("☕ Kopi Penjaga\nPulihkan +45% Energi", 17, Color.WHITE)
	clbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crow.add_child(clbl)
	var cbtn := Button.new()
	cbtn.text = "Beli Rp 10.000"
	cbtn.custom_minimum_size = Vector2(160, 48)
	UiTheme.style_button(cbtn, UiTheme.COL_ACCENT_ORANGE, Color.WHITE, 10, 15)
	cbtn.pressed.connect(func():
		if GameState.drink_coffee_boost():
			_open_upgrade_modal()
	)
	crow.add_child(cbtn)

	for uid in GameState.upgrades.keys():
		var u: Dictionary = GameState.upgrades[uid]
		var lv := int(u["level"])
		var max_lv := int(u["max_level"])
		var cost := GameState.get_upgrade_cost(uid)

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.COL_BG_CARD, 14, UiTheme.COL_BORDER, 1, 14, 12))
		content.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var iv := VBoxContainer.new()
		iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(iv)
		iv.add_child(UiTheme.make_label("%s %s (Lv.%d/%d)" % [str(u["icon"]), str(u["name"]), lv, max_lv], 19, Color.WHITE))
		iv.add_child(UiTheme.make_label(str(u["desc"]), 15, UiTheme.COL_WARM_SUB))

		var b := Button.new()
		b.custom_minimum_size = Vector2(150, 48)
		if lv >= max_lv:
			b.text = "MAKSIMAL"
			b.disabled = true
			UiTheme.style_button(b, Color("#394640"), UiTheme.COL_WARM_SUB, 10, 15)
		else:
			b.text = UiTheme.format_rp(cost)
			UiTheme.style_button(b, UiTheme.COL_ACCENT_GREEN, Color.WHITE, 10, 15)
			b.pressed.connect(func():
				if GameState.buy_upgrade(uid):
					_open_upgrade_modal()
			)
		row.add_child(b)

# =========================================================
# 5. MODAL MISI HARIAN & ULASAN PELANGGAN
# =========================================================
func _open_misi_modal() -> void:
	var content := _create_modal_shell("🎯 Misi Harian & Ulasan")
	content.add_child(UiTheme.make_label("Misi Hari ke-%d" % GameState.day, 19, UiTheme.COL_ACCENT_GOLD))

	for i in range(GameState.missions.size()):
		var m: Dictionary = GameState.missions[i]
		var prog := GameState.get_mission_progress(m)
		var target := int(m["target"])
		var done := prog >= target
		var claimed := bool(m.get("claimed", false))

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.COL_BG_CARD, 12, UiTheme.COL_ACCENT_GREEN if done else UiTheme.COL_BORDER, 1, 14, 10))
		content.add_child(card)

		var row := HBoxContainer.new()
		card.add_child(row)

		var iv := VBoxContainer.new()
		iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(iv)
		iv.add_child(UiTheme.make_label(str(m["title"]), 17, Color.WHITE))
		iv.add_child(UiTheme.make_label("Progres: %d / %d  •  Hadiah: %s" % [mini(prog, target), target, UiTheme.format_rp(int(m["reward"]))], 14, UiTheme.COL_WARM_SUB))

		var b := Button.new()
		b.custom_minimum_size = Vector2(126, 44)
		if claimed:
			b.text = "✓ Selesai"
			b.disabled = true
			UiTheme.style_button(b, Color("#394640"), UiTheme.COL_WARM_SUB, 10, 14)
		elif done:
			b.text = "Klaim!"
			UiTheme.style_button(b, UiTheme.COL_ACCENT_GOLD, Color("#1A1A1A"), 10, 16)
			b.pressed.connect(func():
				if GameState.claim_mission(i):
					_open_misi_modal()
			)
		else:
			b.text = "Proses"
			b.disabled = true
			UiTheme.style_button(b, Color("#394640"), UiTheme.COL_WARM_SUB, 10, 14)
		row.add_child(b)

	content.add_child(UiTheme.make_label("Ulasan Pelanggan (Rating ★ %.1f)" % GameState.rating, 19, UiTheme.COL_ACCENT_GOLD))
	for r in GameState.reviews:
		var rcard := PanelContainer.new()
		rcard.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.COL_BG_CARD, 10, UiTheme.COL_BORDER, 1, 12, 8))
		content.add_child(rcard)
		var rv := VBoxContainer.new()
		rcard.add_child(rv)
		var stars := "★".repeat(int(r.get("stars", 5)))
		rv.add_child(UiTheme.make_label("%s  %s" % [str(r["author"]), stars], 16, UiTheme.COL_ACCENT_GOLD))
		var t_lbl := UiTheme.make_label(str(r["text"]), 15, UiTheme.COL_CREAM)
		t_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rv.add_child(t_lbl)

# =========================================================
# 6. REKAP AKHIR HARI (LABA HARIAN)
# =========================================================
func _trigger_end_day() -> void:
	if _day_ended:
		return
	_day_ended = true
	_paused = true
	_queue.clear()
	_active_auto_uid = -1
	_rebuild_queue_ui()

	var summary := GameState.end_current_day()
	_clear_modals()

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.06, 0.05, 0.86)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_layer.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(610, 0)
	card.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.COL_BG_PANEL, 20, UiTheme.COL_ACCENT_GOLD, 2, 24, 24))
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)

	v.add_child(UiTheme.make_label("🌙 Rekap Warung Hari ke-%d" % int(summary["day"]), 28, UiTheme.COL_ACCENT_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UiTheme.make_label("Pembeli Dilayani: %d  |  Terlewat: %d" % [int(summary["served"]), int(summary["missed"])], 18, UiTheme.COL_CREAM, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UiTheme.make_label("Omzet Penjualan: +%s" % UiTheme.format_rp(int(summary["revenue"])), 19, UiTheme.COL_ACCENT_GREEN))
	v.add_child(UiTheme.make_label("HPP Barang Terjual: -%s" % UiTheme.format_rp(int(summary["cogs"])), 17, UiTheme.COL_WARM_SUB))
	v.add_child(UiTheme.make_label("Belanja Kulakan: -%s" % UiTheme.format_rp(int(summary["restock"])), 17, UiTheme.COL_WARM_SUB))
	v.add_child(UiTheme.make_label("Sewa & Listrik Harian: -%s" % UiTheme.format_rp(int(summary["rent"])), 17, UiTheme.COL_WARM_SUB))

	var net := int(summary["net_profit"])
	v.add_child(UiTheme.make_label("Laba Bersih Hari Ini: %s" % UiTheme.format_rp(net), 24, UiTheme.COL_ACCENT_GREEN if net >= 0 else UiTheme.COL_ACCENT_RED))
	v.add_child(UiTheme.make_label("Saldo Kas Sekarang: %s  •  Rating ★ %.1f" % [UiTheme.format_rp(int(summary["cash_after"])), float(summary["rating"])], 18, Color.WHITE))

	var btn_next := Button.new()
	btn_next.text = "☀  Buka Warung Hari ke-%d" % (int(summary["day"]) + 1)
	btn_next.custom_minimum_size = Vector2(0, 60)
	UiTheme.style_button(btn_next, UiTheme.COL_ACCENT_GREEN, Color.WHITE, 14, 21)
	btn_next.pressed.connect(func():
		SoundManager.play_click()
		GameState.start_next_day()
		_clear_modals()
		_day_ended = false
		_paused = false
		_spawn_timer = 1.2
		_refresh_hud()
		_spawn_customer()
	)
	v.add_child(btn_next)
