extends Control

const CUSTOMER_POOL := [
	{"name": "Nini Onah", "greet": "Wilujeng enjing! Beli ini ya, uang pas.", "color": "#8BC34A"},
	{"name": "Bu Ida", "greet": "Mau belanja nih, uangnya pas ya!", "color": "#EC407A"},
	{"name": "Abah Karta", "greet": "Pagi! Pesan yang ini ya, langsung pas.", "color": "#8D6E63"},
	{"name": "Kang Hasan", "greet": "Wilujeng enjing! Beli keperluan dapur ya.", "color": "#43A047"},
	{"name": "Nini Eha", "greet": "Mau masak nih, ada yang kurang...", "color": "#AB47BC"},
	{"name": "Bang Ojek", "greet": "Numpang jajan bentar sebelum narik!", "color": "#2E7D32"},
	{"name": "Anak Sekolah", "greet": "Beli jajan dong, ini uang pasnya.", "color": "#42A5F5"},
	{"name": "Mas Kantoran", "greet": "Halo, mau beli cepat ya, uang pas.", "color": "#5C6BC0"},
	{"name": "Kang Tukang", "greet": "Haus nih, beli ini ya!", "color": "#FB8C00"},
	{"name": "Mbak Kos", "greet": "Stok anak kos habis, beli ini ya!", "color": "#26A69A"},
]

# Antrean pembeli: {uid, name, greet, color, items: [{id, qty, filled}], patience, max_patience, auto_progress}
var _queue: Array = []
var _next_uid: int = 1
var _spawn_timer: float = 1.2
var _paused: bool = false
var _day_ended: bool = false
var _active_auto_uid: int = -1
var _low_stock_warned: bool = false
var _rain_event_done: bool = false
var _rain_trigger_hour: float = 11.2
var _sales_since_tip: int = 0

# 3D World & Asset Cache
var _world_3d: Warung3DWorld
var _icon_cache: Dictionary = {}
var _kresek_tex: Texture2D
var _kresek_rect: TextureRect
var _fx_layer: Control

# Referensi HUD
var _lbl_clock: Label
var _lbl_day_weather: Label
var _lbl_stars: Label
var _lbl_level: Label
var _lbl_cash: Label
var _lbl_profit: Label
var _energy_bar: ProgressBar
var _btn_auto_pill: Button

# Banner Notifikasi Grup Warga RT 05 (Hujan / Info)
var _rt_banner: PanelContainer
var _rt_banner_title: Label
var _rt_banner_body: Label
var _rt_banner_timer: float = 0.0

# Referensi Panel Produk Kiri & Kanan
var _stock_badges: Dictionary = {}
var _price_badges: Dictionary = {}
var _tile_buttons: Dictionary = {}

# Referensi Sticky Note Pesanan & Dialog Tengah
var _order_card: PanelContainer
var _order_title_lbl: Label
var _order_list_box: VBoxContainer
var _order_patience_bar: ProgressBar
var _order_auto_bar: ProgressBar
var _order_auto_lbl: Label
var _order_serve_btn: Button
var _order_reject_btn: Button
var _dialog_lbl: Label
var _queue_pill_lbl: Label

var _toast_panel: PanelContainer
var _toast_lbl: Label
var _toast_timer: float = 0.0
var _modal_layer: Control

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_rain_trigger_hour = randf_range(10.2, 13.8)
	_preload_icons()
	_build_ui()
	GameState.state_changed.connect(_refresh_all)
	GameState.auto_serve_changed.connect(_on_auto_serve_changed)
	GameState.notification_pushed.connect(_show_toast)
	GameState.sale_completed.connect(_on_sale_completed)
	_refresh_all()
	_spawn_customer()

func _exit_tree() -> void:
	if GameState.state_changed.is_connected(_refresh_all):
		GameState.state_changed.disconnect(_refresh_all)
	if GameState.auto_serve_changed.is_connected(_on_auto_serve_changed):
		GameState.auto_serve_changed.disconnect(_on_auto_serve_changed)
	if GameState.notification_pushed.is_connected(_show_toast):
		GameState.notification_pushed.disconnect(_show_toast)
	if GameState.sale_completed.is_connected(_on_sale_completed):
		GameState.sale_completed.disconnect(_on_sale_completed)

func _preload_icons() -> void:
	for pid in GameState.products.keys():
		var path: String = str(GameState.products[pid]["icon"])
		if ResourceLoader.exists(path):
			_icon_cache[pid] = load(path)
	if ResourceLoader.exists("res://assets/icons/kresek.svg"):
		_kresek_tex = load("res://assets/icons/kresek.svg")

