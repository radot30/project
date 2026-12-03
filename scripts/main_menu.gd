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

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = UiTheme.COL_BG_DARK
	add_child(bg)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 36)
	margin.add_theme_constant_override("margin_bottom", 36)
	scroll.add_child(margin)

	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 18)
	margin.add_child(root)

	# Banner Header
	var banner := PanelContainer.new()
	banner.add_theme_stylebox_override("panel", UiTheme.make_panel(Color("#BF360C"), 22, UiTheme.COL_ACCENT_GOLD, 3, 22, 22))
	root.add_child(banner)

	var b_box := VBoxContainer.new()
	b_box.add_theme_constant_override("separation", 6)
	banner.add_child(b_box)
	b_box.add_child(UiTheme.make_label("🏪 WAROENG SIMULATOR", 34, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	b_box.add_child(UiTheme.make_label("Kelola warung kelontong, kulakan, laba harian & auto kasir!", 17, Color("#FFE0B2"), HORIZONTAL_ALIGNMENT_CENTER))

	# Nama Warung Card
	var name_card := PanelContainer.new()
	name_card.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.COL_BG_PANEL, 16, UiTheme.COL_BORDER, 1, 18, 16))
	root.add_child(name_card)

	var n_box := VBoxContainer.new()
	n_box.add_theme_constant_override("separation", 8)
	name_card.add_child(n_box)
	n_box.add_child(UiTheme.make_label("Nama Warung Kamu", 18, UiTheme.COL_ACCENT_GOLD))

	_name_input = LineEdit.new()
	_name_input.text = GameState.warung_name
	_name_input.placeholder_text = "Contoh: Waroeng Berkah"
	_name_input.max_length = 24
	_name_input.custom_minimum_size = Vector2(0, 48)
	_name_input.add_theme_font_size_override("font_size", 20)
	_name_input.add_theme_stylebox_override("normal", UiTheme.make_panel(UiTheme.COL_BG_CARD, 10, UiTheme.COL_BORDER, 1, 14, 8))
	_name_input.text_changed.connect(func(new_text: String):
		var trimmed := new_text.strip_edges()
		if trimmed != "":
			GameState.warung_name = trimmed
	)
	n_box.add_child(_name_input)

	# Pilih Penjaga Card
	var penjaga_card := PanelContainer.new()
	penjaga_card.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.COL_BG_PANEL, 16, UiTheme.COL_BORDER, 1, 18, 16))
	root.add_child(penjaga_card)

	var p_box := VBoxContainer.new()
	p_box.add_theme_constant_override("separation", 10)
	penjaga_card.add_child(p_box)
	p_box.add_child(UiTheme.make_label("Pilih Penjaga Warung", 18, UiTheme.COL_ACCENT_GOLD))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	p_box.add_child(grid)

	for pid in GameState.PENJAGA_LIST.keys():
		var info: Dictionary = GameState.PENJAGA_LIST[pid]
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 92)
		btn.text = "%s\n%s\n(%s)" % [str(info["name"]), str(info["title"]), str(info["bonus_desc"])]
		btn.pressed.connect(_on_select_penjaga.bind(pid))
		grid.add_child(btn)
		_penjaga_buttons[pid] = btn

	# Status Auto Melayani Pembeli
	var status_card := PanelContainer.new()
	status_card.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.COL_BG_PANEL, 16, UiTheme.COL_BORDER, 1, 18, 14))
	root.add_child(status_card)

	var s_row := HBoxContainer.new()
	status_card.add_child(s_row)
	_auto_status_lbl = UiTheme.make_label("🤖 Auto Melayani Pembeli: OFF", 19, UiTheme.COL_CREAM)
	_auto_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s_row.add_child(_auto_status_lbl)

	var quick_menu_btn := Button.new()
	quick_menu_btn.text = "⚙ Atur"
	quick_menu_btn.custom_minimum_size = Vector2(120, 44)
	UiTheme.style_button(quick_menu_btn, Color("#35564A"), UiTheme.COL_CREAM, 10, 17)
	quick_menu_btn.pressed.connect(_open_settings)
	s_row.add_child(quick_menu_btn)

	# CTA Mulai / Lanjutkan
	_start_btn = Button.new()
	_start_btn.custom_minimum_size = Vector2(0, 66)
	UiTheme.style_button(_start_btn, UiTheme.COL_ACCENT_GREEN, Color.WHITE, 16, 24)
	_start_btn.pressed.connect(_on_start_pressed)
	root.add_child(_start_btn)

	# Tombol Menu & Pengaturan
	var settings_btn := Button.new()
	settings_btn.text = "⚙  Menu & Pengaturan (Auto Melayani)"
	settings_btn.custom_minimum_size = Vector2(0, 56)
	UiTheme.style_button(settings_btn, UiTheme.COL_ACCENT_ORANGE, Color.WHITE, 14, 20)
	settings_btn.pressed.connect(_open_settings)
	root.add_child(settings_btn)

	# Tombol Reset
	_reset_btn = Button.new()
	_reset_btn.text = "🔄 Mulai Ulang dari Hari 1"
	_reset_btn.custom_minimum_size = Vector2(0, 48)
	UiTheme.style_button(_reset_btn, Color("#3D2B2B"), UiTheme.COL_WARM_SUB, 12, 17)
	_reset_btn.pressed.connect(_on_reset_pressed)
	root.add_child(_reset_btn)

	var foot := UiTheme.make_label("Sistem Kasir Uang Pas • Tanpa Kembalian • Godot 4.3", 14, UiTheme.COL_WARM_SUB, HORIZONTAL_ALIGNMENT_CENTER)
	root.add_child(foot)

func _refresh_ui() -> void:
	if _start_btn == null:
		return
	if GameState.has_save and (GameState.day > 1 or GameState.today_served > 0):
		_start_btn.text = "▶  Lanjutkan Warung (Hari %d • %s)" % [GameState.day, UiTheme.format_rp(GameState.cash)]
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
		_reset_btn.text = "⚠ Tekan sekali lagi untuk hapus semua progres!"
		UiTheme.style_button(_reset_btn, UiTheme.COL_ACCENT_RED, Color.WHITE, 12, 17)
		return
	_reset_confirm = false
	GameState.reset_game()
	_name_input.text = GameState.warung_name
	_reset_btn.text = "🔄 Mulai Ulang dari Hari 1"
	UiTheme.style_button(_reset_btn, Color("#3D2B2B"), UiTheme.COL_WARM_SUB, 12, 17)
	_refresh_ui()
