extends Control

var _name_input: LineEdit
var _penjaga_buttons: Dictionary = {}
var _auto_status_lbl: Label
var _start_btn: Button
var _reset_confirm: bool = false
var _reset_btn: Button

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_refresh_ui()
	GameState.state_changed.connect(_refresh_ui)

func _exit_tree() -> void:
	if GameState.state_changed.is_connected(_refresh_ui):
		GameState.state_changed.disconnect(_refresh_ui)

func _build_ui() -> void:
	# Latar 3D Warung live sebagai background Menu Utama
	var svc := SubViewportContainer.new()
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	add_child(svc)

	var sv := SubViewport.new()
	sv.handle_input_locally = false
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(sv)

	var world := Warung3DWorld.new()
	sv.add_child(world)

	var tint := ColorRect.new()
	tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	tint.color = Color(0.06, 0.11, 0.09, 0.62)
	add_child(tint)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 42)
	margin.add_theme_constant_override("margin_right", 42)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 28)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 18)
	margin.add_child(root)

	# Header Banner
	var banner := PanelContainer.new()
	banner.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.75, 0.22, 0.05, 0.92), 18, UiTheme.COL_ACCENT_GOLD, 2, 24, 14))
	root.add_child(banner)

	var b_row := HBoxContainer.new()
	banner.add_child(b_row)
	var b_col := VBoxContainer.new()
	b_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_row.add_child(b_col)
	b_col.add_child(UiTheme.make_label("🏪 WAROENG SIMULATOR 3D", 32, Color.WHITE))
	b_col.add_child(UiTheme.make_label("Simulasi Warung Kelontong Indonesia • Kasir Uang Pas • Auto Melayani Pembeli", 16, Color("#FFE0B2")))

	# 2 Kolom Landscape
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 22)
	root.add_child(cols)

	# Kolom Kiri: Nama Warung + Pilih Penjaga
	var left_card := PanelContainer.new()
	left_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_card.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.11, 0.19, 0.15, 0.9), 18, UiTheme.COL_BORDER, 2, 20, 18))
	cols.add_child(left_card)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 12)
	left_card.add_child(lv)

	lv.add_child(UiTheme.make_label("Nama Warung Kamu", 18, UiTheme.COL_ACCENT_GOLD))
	_name_input = LineEdit.new()
	_name_input.text = GameState.warung_name
	_name_input.placeholder_text = "Contoh: Waroeng Berkah"
	_name_input.max_length = 24
	_name_input.custom_minimum_size = Vector2(0, 44)
	_name_input.add_theme_font_size_override("font_size", 19)
	_name_input.add_theme_stylebox_override("normal", UiTheme.make_panel(UiTheme.COL_BG_CARD, 10, UiTheme.COL_BORDER, 1, 14, 6))
	_name_input.text_changed.connect(func(new_text: String):
		var trimmed := new_text.strip_edges()
		if trimmed != "":
			GameState.warung_name = trimmed
	)
	lv.add_child(_name_input)

	lv.add_child(UiTheme.make_label("Pilih Penjaga Warung", 18, UiTheme.COL_ACCENT_GOLD))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	lv.add_child(grid)

	for pid in GameState.PENJAGA_LIST.keys():
		var info: Dictionary = GameState.PENJAGA_LIST[pid]
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.text = "%s\n%s\n(%s)" % [str(info["name"]), str(info["title"]), str(info["bonus_desc"])]
		btn.pressed.connect(_on_select_penjaga.bind(pid))
		grid.add_child(btn)
		_penjaga_buttons[pid] = btn

	# Kolom Kanan: Mulai, Auto Melayani Status, Pengaturan, Reset
	var right_card := PanelContainer.new()
	right_card.custom_minimum_size = Vector2(450, 0)
	right_card.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.11, 0.19, 0.15, 0.9), 18, UiTheme.COL_BORDER, 2, 22, 20))
	cols.add_child(right_card)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 14)
	right_card.add_child(rv)

	rv.add_child(UiTheme.make_label("Siap Buka Warung?", 22, UiTheme.COL_ACCENT_GOLD))

	var status_box := PanelContainer.new()
	status_box.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.COL_BG_CARD, 12, UiTheme.COL_BORDER, 1, 14, 12))
	rv.add_child(status_box)
	_auto_status_lbl = UiTheme.make_label("🤖 Auto Melayani Pembeli: OFF", 18, UiTheme.COL_CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	status_box.add_child(_auto_status_lbl)

	_start_btn = Button.new()
	_start_btn.custom_minimum_size = Vector2(0, 68)
	UiTheme.style_button(_start_btn, UiTheme.COL_ACCENT_GREEN, Color.WHITE, 14, 22)
	_start_btn.pressed.connect(_on_start_pressed)
	rv.add_child(_start_btn)

	var settings_btn := Button.new()
	settings_btn.text = "⚙  Menu & Pengaturan (Toggle Auto)"
	settings_btn.custom_minimum_size = Vector2(0, 56)
	UiTheme.style_button(settings_btn, UiTheme.COL_ACCENT_ORANGE, Color.WHITE, 12, 18)
	settings_btn.pressed.connect(_open_settings)
	rv.add_child(settings_btn)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(spacer)

	_reset_btn = Button.new()
	_reset_btn.text = "🔄 Mulai Ulang dari Hari 1"
	_reset_btn.custom_minimum_size = Vector2(0, 46)
	UiTheme.style_button(_reset_btn, Color("#4A2B2B"), UiTheme.COL_WARM_SUB, 12, 16)
	_reset_btn.pressed.connect(_on_reset_pressed)
	rv.add_child(_reset_btn)

func _refresh_ui() -> void:
	if _start_btn == null:
		return
	if GameState.has_save and (GameState.day > 1 or GameState.today_served > 0):
		_start_btn.text = "▶  Lanjutkan Hari %d (%s)" % [GameState.day, UiTheme.format_rp(GameState.cash)]
	else:
		_start_btn.text = "▶  Buka Warung Sekarang"

	if GameState.auto_serve_enabled:
		_auto_status_lbl.text = "🤖 Auto Melayani Pembeli: ON"
		_auto_status_lbl.add_theme_color_override("font_color", UiTheme.COL_ACCENT_GREEN)
	else:
		_auto_status_lbl.text = "🤖 Auto Melayani Pembeli: OFF"
		_auto_status_lbl.add_theme_color_override("font_color", UiTheme.COL_WARM_SUB)

	for pid in _penjaga_buttons.keys():
		var btn: Button = _penjaga_buttons[pid]
		if pid == GameState.penjaga_id:
			UiTheme.style_button(btn, Color("#2E6E52"), Color.WHITE, 12, 14)
		else:
			UiTheme.style_button(btn, UiTheme.COL_BG_CARD, UiTheme.COL_WARM_SUB, 12, 14)

func _on_select_penjaga(pid: String) -> void:
	SoundManager.play_click()
	GameState.penjaga_id = pid
	GameState.save_game()
	_refresh_ui()

func _on_start_pressed() -> void:
	SoundManager.play_click()
	var trimmed := _name_input.text.strip_edges()
	if trimmed != "":
		GameState.warung_name = trimmed
	GameState.save_game()
	get_tree().change_scene_to_file("res://scenes/warung.tscn")

func _open_settings() -> void:
	SoundManager.play_click()
	var overlay := SettingsOverlay.new()
	overlay.in_game_mode = false
	add_child(overlay)

func _on_reset_pressed() -> void:
	SoundManager.play_click()
	if not _reset_confirm:
		_reset_confirm = true
		_reset_btn.text = "⚠ Tekan lagi untuk hapus semua progres!"
		UiTheme.style_button(_reset_btn, UiTheme.COL_ACCENT_RED, Color.WHITE, 12, 16)
		return
	_reset_confirm = false
	GameState.reset_game()
	_name_input.text = GameState.warung_name
	_reset_btn.text = "🔄 Mulai Ulang dari Hari 1"
	UiTheme.style_button(_reset_btn, Color("#4A2B2B"), UiTheme.COL_WARM_SUB, 12, 16)
	_refresh_ui()