func _build_ui() -> void:
	# 1. FULLSCREEN 3D ISOMETRIC WARUNG VIEWPORT
	var svc := SubViewportContainer.new()
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	add_child(svc)

	var sv := SubViewport.new()
	sv.handle_input_locally = false
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(sv)

	_world_3d = Warung3DWorld.new()
	sv.add_child(_world_3d)

	# 2. TOP HUD BAR
	var top_bar := PanelContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_bottom = 76
	top_bar.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.08, 0.06, 0.04, 0.72), 0, Color(0, 0, 0, 0), 0, 18, 8))
	add_child(top_bar)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 16)
	top_bar.add_child(top_row)

	var time_v := VBoxContainer.new()
	time_v.add_theme_constant_override("separation", 0)
	top_row.add_child(time_v)
	_lbl_clock = UiTheme.make_label("07.00", 30, Color.WHITE)
	time_v.add_child(_lbl_clock)
	_lbl_day_weather = UiTheme.make_label("HARI 1 • ☀ CERAH", 13, Color("#FFE0B2"))
	time_v.add_child(_lbl_day_weather)

	var rep_v := VBoxContainer.new()
	rep_v.add_theme_constant_override("separation", 2)
	top_row.add_child(rep_v)
	rep_v.add_child(UiTheme.make_label("REPUTASI WARUNG", 12, Color("#FFE0B2")))
	_lbl_stars = UiTheme.make_label("★★★★★ (4.7)", 18, UiTheme.COL_ACCENT_GOLD)
	rep_v.add_child(_lbl_stars)

	var en_v := VBoxContainer.new()
	en_v.custom_minimum_size = Vector2(128, 0)
	en_v.add_theme_constant_override("separation", 5)
	top_row.add_child(en_v)
	en_v.add_child(UiTheme.make_label("ENERGI", 12, Color("#FFE0B2")))
	_energy_bar = ProgressBar.new()
	_energy_bar.custom_minimum_size = Vector2(124, 16)
	_energy_bar.max_value = 100.0
	_energy_bar.value = 100.0
	_energy_bar.show_percentage = false
	_energy_bar.add_theme_stylebox_override("background", UiTheme.make_panel(Color(0.15, 0.12, 0.1, 0.85), 6, Color(0, 0, 0, 0), 0, 0, 0))
	_energy_bar.add_theme_stylebox_override("fill", UiTheme.make_panel(UiTheme.COL_ACCENT_GOLD, 6, Color(0, 0, 0, 0), 0, 0, 0))
	en_v.add_child(_energy_bar)

	var lv_panel := PanelContainer.new()
	lv_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.24, 0.17, 0.08, 0.88), 10, UiTheme.COL_ACCENT_GOLD, 1, 12, 4))
	top_row.add_child(lv_panel)
	_lbl_level = UiTheme.make_label("LV 1 • Waroeng Berkah", 15, UiTheme.COL_ACCENT_GOLD)
	lv_panel.add_child(_lbl_level)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(spacer)

	var cash_v := VBoxContainer.new()
	cash_v.add_theme_constant_override("separation", 0)
	top_row.add_child(cash_v)
	_lbl_cash = UiTheme.make_label("Rp 250.000", 28, Color("#76FF03"), HORIZONTAL_ALIGNMENT_RIGHT)
	cash_v.add_child(_lbl_cash)
	_lbl_profit = UiTheme.make_label("Laba Hari Ini: Rp 0", 13, Color("#C8E6C9"), HORIZONTAL_ALIGNMENT_RIGHT)
	cash_v.add_child(_lbl_profit)

	_btn_auto_pill = Button.new()
	_btn_auto_pill.custom_minimum_size = Vector2(128, 44)
	_btn_auto_pill.pressed.connect(_open_settings_menu)
	top_row.add_child(_btn_auto_pill)

	var btn_menu := Button.new()
	btn_menu.text = "☰"
	btn_menu.custom_minimum_size = Vector2(52, 44)
	UiTheme.style_button(btn_menu, Color(0.2, 0.28, 0.24, 0.92), Color.WHITE, 10, 22)
	btn_menu.pressed.connect(_open_settings_menu)
	top_row.add_child(btn_menu)

	# 3. PANEL KIRI TRANSLUCENT: DAPUR & RUMAH TANGGA
	var left_panel := _create_shelf_panel("DAPUR & RUMAH TANGGA", "dapur")
	left_panel.anchor_left = 0.0
	left_panel.anchor_right = 0.0
	left_panel.offset_left = 18
	left_panel.offset_top = 88
	left_panel.offset_right = 382
	left_panel.offset_bottom = 354
	add_child(left_panel)

	# 4. PANEL KANAN TRANSLUCENT: MINUMAN & CAMILAN
	var right_panel := _create_shelf_panel("MINUMAN & CAMILAN", "minuman")
	right_panel.anchor_left = 1.0
	right_panel.anchor_right = 1.0
	right_panel.offset_left = -382
	right_panel.offset_top = 88
	right_panel.offset_right = -18
	right_panel.offset_bottom = 354
	add_child(right_panel)

	# 5. STICKY NOTE PESANAN (TENGAH ATAS)
	_order_card = PanelContainer.new()
	_order_card.anchor_left = 0.5
	_order_card.anchor_right = 0.5
	_order_card.offset_left = -168
	_order_card.offset_top = 88
	_order_card.offset_right = 168
	_order_card.offset_bottom = 322
	_order_card.add_theme_stylebox_override("panel", UiTheme.make_panel(Color("#FFF59D"), 12, Color("#F9A825"), 2, 14, 10))
	add_child(_order_card)

	var ov := VBoxContainer.new()
	ov.add_theme_constant_override("separation", 6)
	_order_card.add_child(ov)

	var o_hdr := HBoxContainer.new()
	ov.add_child(o_hdr)
	_order_title_lbl = UiTheme.make_label("📌 PESANAN", 17, Color("#4E342E"))
	_order_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	o_hdr.add_child(_order_title_lbl)

	_queue_pill_lbl = UiTheme.make_label("Antre: 0/3", 13, Color("#BF360C"))
	o_hdr.add_child(_queue_pill_lbl)

	_order_list_box = VBoxContainer.new()
	_order_list_box.add_theme_constant_override("separation", 4)
	ov.add_child(_order_list_box)

	_order_patience_bar = ProgressBar.new()
	_order_patience_bar.custom_minimum_size = Vector2(0, 9)
	_order_patience_bar.show_percentage = false
	_order_patience_bar.add_theme_stylebox_override("background", UiTheme.make_panel(Color("#D7CCC8"), 4, Color(0, 0, 0, 0), 0, 0, 0))
	_order_patience_bar.add_theme_stylebox_override("fill", UiTheme.make_panel(Color("#EF6C00"), 4, Color(0, 0, 0, 0), 0, 0, 0))
	ov.add_child(_order_patience_bar)

	_order_auto_lbl = UiTheme.make_label("🤖 Auto Melayani aktif...", 13, Color("#1B5E20"))
	_order_auto_lbl.visible = false
	ov.add_child(_order_auto_lbl)

	_order_auto_bar = ProgressBar.new()
	_order_auto_bar.custom_minimum_size = Vector2(0, 9)
	_order_auto_bar.show_percentage = false
	_order_auto_bar.visible = false
	_order_auto_bar.add_theme_stylebox_override("background", UiTheme.make_panel(Color("#C8E6C9"), 4, Color(0, 0, 0, 0), 0, 0, 0))
	_order_auto_bar.add_theme_stylebox_override("fill", UiTheme.make_panel(Color("#2E7D32"), 4, Color(0, 0, 0, 0), 0, 0, 0))
	ov.add_child(_order_auto_bar)

	var o_btns := HBoxContainer.new()
	o_btns.add_theme_constant_override("separation", 6)
	ov.add_child(o_btns)

	_order_serve_btn = Button.new()
	_order_serve_btn.text = "✅ Layani Uang Pas"
	_order_serve_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_order_serve_btn.custom_minimum_size = Vector2(0, 36)
	UiTheme.style_button(_order_serve_btn, UiTheme.COL_ACCENT_GREEN, Color.WHITE, 10, 14)
	_order_serve_btn.pressed.connect(_on_serve_front_pressed)
	o_btns.add_child(_order_serve_btn)

	_order_reject_btn = Button.new()
	_order_reject_btn.text = "✕"
	_order_reject_btn.custom_minimum_size = Vector2(40, 36)
	UiTheme.style_button(_order_reject_btn, UiTheme.COL_ACCENT_RED, Color.WHITE, 10, 15)
	_order_reject_btn.pressed.connect(_on_reject_front_pressed)
	o_btns.add_child(_order_reject_btn)

	# 6. KANTONG KRESEK HITAM INTERAKTIF (TENGAH BAWAH SEPERTI DI VIDEO)
	_kresek_rect = TextureRect.new()
	_kresek_rect.texture = _kresek_tex
	_kresek_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_kresek_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_kresek_rect.anchor_left = 0.5
	_kresek_rect.anchor_right = 0.5
	_kresek_rect.anchor_top = 1.0
	_kresek_rect.anchor_bottom = 1.0
	_kresek_rect.offset_left = -64
	_kresek_rect.offset_right = 64
	_kresek_rect.offset_top = -196
	_kresek_rect.offset_bottom = -74
	_kresek_rect.pivot_offset = Vector2(64, 96)
	_kresek_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_kresek_rect)

	# 7. SUBTITLE DIALOG PELANGGAN
	var dialog_panel := PanelContainer.new()
	dialog_panel.anchor_left = 0.5
	dialog_panel.anchor_right = 0.5
	dialog_panel.anchor_top = 1.0
	dialog_panel.anchor_bottom = 1.0
	dialog_panel.offset_left = -290
	dialog_panel.offset_top = -246
	dialog_panel.offset_right = 290
	dialog_panel.offset_bottom = -202
	dialog_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dialog_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.06, 0.05, 0.04, 0.72), 12, Color(1, 1, 1, 0.16), 1, 14, 5))
	add_child(dialog_panel)
	_dialog_lbl = UiTheme.make_label("Menunggu pembeli datang ke warung...", 15, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	dialog_panel.add_child(_dialog_lbl)

	# 8. BOTTOM ACTION DOCK
	var dock := HBoxContainer.new()
	dock.anchor_left = 0.0
	dock.anchor_right = 1.0
	dock.anchor_top = 1.0
	dock.anchor_bottom = 1.0
	dock.offset_left = 22
	dock.offset_right = -22
	dock.offset_top = -68
	dock.offset_bottom = -10
	dock.add_theme_constant_override("separation", 12)
	add_child(dock)

	var tabs := [
		["🛒  KULAKAN", _open_kulakan_modal, Color("#2E7D32")],
		["📦  STOK & HARGA", _open_stok_modal, Color("#0277BD")],
		["📊  LABA HARIAN", _open_laba_modal, Color("#EF6C00")],
		["⬆  UPGRADE 3D", _open_upgrade_modal, Color("#6A1B9A")],
		["🎯  MISI & ULASAN", _open_misi_modal, Color("#00695C")],
	]
	for t in tabs:
		var b := Button.new()
		b.text = str(t[0])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 54)
		UiTheme.style_button(b, t[2], Color.WHITE, 14, 16)
		b.pressed.connect(func():
			SoundManager.play_click()
			t[1].call()
		)
		dock.add_child(b)

	# Layer animasi item terbang masuk kresek
	_fx_layer = Control.new()
	_fx_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fx_layer)

	# Banner Grup Warga RT 05 (WhatsApp-style notif saat hujan)
	_rt_banner = PanelContainer.new()
	_rt_banner.visible = false
	_rt_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rt_banner.anchor_left = 0.5
	_rt_banner.anchor_right = 0.5
	_rt_banner.offset_left = -290
	_rt_banner.offset_right = 290
	_rt_banner.offset_top = 12
	_rt_banner.offset_bottom = 78
	_rt_banner.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.08, 0.25, 0.16, 0.95), 14, Color("#66BB6A"), 2, 16, 8))
	add_child(_rt_banner)
	var rtv := VBoxContainer.new()
	rtv.add_theme_constant_override("separation", 2)
	_rt_banner.add_child(rtv)
	_rt_banner_title = UiTheme.make_label("💬 GRUP WARGA RT 05 - PAK RT", 14, Color("#A5D6A7"))
	rtv.add_child(_rt_banner_title)
	_rt_banner_body = UiTheme.make_label("Bapak-ibu, hujan turun cukup deras! Mie & Kopi makin dicari.", 14, Color.WHITE)
	rtv.add_child(_rt_banner_body)

	# Toast Notification
	_toast_panel = PanelContainer.new()
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.anchor_left = 0.5
	_toast_panel.anchor_right = 0.5
	_toast_panel.offset_left = -240
	_toast_panel.offset_right = 240
	_toast_panel.offset_top = 82
	_toast_panel.offset_bottom = 122
	_toast_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(Color("#1B5E20"), 12, UiTheme.COL_ACCENT_GOLD, 2, 16, 8))
	add_child(_toast_panel)
	_toast_lbl = UiTheme.make_label("", 15, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_toast_panel.add_child(_toast_lbl)

	# Modal Layer
	_modal_layer = Control.new()
	_modal_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_modal_layer)

