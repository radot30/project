class_name SettingsOverlay
extends ColorRect

signal closed
signal request_end_day
signal request_main_menu

var in_game_mode: bool = false
var _auto_toggle: CheckButton
var _fast_toggle: CheckButton
var _sfx_toggle: CheckButton
var _status_badge: Label

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	color = Color(0.03, 0.06, 0.05, 0.78)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	_sync_controls()

func _build_ui() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(620, 0)
	card.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.COL_BG_PANEL, 20, UiTheme.COL_BORDER, 2, 24, 24))
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	card.add_child(vbox)

	# Header
	var header := HBoxContainer.new()
	vbox.add_child(header)
	var title := UiTheme.make_label("⚙  Menu & Pengaturan", 28, UiTheme.COL_ACCENT_GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var close_x := Button.new()
	close_x.text = "✕"
	close_x.custom_minimum_size = Vector2(48, 48)
	UiTheme.style_button(close_x, Color("#3B4D45"), UiTheme.COL_CREAM, 12, 20)
	close_x.pressed.connect(_on_close)
	header.add_child(close_x)

	# Feature Card: Auto Melayani Pembeli
	var auto_panel := PanelContainer.new()
	auto_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.COL_BG_CARD, 14, UiTheme.COL_ACCENT_GREEN, 2, 16, 14))
	vbox.add_child(auto_panel)

	var auto_box := VBoxContainer.new()
	auto_box.add_theme_constant_override("separation", 10)
	auto_panel.add_child(auto_box)

	var auto_row := HBoxContainer.new()
	auto_box.add_child(auto_row)

	var auto_title := UiTheme.make_label("🤖 Auto Melayani Pembeli", 22, UiTheme.COL_CREAM)
	auto_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	auto_row.add_child(auto_title)

	_status_badge = UiTheme.make_label("OFF", 18, UiTheme.COL_ACCENT_RED, HORIZONTAL_ALIGNMENT_CENTER)
	_status_badge.custom_minimum_size = Vector2(72, 0)
	auto_row.add_child(_status_badge)

	_auto_toggle = CheckButton.new()
	_auto_toggle.focus_mode = Control.FOCUS_NONE
	_auto_toggle.toggled.connect(_on_auto_toggled)
	auto_row.add_child(_auto_toggle)

	var auto_desc := UiTheme.make_label(
		"Saat ON, kasir otomatis melayani antrean pembeli dengan uang pas selama stok barang tersedia.",
		15,
		UiTheme.COL_WARM_SUB
	)
	auto_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	auto_box.add_child(auto_desc)

	var fast_row := HBoxContainer.new()
	auto_box.add_child(fast_row)
	var fast_lbl := UiTheme.make_label("⚡ Mode Auto Cepat", 18, UiTheme.COL_WARM_SUB)
	fast_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fast_row.add_child(fast_lbl)

	_fast_toggle = CheckButton.new()
	_fast_toggle.focus_mode = Control.FOCUS_NONE
	_fast_toggle.toggled.connect(_on_fast_toggled)
	fast_row.add_child(_fast_toggle)

	# Audio Card
	var sfx_panel := PanelContainer.new()
	sfx_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.COL_BG_CARD, 14, UiTheme.COL_BORDER, 1, 16, 12))
	vbox.add_child(sfx_panel)

	var sfx_row := HBoxContainer.new()
	sfx_panel.add_child(sfx_row)
	var sfx_lbl := UiTheme.make_label("🔊 Efek Suara (SFX)", 20, UiTheme.COL_CREAM)
	sfx_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sfx_row.add_child(sfx_lbl)

	_sfx_toggle = CheckButton.new()
	_sfx_toggle.focus_mode = Control.FOCUS_NONE
	_sfx_toggle.toggled.connect(_on_sfx_toggled)
	sfx_row.add_child(_sfx_toggle)

	# In-game actions
	if in_game_mode:
		var btn_save := Button.new()
		btn_save.text = "💾 Simpan Progres Sekarang"
		btn_save.custom_minimum_size = Vector2(0, 54)
		UiTheme.style_button(btn_save, Color("#2E6F5E"), Color.WHITE, 12, 19)
		btn_save.pressed.connect(func():
			SoundManager.play_click()
			GameState.save_game()
			GameState.notification_pushed.emit("Progres warung tersimpan!", false)
		)
		vbox.add_child(btn_save)

		var btn_end := Button.new()
		btn_end.text = "🌙 Tutup Warung & Rekap Laba Hari Ini"
		btn_end.custom_minimum_size = Vector2(0, 54)
		UiTheme.style_button(btn_end, UiTheme.COL_ACCENT_ORANGE, Color.WHITE, 12, 19)
		btn_end.pressed.connect(func():
			SoundManager.play_click()
			closed.emit()
			queue_free()
			request_end_day.emit()
		)
		vbox.add_child(btn_end)

		var btn_menu := Button.new()
		btn_menu.text = "🏠 Kembali ke Menu Utama"
		btn_menu.custom_minimum_size = Vector2(0, 52)
		UiTheme.style_button(btn_menu, Color("#4A3A3A"), UiTheme.COL_CREAM, 12, 18)
		btn_menu.pressed.connect(func():
			SoundManager.play_click()
			GameState.save_game()
			closed.emit()
			queue_free()
			request_main_menu.emit()
		)
		vbox.add_child(btn_menu)

	var btn_close := Button.new()
	btn_close.text = "Lanjut"
	btn_close.custom_minimum_size = Vector2(0, 56)
	UiTheme.style_button(btn_close, UiTheme.COL_ACCENT_GREEN, Color.WHITE, 14, 21)
	btn_close.pressed.connect(_on_close)
	vbox.add_child(btn_close)

func _sync_controls() -> void:
	_auto_toggle.set_pressed_no_signal(GameState.auto_serve_enabled)
	_fast_toggle.set_pressed_no_signal(GameState.auto_serve_fast)
	_fast_toggle.disabled = not GameState.auto_serve_enabled
	_sfx_toggle.set_pressed_no_signal(GameState.sfx_enabled)
	_update_badge()

func _update_badge() -> void:
	if GameState.auto_serve_enabled:
		_status_badge.text = "ON"
		_status_badge.add_theme_color_override("font_color", UiTheme.COL_ACCENT_GREEN)
	else:
		_status_badge.text = "OFF"
		_status_badge.add_theme_color_override("font_color", UiTheme.COL_ACCENT_RED)

func _on_auto_toggled(pressed: bool) -> void:
	SoundManager.play_click()
	GameState.set_auto_serve(pressed)
	_fast_toggle.disabled = not pressed
	_update_badge()

func _on_fast_toggled(pressed: bool) -> void:
	SoundManager.play_click()
	GameState.set_auto_serve_fast(pressed)

func _on_sfx_toggled(pressed: bool) -> void:
	GameState.set_sfx_enabled(pressed)
	if pressed:
		SoundManager.play_click()

func _on_close() -> void:
	SoundManager.play_click()
	closed.emit()
	queue_free()