func _create_shelf_panel(title: String, category: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.14, 0.1, 0.06, 0.72), 14, Color(0.85, 0.68, 0.42, 0.55), 1, 10, 8))

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)

	var hdr := PanelContainer.new()
	hdr.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.28, 0.2, 0.1, 0.9), 8, Color(0.95, 0.78, 0.35, 0.7), 1, 10, 3))
	hdr.add_child(UiTheme.make_label(title, 13, Color("#FFE082"), HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(hdr)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	v.add_child(grid)

	for pid in GameState.products.keys():
		var p: Dictionary = GameState.products[pid]
		if str(p["cat"]) != category:
			continue
		var tile := Button.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.size_flags_vertical = Control.SIZE_EXPAND_FILL
		tile.custom_minimum_size = Vector2(104, 100)
		UiTheme.style_button(tile, Color(0.2, 0.16, 0.12, 0.78), Color.WHITE, 10, 12)
		tile.pressed.connect(_on_product_tile_pressed.bind(pid))
		grid.add_child(tile)
		_tile_buttons[pid] = tile

		var tv := VBoxContainer.new()
		tv.set_anchors_preset(Control.PRESET_FULL_RECT)
		tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tv.alignment = BoxContainer.ALIGNMENT_CENTER
		tv.add_theme_constant_override("separation", 2)
		tile.add_child(tv)

		var tex := TextureRect.new()
		tex.custom_minimum_size = Vector2(50, 50)
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if _icon_cache.has(pid):
			tex.texture = _icon_cache[pid]
		tv.add_child(tex)

		var name_l := UiTheme.make_label(str(p["name"]), 12, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tv.add_child(name_l)

		var price_l := UiTheme.make_label(UiTheme.format_rp(int(p["sell"])), 11, Color("#FFD54F"), HORIZONTAL_ALIGNMENT_CENTER)
		price_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tv.add_child(price_l)
		_price_badges[pid] = price_l

		var sb := Label.new()
		sb.text = str(int(p["stock"]))
		sb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		sb.anchor_left = 1.0
		sb.anchor_right = 1.0
		sb.offset_left = -28
		sb.offset_top = 4
		sb.offset_right = -4
		sb.offset_bottom = 26
		sb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sb.add_theme_font_size_override("font_size", 12)
		sb.add_theme_color_override("font_color", Color.WHITE)
		sb.add_theme_stylebox_override("normal", UiTheme.make_panel(Color("#1B262C"), 11, Color.WHITE, 1, 2, 1))
		tile.add_child(sb)
		_stock_badges[pid] = sb

	return panel

func _animate_kresek_pack(pid: String) -> void:
	# Pantulan kresek hitam
	if _kresek_rect != null:
		var tw := create_tween()
		tw.tween_property(_kresek_rect, "scale", Vector2(1.18, 0.86), 0.08)
		tw.tween_property(_kresek_rect, "scale", Vector2(0.95, 1.08), 0.08)
		tw.tween_property(_kresek_rect, "scale", Vector2(1.0, 1.0), 0.09)

	# Ikon barang terbang dari rak menuju kresek
	if _icon_cache.has(pid) and _tile_buttons.has(pid) and _kresek_rect != null:
		var src_btn: Button = _tile_buttons[pid]
		var fly := TextureRect.new()
		fly.texture = _icon_cache[pid]
		fly.custom_minimum_size = Vector2(48, 48)
		fly.size = Vector2(48, 48)
		fly.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fly.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		fly.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fly.global_position = src_btn.global_position + src_btn.size * 0.3
		_fx_layer.add_child(fly)

		var dst := _kresek_rect.global_position + Vector2(36, 20)
		var ftw := create_tween()
		ftw.set_parallel(true)
		ftw.tween_property(fly, "global_position", dst, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		ftw.tween_property(fly, "scale", Vector2(0.45, 0.45), 0.24)
		ftw.chain().tween_callback(fly.queue_free)

func _trigger_rain_event() -> void:
	_rain_event_done = true
	if GameState.weather == "Hujan":
		return
	GameState.weather = "Hujan"
	_rt_banner_title.text = "💬 GRUP WARGA RT 05 - PAK RT"
	_rt_banner_body.text = "Bapak-ibu, hujan turun cukup deras! Mie Goreng & Kopi lebih dicari."
	_rt_banner.visible = true
	_rt_banner_timer = 5.5
	SoundManager.play_customer()
	_refresh_all()

func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_panel.visible = false

	if _rt_banner_timer > 0.0:
		_rt_banner_timer -= delta
		if _rt_banner_timer <= 0.0:
			_rt_banner.visible = false

	if _paused or _day_ended:
		return

	# Waktu warung berjalan (07.00 -> 21.00)
	GameState.current_hour += delta / 12.0
	if GameState.current_hour >= 21.0:
		GameState.current_hour = 21.0
		_trigger_end_day()
		return

	_lbl_clock.text = GameState.format_clock()

	# Event hujan dinamis + notifikasi Grup Warga RT 05
	if not _rain_event_done and GameState.current_hour >= _rain_trigger_hour:
		if randf() < 0.72:
			_trigger_rain_event()
		else:
			_rain_event_done = true

	# Spawn pembeli acak
	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		if _queue.size() < GameState.get_max_queue_size():
			_spawn_customer()
		_spawn_timer = GameState.get_spawn_interval() * randf_range(0.8, 1.2)

	# Update kesabaran antrean
	var left_indices: Array = []
	for i in range(_queue.size()):
		var c: Dictionary = _queue[i]
		c["patience"] = float(c["patience"]) - delta
		if float(c["patience"]) <= 0.0:
			left_indices.append(i)

	if not _queue.is_empty():
		_order_patience_bar.max_value = float(_queue[0]["max_patience"])
		_order_patience_bar.value = maxf(0.0, float(_queue[0]["patience"]))

	if left_indices.size() > 0:
		for idx in range(left_indices.size() - 1, -1, -1):
			var c_left: Dictionary = _queue[left_indices[idx]]
			var reason := "stok barang habis" if not GameState.has_stock_for_order(c_left["items"]) else "kelamaan menunggu"
			_queue.remove_at(left_indices[idx])
			GameState.record_missed_customer(str(c_left["name"]), reason)
			_show_toast("%s pergi (%s)!" % [str(c_left["name"]), reason], true)
		_sync_queue_views()
		return

	# FITUR AUTO MELAYANI PEMBELI (ON/OFF di Menu)
	if GameState.auto_serve_enabled and not _queue.is_empty():
		_process_auto_serve(delta)

func _process_auto_serve(delta: float) -> void:
	var target_idx := -1
	for i in range(_queue.size()):
		if GameState.has_stock_for_order(_queue[i]["items"]):
			target_idx = i
			break

	if target_idx == -1:
		_active_auto_uid = -1
		_order_auto_lbl.visible = true
		_order_auto_lbl.text = "🤖 Auto menunggu: stok pesanan habis!"
		_order_auto_bar.visible = false
		if not _low_stock_warned:
			_low_stock_warned = true
			_show_toast("Stok pesanan habis — buka Kulakan!", true)
		return

	_low_stock_warned = false
	var c: Dictionary = _queue[target_idx]
	var uid: int = int(c["uid"])
	if _active_auto_uid != uid:
		_active_auto_uid = uid
		c["auto_progress"] = 0.0
		_rebuild_order_card()

	var duration := GameState.get_auto_serve_duration()
	c["auto_progress"] = float(c.get("auto_progress", 0.0)) + delta
	if target_idx == 0:
		_order_auto_lbl.visible = true
		_order_auto_lbl.text = "🤖 Auto Melayani Pembeli (uang pas)..."
		_order_auto_bar.visible = true
		_order_auto_bar.max_value = duration
		_order_auto_bar.value = minf(duration, float(c["auto_progress"]))

	if float(c["auto_progress"]) >= duration:
		_active_auto_uid = -1
		for entry in c["items"]:
			_animate_kresek_pack(str(entry["id"]))
		_serve_customer_by_uid(uid, true)

func _spawn_customer() -> void:
	var profile: Dictionary = CUSTOMER_POOL[randi() % CUSTOMER_POOL.size()]
	var product_keys := GameState.products.keys()
	var item_count := randi_range(1, 3)
	var chosen_ids: Array = []
	var order_items: Array = []

	for idx in range(item_count):
		var pid := ""
		# Saat hujan, Mie Goreng & Kopi Sachet jauh lebih dicari!
		if idx == 0 and GameState.weather == "Hujan" and randf() < 0.65:
			pid = "indomie" if randf() < 0.55 else "kopi"
		else:
			pid = str(product_keys[randi() % product_keys.size()])
		if pid in chosen_ids:
			continue
		chosen_ids.append(pid)
		order_items.append({"id": pid, "qty": randi_range(1, 2), "filled": 0})

	var max_p := randf_range(26.0, 36.0) * GameState.get_patience_multiplier()
	_queue.append({
		"uid": _next_uid,
		"name": str(profile["name"]),
		"greet": str(profile["greet"]),
		"color": str(profile["color"]),
		"items": order_items,
		"patience": max_p,
		"max_patience": max_p,
		"auto_progress": 0.0,
	})
	_next_uid += 1
	SoundManager.play_customer()
	_sync_queue_views()

func _on_product_tile_pressed(pid: String) -> void:
	if _queue.is_empty():
		SoundManager.play_click()
		return
	var front: Dictionary = _queue[0]
	var matched := false
	for entry in front["items"]:
		if str(entry["id"]) == pid and int(entry["filled"]) < int(entry["qty"]):
			if int(GameState.products[pid]["stock"]) <= int(entry["filled"]):
				SoundManager.play_error()
				_show_toast("Stok %s tidak cukup! Buka Kulakan." % str(GameState.products[pid]["name"]), true)
				return
			entry["filled"] = int(entry["filled"]) + 1
			matched = true
			SoundManager.play_click()
			_animate_kresek_pack(pid)
			break

	if not matched:
		SoundManager.play_error()
		_show_toast("Pembeli tidak memesan %s!" % str(GameState.products[pid]["name"]), true)
		return

	var all_done := true
	for entry in front["items"]:
		if int(entry["filled"]) < int(entry["qty"]):
			all_done = false
			break

	if all_done:
		_serve_customer_by_uid(int(front["uid"]), false)
	else:
		_rebuild_order_card()
		_refresh_shelf_tiles()

func _on_serve_front_pressed() -> void:
	if _queue.is_empty():
		return
	var front: Dictionary = _queue[0]
	if GameState.has_stock_for_order(front["items"]):
		for entry in front["items"]:
			_animate_kresek_pack(str(entry["id"]))
		_serve_customer_by_uid(int(front["uid"]), false)
	else:
		SoundManager.play_click()
		_open_kulakan_modal()

func _on_reject_front_pressed() -> void:
	if _queue.is_empty():
		return
	var front: Dictionary = _queue[0]
	_queue.remove_at(0)
	GameState.record_missed_customer(str(front["name"]), "pesanan ditolak")
	_sync_queue_views()

func _serve_customer_by_uid(uid: int, is_auto: bool) -> void:
	for i in range(_queue.size()):
		if int(_queue[i]["uid"]) == uid:
			var c: Dictionary = _queue[i]
			var cname: String = str(c["name"])
			var item_cnt: int = c["items"].size()
			if GameState.process_sale(cname, c["items"], is_auto):
				_queue.remove_at(i)
				_sync_queue_views()
				_sales_since_tip += 1
				# Popup Bonus Tip Pelanggan saat bermain manual
				if not is_auto and item_cnt >= 2 and _sales_since_tip >= 3 and randf() < 0.65:
					_sales_since_tip = 0
					_open_tip_popup(cname)
			return

func _open_tip_popup(customer_name: String) -> void:
	_paused = true
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.05, 0.04, 0.72)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_layer.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(560, 0)
	card.add_theme_stylebox_override("panel", UiTheme.make_panel(Color("#1A1A1A"), 18, UiTheme.COL_ACCENT_GOLD, 2, 24, 20))
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	card.add_child(v)

	v.add_child(UiTheme.make_label("%s MAU KASIH TIP!" % customer_name.to_upper(), 23, UiTheme.COL_ACCENT_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var msg := UiTheme.make_label(
		"\"Belanjaan saya banyak nih. Tolong dibungkus yang rapi ya, yang berat di bawah. Nanti ada tip sampai Rp 5.000!\"",
		17,
		Color.WHITE,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(msg)

	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 14)
	v.add_child(btns)

	var b_skip := Button.new()
	b_skip.text = "Nanti saja"
	b_skip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_skip.custom_minimum_size = Vector2(0, 48)
	UiTheme.style_button(b_skip, Color("#37474F"), Color.WHITE, 12, 17)
	b_skip.pressed.connect(func():
		SoundManager.play_click()
		dim.queue_free()
		_paused = false
	)
	btns.add_child(b_skip)

	var b_pack := Button.new()
	b_pack.text = "🛍 Bungkus Rapi! (+Tip)"
	b_pack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_pack.custom_minimum_size = Vector2(0, 48)
	UiTheme.style_button(b_pack, UiTheme.COL_ACCENT_GOLD, Color("#1A1A1A"), 12, 17)
	b_pack.pressed.connect(func():
		var tip := randi_range(3, 5) * 1000
		GameState.cash += tip
		GameState.today_revenue += tip
		GameState.save_game()
		SoundManager.play_cash()
		if _world_3d != null:
			_world_3d.trigger_sale_fx(tip)
		_show_toast("Tip dari %s: +%s!" % [customer_name, UiTheme.format_rp(tip)], false)
		dim.queue_free()
		_paused = false
		_refresh_all()
	)
	btns.add_child(b_pack)

func _sync_queue_views() -> void:
	if _world_3d != null:
		_world_3d.sync_customers(_queue)
	_rebuild_order_card()
	_refresh_shelf_tiles()

func _rebuild_order_card() -> void:
	for child in _order_list_box.get_children():
		child.queue_free()

	_queue_pill_lbl.text = "Antre: %d/%d" % [_queue.size(), GameState.get_max_queue_size()]

	if _queue.is_empty():
		_order_title_lbl.text = "📌 PESANAN"
		_order_list_box.add_child(UiTheme.make_label("Menunggu pembeli...", 15, Color("#6D4C41"), HORIZONTAL_ALIGNMENT_CENTER))
		_order_patience_bar.value = 0
		_order_auto_lbl.visible = false
		_order_auto_bar.visible = false
		_order_serve_btn.disabled = true
		_order_serve_btn.text = "Menunggu Pembeli..."
		_order_reject_btn.disabled = true
		_dialog_lbl.text = "Menunggu pembeli datang ke %s..." % GameState.warung_name
		return

	var front: Dictionary = _queue[0]
	var has_stock := GameState.has_stock_for_order(front["items"])
	var total := GameState.get_order_total(front["items"])

	_order_title_lbl.text = "📌 PESANAN (%s)" % str(front["name"])
	_dialog_lbl.text = "%s: \"%s\"" % [str(front["name"]), str(front["greet"])]

	for entry in front["items"]:
		var pid: String = str(entry["id"])
		var qty: int = int(entry["qty"])
		var filled: int = int(entry["filled"])
		var p: Dictionary = GameState.products[pid]
		var enough := int(p["stock"]) >= qty

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		_order_list_box.add_child(row)

		var icon_r := TextureRect.new()
		icon_r.custom_minimum_size = Vector2(24, 24)
		icon_r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if _icon_cache.has(pid):
			icon_r.texture = _icon_cache[pid]
		row.add_child(icon_r)

		var name_l := UiTheme.make_label(str(p["name"]), 15, Color("#3E2723") if enough else Color("#C62828"))
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_l)

		var cnt_txt := "%d/%d" % [filled, qty] if enough else "HABIS!"
		row.add_child(UiTheme.make_label(cnt_txt, 15, Color("#2E7D32") if filled >= qty else Color("#C62828")))

	_order_serve_btn.disabled = false
	_order_reject_btn.disabled = false
	if has_stock:
		_order_serve_btn.text = "✅ Layani Pas (%s)" % UiTheme.format_rp(total)
		UiTheme.style_button(_order_serve_btn, UiTheme.COL_ACCENT_GREEN, Color.WHITE, 10, 14)
	else:
		_order_serve_btn.text = "🛒 Stok Habis → Kulakan"
		UiTheme.style_button(_order_serve_btn, UiTheme.COL_ACCENT_ORANGE, Color.WHITE, 10, 13)

	if not GameState.auto_serve_enabled:
		_order_auto_lbl.visible = false
		_order_auto_bar.visible = false

func _refresh_shelf_tiles() -> void:
	var wanted_ids := {}
	if not _queue.is_empty():
		for entry in _queue[0]["items"]:
			if int(entry["filled"]) < int(entry["qty"]):
				wanted_ids[str(entry["id"])] = true

	for pid in GameState.products.keys():
		var p: Dictionary = GameState.products[pid]
		var stock := int(p["stock"])
		if _stock_badges.has(pid):
			var sb: Label = _stock_badges[pid]
			sb.text = str(stock)
			var bcol := Color("#C62828") if stock <= 0 else (Color("#EF6C00") if stock <= 2 else Color("#1B262C"))
			sb.add_theme_stylebox_override("normal", UiTheme.make_panel(bcol, 11, Color.WHITE, 1, 2, 1))
		if _price_badges.has(pid):
			_price_badges[pid].text = UiTheme.format_rp(int(p["sell"]))
		if _tile_buttons.has(pid):
			var btn: Button = _tile_buttons[pid]
			if wanted_ids.has(pid):
				UiTheme.style_button(btn, Color(0.18, 0.44, 0.25, 0.94), Color.WHITE, 10, 12)
			else:
				UiTheme.style_button(btn, Color(0.2, 0.16, 0.12, 0.78), Color.WHITE, 10, 12)

func _refresh_all() -> void:
	if _lbl_cash == null:
		return
	_lbl_clock.text = GameState.format_clock()
	_lbl_day_weather.text = "HARI %d • %s %s" % [GameState.day, _weather_icon(), GameState.weather.to_upper()]
	var full_stars := clampi(int(round(GameState.rating)), 1, 5)
	_lbl_stars.text = "%s (%.1f)" % ["★".repeat(full_stars) + "☆".repeat(5 - full_stars), GameState.rating]
	_energy_bar.value = GameState.energy
	_lbl_level.text = "LV %d • %s" % [GameState.get_warung_level(), GameState.warung_name]
	_lbl_cash.text = UiTheme.format_rp(GameState.cash)
	var net := GameState.get_today_net_profit()
	_lbl_profit.text = "Laba Hari Ini: " + UiTheme.format_rp(net)
	_lbl_profit.add_theme_color_override("font_color", Color("#A5D6A7") if net >= 0 else Color("#FFCDD2"))

	if GameState.auto_serve_enabled:
		_btn_auto_pill.text = "🤖 AUTO: ON"
		UiTheme.style_button(_btn_auto_pill, UiTheme.COL_ACCENT_GREEN, Color.WHITE, 10, 14)
	else:
		_btn_auto_pill.text = "🤖 AUTO: OFF"
		UiTheme.style_button(_btn_auto_pill, Color(0.25, 0.28, 0.27, 0.9), UiTheme.COL_WARM_SUB, 10, 14)

	if _world_3d != null:
		_world_3d.refresh_visual_state()
	_refresh_shelf_tiles()
	_rebuild_order_card()

func _on_auto_serve_changed(_enabled: bool) -> void:
	_active_auto_uid = -1
	_low_stock_warned = false
	_refresh_all()

func _on_sale_completed(customer_name: String, total_price: int, is_auto: bool) -> void:
	if _world_3d != null:
		_world_3d.trigger_sale_fx(total_price)
	var prefix := "🤖 Auto: " if is_auto else "✅ "
	_show_toast("%s%s bayar pas %s" % [prefix, customer_name, UiTheme.format_rp(total_price)], false)

func _show_toast(msg: String, is_error: bool) -> void:
	_toast_lbl.text = msg
	var bg_col := Color("#8E2424") if is_error else Color("#1B5E20")
	_toast_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(bg_col, 12, UiTheme.COL_ACCENT_GOLD, 2, 16, 8))
	_toast_panel.visible = true
	_toast_timer = 2.5

func _weather_icon() -> String:
	match GameState.weather:
		"Hujan":
			return "🌧"
		"Mendung":
			return "⛅"
		_:
			return "☀"

# =========================================================
# MENU & PENGATURAN (TOGGLE AUTO MELAYANI PEMBELI)
# =========================================================
func _open_settings_menu() -> void:
	SoundManager.play_click()
	_clear_modals()
	_paused = true
	var overlay := SettingsOverlay.new()
	overlay.in_game_mode = true
	overlay.closed.connect(func():
		_paused = false
		_refresh_all()
	)
	overlay.request_end_day.connect(_trigger_end_day)
	overlay.request_main_menu.connect(func():
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	_modal_layer.add_child(overlay)

func _clear_modals() -> void:
	for child in _modal_layer.get_children():
		child.queue_free()

func _create_modal_shell(title_text: String) -> VBoxContainer:
	_clear_modals()
	_paused = true

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.06, 0.05, 0.78)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_layer.add_child(dim)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 140)
	margin.add_theme_constant_override("margin_right", 140)
	margin.add_theme_constant_override("margin_top", 38)
	margin.add_theme_constant_override("margin_bottom", 38)
	dim.add_child(margin)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.COL_BG_PANEL, 18, UiTheme.COL_BORDER, 2, 20, 16))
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
	btn_x.custom_minimum_size = Vector2(110, 42)
	UiTheme.style_button(btn_x, Color("#3B4D45"), Color.WHITE, 10, 16)
	btn_x.pressed.connect(func():
		SoundManager.play_click()
		_clear_modals()
		_paused = false
		_refresh_all()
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
# 1. KULAKAN GROSIR
# =========================================================
func _open_kulakan_modal() -> void:
	var content := _create_modal_shell("🛒 Belanja Kulakan Grosir")
	var max_s := GameState.get_max_stock_per_item()
	content.add_child(UiTheme.make_label("Saldo Kas: %s  •  Maks Stok/Barang: %d" % [UiTheme.format_rp(GameState.cash), max_s], 16, UiTheme.COL_WARM_SUB))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	content.add_child(grid)

	for pid in GameState.products.keys():
		var p: Dictionary = GameState.products[pid]
		var buy_p := GameState.get_buy_price(pid)
		var stock := int(p["stock"])

		var row_card := PanelContainer.new()
		row_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var b_col := UiTheme.COL_ACCENT_RED if stock <= 2 else UiTheme.COL_BORDER
		row_card.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.COL_BG_CARD, 12, b_col, 1, 12, 10))
		grid.add_child(row_card)

		var rv := VBoxContainer.new()
		rv.add_theme_constant_override("separation", 6)
		row_card.add_child(rv)

		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 8)
		rv.add_child(top)

		var ir := TextureRect.new()
		ir.custom_minimum_size = Vector2(32, 32)
		ir.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ir.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if _icon_cache.has(pid):
			ir.texture = _icon_cache[pid]
		top.add_child(ir)

		var name_l := UiTheme.make_label(str(p["name"]), 17, Color.WHITE)
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(name_l)
		top.add_child(UiTheme.make_label("Stok %d/%d" % [stock, max_s], 14, UiTheme.COL_ACCENT_RED if stock <= 2 else UiTheme.COL_ACCENT_GREEN))

		rv.add_child(UiTheme.make_label("Kulak: %s  |  Jual: %s" % [UiTheme.format_rp(buy_p), UiTheme.format_rp(int(p["sell"]))], 14, UiTheme.COL_WARM_SUB))

		var btns := HBoxContainer.new()
		btns.add_theme_constant_override("separation", 6)
		rv.add_child(btns)

		for qty in [5, 10]:
			var b := Button.new()
			b.text = "+%d (%s)" % [qty, UiTheme.format_rp(buy_p * qty)]
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.custom_minimum_size = Vector2(0, 36)
			UiTheme.style_button(b, UiTheme.COL_ACCENT_GREEN, Color.WHITE, 8, 12)
			b.pressed.connect(func():
				if GameState.buy_stock(pid, qty):
					_open_kulakan_modal()
			)
			btns.add_child(b)

		var fill_qty := max_s - stock
		var b_full := Button.new()
		b_full.text = "Penuh"
		b_full.disabled = fill_qty <= 0
		b_full.custom_minimum_size = Vector2(78, 36)
		UiTheme.style_button(b_full, UiTheme.COL_ACCENT_ORANGE, Color.WHITE, 8, 12)
		b_full.pressed.connect(func():
			if GameState.buy_stock(pid, fill_qty):
				_open_kulakan_modal()
		)
		btns.add_child(b_full)

# =========================================================
# 2. STOK & ATUR HARGA JUAL
# =========================================================
func _open_stok_modal() -> void:
	var content := _create_modal_shell("📦 Stok & Atur Harga Jual")
	content.add_child(UiTheme.make_label("Atur harga jual tiap barang. Harga terlalu mahal menurunkan reputasi warung.", 15, UiTheme.COL_WARM_SUB))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	content.add_child(grid)

	for pid in GameState.products.keys():
		var p: Dictionary = GameState.products[pid]
		var buy_p := int(p["buy"])
		var sell_p := int(p["sell"])
		var margin := sell_p - buy_p
		var status := "Pas"
		var status_col := UiTheme.COL_ACCENT_GREEN
		if sell_p > int(round(float(buy_p) * 1.45)):
			status = "Mahal"
			status_col = UiTheme.COL_ACCENT_RED
		elif margin <= 500:
			status = "Murah"
			status_col = UiTheme.COL_ACCENT_BLUE

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.COL_BG_CARD, 12, UiTheme.COL_BORDER, 1, 12, 8))
		grid.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		card.add_child(row)

		var iv := VBoxContainer.new()
		iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(iv)
		iv.add_child(UiTheme.make_label("%s (Stok: %d)" % [str(p["name"]), int(p["stock"])], 16, Color.WHITE))
		iv.add_child(UiTheme.make_label("%s (+%s • %s)" % [UiTheme.format_rp(sell_p), UiTheme.format_rp(margin), status], 13, status_col))

		var b_min := Button.new()
		b_min.text = "-500"
		b_min.custom_minimum_size = Vector2(64, 38)
		UiTheme.style_button(b_min, Color("#455A64"), Color.WHITE, 8, 13)
		b_min.pressed.connect(func():
			SoundManager.play_click()
			GameState.set_sell_price(pid, sell_p - 500)
			_open_stok_modal()
		)
		row.add_child(b_min)

		var b_plus := Button.new()
		b_plus.text = "+500"
		b_plus.custom_minimum_size = Vector2(64, 38)
		UiTheme.style_button(b_plus, UiTheme.COL_ACCENT_GREEN, Color.WHITE, 8, 13)
		b_plus.pressed.connect(func():
			SoundManager.play_click()
			GameState.set_sell_price(pid, sell_p + 500)
			_open_stok_modal()
		)
		row.add_child(b_plus)

# =========================================================
# 3. BUKU KAS & LABA HARIAN
# =========================================================
func _open_laba_modal() -> void:
	var content := _create_modal_shell("📊 Buku Kas & Laba Harian")

	var sum_card := PanelContainer.new()
	sum_card.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.COL_BG_CARD, 14, UiTheme.COL_ACCENT_GOLD, 1, 16, 12))
	content.add_child(sum_card)

	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 5)
	sum_card.add_child(sv)
	sv.add_child(UiTheme.make_label("Ringkasan Hari ke-%d" % GameState.day, 19, UiTheme.COL_ACCENT_GOLD))
	sv.add_child(UiTheme.make_label("Pembeli Dilayani: %d  •  Terlewat: %d" % [GameState.today_served, GameState.today_missed], 15, UiTheme.COL_CREAM))
	sv.add_child(UiTheme.make_label("Omzet Penjualan: +%s   |   HPP Barang: -%s" % [UiTheme.format_rp(GameState.today_revenue), UiTheme.format_rp(GameState.today_cogs)], 16, UiTheme.COL_ACCENT_GREEN))
	sv.add_child(UiTheme.make_label("Belanja Kulakan: -%s   |   Sewa & Listrik: -%s" % [UiTheme.format_rp(GameState.today_restock_cost), UiTheme.format_rp(GameState.daily_rent)], 15, UiTheme.COL_WARM_SUB))
	var net := GameState.get_today_net_profit()
	sv.add_child(UiTheme.make_label("Laba Bersih Hari Ini: %s" % UiTheme.format_rp(net), 20, UiTheme.COL_ACCENT_GREEN if net >= 0 else UiTheme.COL_ACCENT_RED))

	content.add_child(UiTheme.make_label("Riwayat Laba Harian", 18, UiTheme.COL_ACCENT_GOLD))
	if GameState.daily_history.is_empty():
		content.add_child(UiTheme.make_label("Belum ada hari yang selesai. Tutup warung di jam 21.00 atau lewat Menu ☰.", 14, UiTheme.COL_WARM_SUB))
	else:
		for i in range(GameState.daily_history.size() - 1, -1, -1):
			var h: Dictionary = GameState.daily_history[i]
			var h_net := int(h.get("net_profit", 0))
			content.add_child(UiTheme.make_label(
				"Hari %d • Omzet %s • Laba Bersih %s • %d pembeli" % [int(h["day"]), UiTheme.format_rp(int(h["revenue"])), UiTheme.format_rp(h_net), int(h["served"])],
				15,
				UiTheme.COL_ACCENT_GREEN if h_net >= 0 else UiTheme.COL_ACCENT_RED
			))

	content.add_child(UiTheme.make_label("Transaksi Terbaru", 18, UiTheme.COL_ACCENT_GOLD))
	for tx in GameState.recent_transactions:
		var amt := int(tx["amount"])
		content.add_child(UiTheme.make_label("[%s] %s → %s" % [str(tx["time"]), str(tx["label"]), UiTheme.format_rp(amt)], 14, UiTheme.COL_ACCENT_GREEN if amt >= 0 else Color("#EF9A9A")))

# =========================================================
# 4. UPGRADE WARUNG 3D
# =========================================================
func _open_upgrade_modal() -> void:
	var content := _create_modal_shell("⬆ Upgrade Fasilitas Warung 3D")
	content.add_child(UiTheme.make_label("Saldo Kas: %s (Upgrade langsung muncul di model 3D warung!)" % UiTheme.format_rp(GameState.cash), 16, UiTheme.COL_ACCENT_GOLD))

	var coffee_card := PanelContainer.new()
	coffee_card.add_theme_stylebox_override("panel", UiTheme.make_panel(Color("#3E2723"), 12, UiTheme.COL_ACCENT_ORANGE, 1, 14, 10))
	content.add_child(coffee_card)
	var crow := HBoxContainer.new()
	coffee_card.add_child(crow)
	var clbl := UiTheme.make_label("☕ Kopi Penjaga — Pulihkan +45% Energi", 16, Color.WHITE)
	clbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crow.add_child(clbl)
	var cbtn := Button.new()
	cbtn.text = "Beli Rp 10.000"
	cbtn.custom_minimum_size = Vector2(150, 42)
	UiTheme.style_button(cbtn, UiTheme.COL_ACCENT_ORANGE, Color.WHITE, 10, 14)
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
		card.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.COL_BG_CARD, 12, UiTheme.COL_BORDER, 1, 14, 10))
		content.add_child(card)
		var row := HBoxContainer.new()
		card.add_child(row)

		var iv := VBoxContainer.new()
		iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(iv)
		iv.add_child(UiTheme.make_label("%s %s (Lv.%d/%d)" % [str(u["icon"]), str(u["name"]), lv, max_lv], 17, Color.WHITE))
		iv.add_child(UiTheme.make_label(str(u["desc"]), 14, UiTheme.COL_WARM_SUB))

		var b := Button.new()
		b.custom_minimum_size = Vector2(146, 42)
		if lv >= max_lv:
			b.text = "MAKSIMAL"
			b.disabled = true
			UiTheme.style_button(b, Color("#394640"), UiTheme.COL_WARM_SUB, 10, 14)
		else:
			b.text = UiTheme.format_rp(cost)
			UiTheme.style_button(b, UiTheme.COL_ACCENT_GREEN, Color.WHITE, 10, 14)
			b.pressed.connect(func():
				if GameState.buy_upgrade(uid):
					_open_upgrade_modal()
			)
		row.add_child(b)

# =========================================================
# 5. MISI & ULASAN
# =========================================================
func _open_misi_modal() -> void:
	var content := _create_modal_shell("🎯 Misi Harian & Ulasan")
	content.add_child(UiTheme.make_label("Misi Hari ke-%d" % GameState.day, 18, UiTheme.COL_ACCENT_GOLD))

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
		iv.add_child(UiTheme.make_label(str(m["title"]), 16, Color.WHITE))
		iv.add_child(UiTheme.make_label("Progres: %d/%d • Hadiah: %s" % [mini(prog, target), target, UiTheme.format_rp(int(m["reward"]))], 14, UiTheme.COL_WARM_SUB))

		var b := Button.new()
		b.custom_minimum_size = Vector2(120, 40)
		if claimed:
			b.text = "✓ Selesai"
			b.disabled = true
			UiTheme.style_button(b, Color("#394640"), UiTheme.COL_WARM_SUB, 10, 14)
		elif done:
			b.text = "Klaim!"
			UiTheme.style_button(b, UiTheme.COL_ACCENT_GOLD, Color("#1A1A1A"), 10, 15)
			b.pressed.connect(func():
				if GameState.claim_mission(i):
					_open_misi_modal()
			)
		else:
			b.text = "Proses"
			b.disabled = true
			UiTheme.style_button(b, Color("#394640"), UiTheme.COL_WARM_SUB, 10, 14)
		row.add_child(b)

	content.add_child(UiTheme.make_label("Ulasan Pelanggan (Rating ★ %.1f)" % GameState.rating, 18, UiTheme.COL_ACCENT_GOLD))
	for r in GameState.reviews:
		var rcard := PanelContainer.new()
		rcard.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.COL_BG_CARD, 10, UiTheme.COL_BORDER, 1, 12, 8))
		content.add_child(rcard)
		var rv := VBoxContainer.new()
		rcard.add_child(rv)
		rv.add_child(UiTheme.make_label("%s  %s" % [str(r["author"]), "★".repeat(int(r.get("stars", 5)))], 15, UiTheme.COL_ACCENT_GOLD))
		rv.add_child(UiTheme.make_label(str(r["text"]), 14, UiTheme.COL_CREAM))

# =========================================================
# 6. REKAP AKHIR HARI
# =========================================================
func _trigger_end_day() -> void:
	if _day_ended:
		return
	_day_ended = true
	_paused = true
	_queue.clear()
	_active_auto_uid = -1
	_sync_queue_views()

	var summary := GameState.end_current_day()
	_clear_modals()

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.06, 0.05, 0.84)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_layer.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(640, 0)
	card.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.COL_BG_PANEL, 18, UiTheme.COL_ACCENT_GOLD, 2, 24, 20))
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)

	v.add_child(UiTheme.make_label("🌙 Rekap Warung Hari ke-%d" % int(summary["day"]), 26, UiTheme.COL_ACCENT_GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UiTheme.make_label("Pembeli Dilayani: %d  |  Terlewat: %d" % [int(summary["served"]), int(summary["missed"])], 17, UiTheme.COL_CREAM, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UiTheme.make_label("Omzet Penjualan: +%s   |   HPP: -%s" % [UiTheme.format_rp(int(summary["revenue"])), UiTheme.format_rp(int(summary["cogs"]))], 17, UiTheme.COL_ACCENT_GREEN))
	v.add_child(UiTheme.make_label("Belanja Kulakan: -%s   |   Sewa & Listrik: -%s" % [UiTheme.format_rp(int(summary["restock"])), UiTheme.format_rp(int(summary["rent"]))], 16, UiTheme.COL_WARM_SUB))
	var net := int(summary["net_profit"])
	v.add_child(UiTheme.make_label("Laba Bersih Hari Ini: %s" % UiTheme.format_rp(net), 22, UiTheme.COL_ACCENT_GREEN if net >= 0 else UiTheme.COL_ACCENT_RED))
	v.add_child(UiTheme.make_label("Saldo Kas: %s  •  Rating ★ %.1f" % [UiTheme.format_rp(int(summary["cash_after"])), float(summary["rating"])], 17, Color.WHITE))

	var btn_next := Button.new()
	btn_next.text = "☀  Buka Warung Hari ke-%d" % (int(summary["day"]) + 1)
	btn_next.custom_minimum_size = Vector2(0, 54)
	UiTheme.style_button(btn_next, UiTheme.COL_ACCENT_GREEN, Color.WHITE, 14, 20)
	btn_next.pressed.connect(func():
		SoundManager.play_click()
		GameState.start_next_day()
		_clear_modals()
		_day_ended = false
		_paused = false
		_rain_event_done = false
		_rain_trigger_hour = randf_range(10.2, 13.8)
		_spawn_timer = 1.2
		_refresh_all()
		_spawn_customer()
	)
	v.add_child(btn_next)
