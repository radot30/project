class_name Warung3DWorld
extends Node3D

var _sun: DirectionalLight3D
var _warung_lamp: OmniLight3D
var _world_env: WorldEnvironment
var _road_mat: StandardMaterial3D
var _sign_label: Label3D
var _keeper_node: Node3D
var _keeper_arm_r: Node3D
var _fan_blades: Node3D
var _qris_node: Node3D
var _neon_node: MeshInstance3D
var _canopy_node: Node3D
var _auto_beacon: MeshInstance3D
var _rain_nodes: Array = []
var _customers_3d: Dictionary = {} # uid -> {node, target, leaving, phase, umbrella, leg_l, leg_r}
var _floating_labels: Array = [] # {node, life}
var _anim_t: float = 0.0
var _keeper_wave_timer: float = 0.0

const QUEUE_SPOTS := [
	Vector3(0.15, 0.0, 2.15),
	Vector3(-0.7, 0.0, 2.75),
	Vector3(-1.55, 0.0, 3.35),
	Vector3(-2.4, 0.0, 3.9),
	Vector3(-3.2, 0.0, 4.4),
]

func _ready() -> void:
	_setup_camera_and_lighting()
	_build_environment()
	_build_warung_building()
	_build_keeper()
	_build_upgrades_3d()
	_build_rain_pool()
	refresh_visual_state()

func _setup_camera_and_lighting() -> void:
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = 33.0
	cam.position = Vector3(-5.6, 7.2, 9.2)
	add_child(cam)
	cam.look_at(Vector3(0.35, 1.05, 0.75), Vector3.UP)

	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.light_energy = 1.4
	_sun.light_color = Color("#FFF3DC")
	_sun.rotation_degrees = Vector3(-46, -34, 0)
	add_child(_sun)

	_warung_lamp = OmniLight3D.new()
	_warung_lamp.position = Vector3(0.45, 2.75, 0.65)
	_warung_lamp.light_color = Color("#FFD180")
	_warung_lamp.light_energy = 1.35
	_warung_lamp.omni_range = 9.0
	add_child(_warung_lamp)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#82BCDE")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#FFE8C8")
	env.ambient_light_energy = 0.74
	_world_env = WorldEnvironment.new()
	_world_env.environment = env
	add_child(_world_env)

func _mat(col: Color, rough: float = 0.78, metal: float = 0.0, alpha: float = 1.0, emission: Color = Color(0, 0, 0, 0)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color.a = alpha
	if emission.a > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = 1.5
	return m

func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = sz
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

func _add_cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = r_top
	mesh.bottom_radius = r_bot
	mesh.height = h
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

func _add_sphere(parent: Node3D, r: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = r
	mesh.height = r * 2.0
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func _build_environment() -> void:
	# Tanah rumput & pelataran kampung
	_add_box(self, Vector3(38, 0.2, 32), Vector3(0, -0.1, 2), _mat(Color("#5C8D3E")))
	# Trotoar keramik hangat di depan warung
	_add_box(self, Vector3(15.5, 0.14, 6.4), Vector3(0.4, 0.07, 1.35), _mat(Color("#E8D6BA"), 0.84))
	# Garis ubin halus di trotoar
	var tile_line_mat := _mat(Color("#C9B496"))
	for ix in range(-6, 8):
		_add_box(self, Vector3(0.03, 0.01, 6.3), Vector3(float(ix) * 1.05, 0.145, 1.35), tile_line_mat)

	# Jalan aspal (mengkilap saat hujan)
	_road_mat = _mat(Color("#363B42"), 0.9)
	_add_box(self, Vector3(38, 0.1, 6.8), Vector3(0, 0.02, 7.8), _road_mat)

	# Kanstin trotoar hitam-putih khas Indonesia
	var mat_w := _mat(Color("#F5F5F5"))
	var mat_b := _mat(Color("#202428"))
	for i in range(-11, 13):
		var col_m := mat_w if i % 2 == 0 else mat_b
		_add_box(self, Vector3(0.96, 0.24, 0.36), Vector3(float(i) * 1.0, 0.12, 4.55), col_m)

	# Zebra cross
	for i in range(4):
		_add_box(self, Vector3(0.48, 0.04, 2.3), Vector3(-2.7 + float(i) * 0.98, 0.08, 6.25), mat_w)

	# Masjid di sebelah kanan (kubah hijau, jendela lengkung, pagar putih)
	var mosque_wall := _mat(Color("#F5F2EB"))
	var mosque_green := _mat(Color("#2E8B57"), 0.38, 0.12)
	var gold_mat := _mat(Color("#FBC02D"), 0.25, 0.65)
	_add_box(self, Vector3(6.8, 1.35, 0.28), Vector3(7.6, 0.68, 2.25), mosque_wall)
	_add_box(self, Vector3(0.4, 1.6, 0.4), Vector3(4.3, 0.8, 2.25), mosque_wall)
	_add_box(self, Vector3(4.6, 3.8, 4.6), Vector3(7.6, 1.9, -1.6), mosque_wall)
	_add_box(self, Vector3(4.8, 0.24, 4.8), Vector3(7.6, 3.85, -1.6), mosque_green)
	_add_sphere(self, 2.05, Vector3(7.6, 4.0, -1.6), mosque_green)
	_add_cyl(self, 0.05, 0.1, 0.9, Vector3(7.6, 6.25, -1.6), gold_mat)
	# Jendela masjid
	_add_box(self, Vector3(0.12, 1.1, 0.7), Vector3(5.28, 2.1, -1.6), _mat(Color("#1B5E20")))

	# Pagar besi hitam di kiri + pot bunga & pepohonan tropis
	_add_box(self, Vector3(5.2, 0.12, 0.14), Vector3(-6.8, 1.25, 1.25), _mat(Color("#21262B")))
	_add_box(self, Vector3(5.2, 0.12, 0.14), Vector3(-6.8, 0.35, 1.25), _mat(Color("#21262B")))
	for bar in range(10):
		_add_box(self, Vector3(0.08, 1.35, 0.08), Vector3(-9.1 + float(bar) * 0.52, 0.72, 1.25), _mat(Color("#21262B")))

	# Pohon & semak berlapis
	var tree_spots := [Vector3(-5.0, 0.0, -2.2), Vector3(-5.8, 0.0, 2.6), Vector3(5.0, 0.0, 3.1), Vector3(6.1, 0.0, 3.4)]
	for tp in tree_spots:
		_add_cyl(self, 0.16, 0.22, 1.4, tp + Vector3(0, 0.7, 0), _mat(Color("#5D4037")))
		_add_sphere(self, 0.95, tp + Vector3(0, 1.8, 0), _mat(Color("#388E3C")))
		_add_sphere(self, 0.68, tp + Vector3(0.45, 2.1, 0.25), _mat(Color("#66BB6A")))
		_add_sphere(self, 0.6, tp + Vector3(-0.4, 1.95, -0.2), _mat(Color("#43A047")))

func _build_warung_building() -> void:
	var w_root := Node3D.new()
	add_child(w_root)

	# Lantai teras warung
	_add_box(w_root, Vector3(8.0, 0.24, 5.4), Vector3(0.4, 0.12, -0.35), _mat(Color("#D4B490")))

	# Dinding kayu & anyaman bambu hangat
	var bamboo_mat := _mat(Color("#C98A4B"), 0.85)
	var wood_dark := _mat(Color("#5A371A"), 0.8)
	_add_box(w_root, Vector3(7.6, 3.2, 0.26), Vector3(0.4, 1.72, -2.75), bamboo_mat)
	_add_box(w_root, Vector3(0.26, 3.2, 4.8), Vector3(-3.3, 1.72, -0.45), bamboo_mat)
	_add_box(w_root, Vector3(0.26, 3.2, 4.8), Vector3(4.1, 1.72, -0.45), bamboo_mat)

	# Tiang kayu & kusen depan
	_add_box(w_root, Vector3(0.22, 3.2, 0.22), Vector3(-3.2, 1.72, 1.95), wood_dark)
	_add_box(w_root, Vector3(0.22, 3.2, 0.22), Vector3(4.0, 1.72, 1.95), wood_dark)
	_add_box(w_root, Vector3(7.4, 0.2, 0.2), Vector3(0.4, 3.05, 1.95), wood_dark)

	# Atap Genteng Terracotta miring dengan deretan rusuk genteng realistis
	var roof_base := _mat(Color("#B84A24"), 0.68)
	var roof_rib := _mat(Color("#943415"), 0.72)
	var roof_trim := _mat(Color("#4E2C15"), 0.8)
	_add_box(w_root, Vector3(8.9, 0.22, 6.4), Vector3(0.4, 3.72, -0.15), roof_base, Vector3(17, 0, 0))
	for r in range(-6, 7):
		_add_box(w_root, Vector3(0.14, 0.14, 6.4), Vector3(0.4 + float(r) * 0.68, 3.82, -0.15), roof_rib, Vector3(17, 0, 0))
	# Lisplang kayu depan
	_add_box(w_root, Vector3(8.95, 0.22, 0.12), Vector3(0.4, 2.86, 2.86), roof_trim)

	# Rencengan sachet gantung di bawah atap (ciri khas warung kelontong!)
	var sachet_cols := [Color("#FFCA28"), Color("#EF5350"), Color("#42A5F5"), Color("#66BB6A")]
	for s in range(4):
		for row in range(3):
			_add_box(w_root, Vector3(0.22, 0.24, 0.06), Vector3(-1.35 + float(s) * 0.34, 2.75 - float(row) * 0.28, 1.85), _mat(sachet_cols[(s + row) % sachet_cols.size()]))

	# Papan nama WARUNG merah-putih dengan Label3D nama warung dinamis
	_add_box(w_root, Vector3(0.14, 1.05, 2.1), Vector3(-3.46, 2.25, 0.65), _mat(Color("#C62828")))
	_sign_label = Label3D.new()
	_sign_label.text = GameState.warung_name.to_upper()
	_sign_label.font_size = 56
	_sign_label.modulate = Color("#FFF8E1")
	_sign_label.outline_size = 8
	_sign_label.position = Vector3(-3.55, 2.25, 0.65)
	_sign_label.rotation_degrees = Vector3(0, -90, 0)
	_sign_label.pixel_size = 0.0045
	w_root.add_child(_sign_label)

	# Lampu bohlam hangat gantung di langit-langit warung
	_add_cyl(w_root, 0.02, 0.02, 0.55, Vector3(0.45, 3.15, 0.65), wood_dark)
	_add_sphere(w_root, 0.14, Vector3(0.45, 2.82, 0.65), _mat(Color("#FFF9C4"), 0.2, 0.0, 1.0, Color("#FFD54F")))

	# Kulkas Minuman Merah (Showcase Cooler dengan lampu & botol berwarna)
	_add_box(w_root, Vector3(1.18, 2.25, 0.98), Vector3(-2.4, 1.25, -1.85), _mat(Color("#D32F2F"), 0.32))
	_add_box(w_root, Vector3(0.96, 1.72, 0.06), Vector3(-2.4, 1.32, -1.34), _mat(Color("#E1F5FE"), 0.08, 0.2, 0.42))
	var drink_cols := [Color("#FFCA28"), Color("#43A047"), Color("#29B6F6"), Color("#EF5350")]
	for row in range(3):
		for col in range(4):
			_add_cyl(w_root, 0.065, 0.075, 0.26, Vector3(-2.72 + float(col) * 0.21, 0.82 + float(row) * 0.44, -1.58), _mat(drink_cols[col]))

	# Rak kayu belakang penuh barang dagangan
	_add_box(w_root, Vector3(4.3, 2.25, 0.68), Vector3(0.65, 1.25, -2.24), wood_dark)
	var item_cols := [Color("#FF7043"), Color("#FFCA28"), Color("#66BB6A"), Color("#42A5F5"), Color("#AB47BC"), Color("#FAFAFA")]
	for row in range(3):
		for col in range(7):
			_add_box(w_root, Vector3(0.46, 0.36, 0.38), Vector3(-1.05 + float(col) * 0.56, 0.74 + float(row) * 0.54, -2.06), _mat(item_cols[(row * 7 + col) % item_cols.size()]))

	# Etalase Kaca Depan (Counter Utama bergaya Warung Kelontong)
	var etalase_wood := _mat(Color("#A85B2D"), 0.65)
	var etalase_glass := _mat(Color("#E3F2FD"), 0.08, 0.18, 0.35)
	var chrome_mat := _mat(Color("#CFD8DC"), 0.25, 0.75)
	_add_box(w_root, Vector3(3.6, 0.52, 1.08), Vector3(0.55, 0.38, 1.05), etalase_wood)
	_add_box(w_root, Vector3(3.52, 0.76, 1.0), Vector3(0.55, 1.02, 1.05), etalase_glass)
	_add_box(w_root, Vector3(3.66, 0.08, 1.14), Vector3(0.55, 1.42, 1.05), _mat(Color("#C97D42")))
	# Bingkai aluminium etalase
	_add_box(w_root, Vector3(0.06, 0.78, 0.06), Vector3(-1.22, 1.02, 1.56), chrome_mat)
	_add_box(w_root, Vector3(0.06, 0.78, 0.06), Vector3(2.32, 1.02, 1.56), chrome_mat)
	# Barang di dalam etalase kaca
	for row in range(2):
		for col in range(6):
			_add_box(w_root, Vector3(0.38, 0.22, 0.42), Vector3(-0.78 + float(col) * 0.54, 0.78 + float(row) * 0.32, 1.05), _mat(item_cols[(col + row * 2) % item_cols.size()]))

	# Galon Air Biru + leher tutup & Tabung Gas LPG 3kg + ring pegangan
	var galon_mat := _mat(Color("#29B6F6"), 0.2, 0.0, 0.85)
	var cap_mat := _mat(Color("#1565C0"))
	for gz in [-1.65, -0.95]:
		_add_cyl(w_root, 0.28, 0.28, 0.68, Vector3(3.2, 0.56, gz), galon_mat)
		_add_cyl(w_root, 0.1, 0.14, 0.16, Vector3(3.2, 0.96, gz), cap_mat)
	var lpg_mat := _mat(Color("#689F38"), 0.42)
	var lpg_ring := _mat(Color("#33691E"), 0.45)
	for lz in [0.05, 0.72]:
		_add_cyl(w_root, 0.25, 0.25, 0.52, Vector3(3.2, 0.48, lz), lpg_mat)
		_add_cyl(w_root, 0.14, 0.14, 0.14, Vector3(3.2, 0.78, lz), lpg_ring)

	# Lampu indikator Auto Melayani di pojok etalase
	_auto_beacon = _add_sphere(w_root, 0.13, Vector3(-1.08, 1.55, 1.42), _mat(Color("#455A64")))

func _build_keeper() -> void:
	_keeper_node = Node3D.new()
	_keeper_node.position = Vector3(0.65, 0.24, -0.15)
	add_child(_keeper_node)

	var p_col := Color(str(GameState.get_penjaga().get("color", "#E57373")))
	var skin := _mat(Color("#E2B192"))
	_add_cyl(_keeper_node, 0.11, 0.11, 0.78, Vector3(-0.14, 0.39, 0), _mat(Color("#37474F")))
	_add_cyl(_keeper_node, 0.11, 0.11, 0.78, Vector3(0.14, 0.39, 0), _mat(Color("#37474F")))
	_add_box(_keeper_node, Vector3(0.54, 0.68, 0.32), Vector3(0, 1.12, 0), _mat(p_col))
	# Tangan kiri & tangan kanan (animasi melayani)
	_add_cyl(_keeper_node, 0.08, 0.08, 0.52, Vector3(-0.34, 1.12, 0.06), skin)
	_keeper_arm_r = Node3D.new()
	_keeper_arm_r.position = Vector3(0.34, 1.36, 0.04)
	_keeper_node.add_child(_keeper_arm_r)
	_add_cyl(_keeper_arm_r, 0.08, 0.08, 0.52, Vector3(0, -0.24, 0.04), skin)
	# Kepala & rambut/ikat kepala
	_add_sphere(_keeper_node, 0.23, Vector3(0, 1.7, 0), skin)
	_add_sphere(_keeper_node, 0.24, Vector3(0, 1.79, -0.03), _mat(Color("#241914")))

func _build_upgrades_3d() -> void:
	var fan_root := Node3D.new()
	fan_root.position = Vector3(3.55, 2.38, 1.35)
	add_child(fan_root)
	_add_cyl(fan_root, 0.08, 0.08, 0.3, Vector3(0, 0, 0), _mat(Color("#455A64")))
	_fan_blades = Node3D.new()
	_fan_blades.position = Vector3(0, 0, 0.18)
	fan_root.add_child(_fan_blades)
	_add_box(_fan_blades, Vector3(0.76, 0.12, 0.04), Vector3(0, 0, 0), _mat(Color("#80DEEA")))
	_add_box(_fan_blades, Vector3(0.12, 0.76, 0.04), Vector3(0, 0, 0), _mat(Color("#80DEEA")))

	_qris_node = Node3D.new()
	_qris_node.position = Vector3(1.9, 1.6, 1.3)
	add_child(_qris_node)
	_add_box(_qris_node, Vector3(0.28, 0.36, 0.06), Vector3(0, 0, 0), _mat(Color("#FFFFFF")))
	_add_box(_qris_node, Vector3(0.2, 0.2, 0.07), Vector3(0, 0.02, 0.01), _mat(Color("#212121")))

	_neon_node = _add_box(self, Vector3(4.6, 0.32, 0.12), Vector3(0.4, 2.9, 2.95), _mat(Color("#FFD54F"), 0.3, 0.0, 1.0, Color("#FFB300")))

	_canopy_node = Node3D.new()
	add_child(_canopy_node)
	_add_box(_canopy_node, Vector3(6.8, 0.08, 1.65), Vector3(0.4, 2.7, 3.45), _mat(Color("#1E88E5"), 0.5), Vector3(12, 0, 0))

func _build_rain_pool() -> void:
	var rmat := _mat(Color(0.75, 0.9, 1.0, 0.62), 0.2, 0.0, 0.62)
	for _i in range(44):
		var drop := _add_box(self, Vector3(0.025, 0.6, 0.025), Vector3(randf_range(-6.5, 6.5), randf_range(0.5, 7.2), randf_range(-2.0, 6.8)), rmat)
		drop.visible = false
		_rain_nodes.append(drop)

func trigger_sale_fx(amount: int) -> void:
	_keeper_wave_timer = 0.55
	var lbl := Label3D.new()
	lbl.text = "+" + UiTheme.format_rp(amount)
	lbl.font_size = 72
	lbl.modulate = Color("#FFEE58")
	lbl.outline_size = 12
	lbl.outline_modulate = Color("#1B5E20")
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.position = Vector3(0.45, 2.15, 1.45)
	lbl.pixel_size = 0.0065
	add_child(lbl)
	_floating_labels.append({"node": lbl, "life": 1.35})

func refresh_visual_state() -> void:
	if _sign_label != null:
		_sign_label.text = GameState.warung_name.to_upper()
	if _fan_blades != null:
		_fan_blades.get_parent().visible = int(GameState.upgrades["kipas"]["level"]) > 0
	if _qris_node != null:
		_qris_node.visible = int(GameState.upgrades["qris"]["level"]) > 0
	if _neon_node != null:
		_neon_node.visible = int(GameState.upgrades["spanduk"]["level"]) > 0
	if _canopy_node != null:
		_canopy_node.visible = int(GameState.upgrades["kanopi"]["level"]) > 0
	if _auto_beacon != null:
		if GameState.auto_serve_enabled:
			_auto_beacon.material_override = _mat(Color("#2E9E5B"), 0.2, 0.0, 1.0, Color("#00E676"))
		else:
			_auto_beacon.material_override = _mat(Color("#546E7A"))

func sync_customers(queue_list: Array) -> void:
	var active_uids := {}
	for idx in range(queue_list.size()):
		var c: Dictionary = queue_list[idx]
		var uid: int = int(c["uid"])
		active_uids[uid] = true
		var spot: Vector3 = QUEUE_SPOTS[mini(idx, QUEUE_SPOTS.size() - 1)]
		if not _customers_3d.has(uid):
			var c_data := _create_customer_mesh(Color(str(c["color"])))
			var c_node: Node3D = c_data["node"]
			c_node.position = Vector3(-6.2, 0.14, 3.85)
			add_child(c_node)
			_customers_3d[uid] = {
				"node": c_node,
				"umbrella": c_data["umbrella"],
				"leg_l": c_data["leg_l"],
				"leg_r": c_data["leg_r"],
				"target": spot,
				"leaving": false,
				"phase": randf() * TAU,
			}
		else:
			_customers_3d[uid]["target"] = spot
			_customers_3d[uid]["leaving"] = false

	for uid in _customers_3d.keys():
		if not active_uids.has(uid) and not bool(_customers_3d[uid]["leaving"]):
			_customers_3d[uid]["leaving"] = true
			_customers_3d[uid]["target"] = Vector3(6.2, 0.14, 3.65)
			var c_node: Node3D = _customers_3d[uid]["node"]
			_add_box(c_node, Vector3(0.24, 0.34, 0.18), Vector3(0.36, 0.65, 0.14), _mat(Color("#1A1A1A"), 0.35))

func _create_customer_mesh(shirt_col: Color) -> Dictionary:
	var n := Node3D.new()
	var skin := _mat(Color("#DDA683"))
	var leg_l := _add_cyl(n, 0.1, 0.1, 0.72, Vector3(-0.12, 0.36, 0), _mat(Color("#4E342E")))
	var leg_r := _add_cyl(n, 0.1, 0.1, 0.72, Vector3(0.12, 0.36, 0), _mat(Color("#4E342E")))
	_add_box(n, Vector3(0.5, 0.64, 0.3), Vector3(0, 1.04, 0), _mat(shirt_col))
	_add_cyl(n, 0.075, 0.075, 0.48, Vector3(-0.32, 1.02, 0), skin)
	_add_cyl(n, 0.075, 0.075, 0.48, Vector3(0.32, 1.02, 0), skin)
	_add_sphere(n, 0.22, Vector3(0, 1.6, 0), skin)
	_add_sphere(n, 0.23, Vector3(0, 1.69, -0.02), _mat(shirt_col.darkened(0.45)))

	# Payung 3D warna-warni (otomatis terbuka saat hujan seperti di video!)
	var umb := Node3D.new()
	umb.position = Vector3(0.26, 1.5, 0.06)
	n.add_child(umb)
	var umb_cols := [Color("#E53935"), Color("#FBC02D"), Color("#1E88E5"), Color("#8E24AA")]
	var ucol: Color = umb_cols[randi() % umb_cols.size()]
	_add_cyl(umb, 0.02, 0.02, 1.05, Vector3(0, 0.38, 0), _mat(Color("#37474F")))
	_add_cyl(umb, 0.12, 0.78, 0.26, Vector3(0, 0.92, 0), _mat(ucol, 0.55))
	umb.visible = GameState.weather == "Hujan"
	return {"node": n, "umbrella": umb, "leg_l": leg_l, "leg_r": leg_r}

func _process(delta: float) -> void:
	_anim_t += delta

	if _keeper_node != null:
		_keeper_node.position.y = 0.24 + sin(_anim_t * 3.0) * 0.025
	if _keeper_arm_r != null:
		if _keeper_wave_timer > 0.0:
			_keeper_wave_timer -= delta
			_keeper_arm_r.rotation_degrees.x = -55.0 + sin(_anim_t * 22.0) * 20.0
		else:
			_keeper_arm_r.rotation_degrees.x = lerpf(_keeper_arm_r.rotation_degrees.x, 0.0, delta * 8.0)

	if _fan_blades != null and _fan_blades.get_parent().visible:
		_fan_blades.rotation.z += delta * 9.5

	# Pencahayaan dinamis & aspal basah saat hujan
	var raining := GameState.weather == "Hujan"
	if _road_mat != null:
		_road_mat.roughness = 0.28 if raining else 0.9

	if _sun != null and _world_env != null:
		var hr := GameState.current_hour
		if hr >= 18.0:
			_sun.light_energy = 0.45
			_sun.light_color = Color("#90A4AE")
			_world_env.environment.background_color = Color("#1A2639")
			_warung_lamp.light_energy = 2.6
		elif hr >= 15.5:
			_sun.light_energy = 1.08
			_sun.light_color = Color("#FFAB73")
			_world_env.environment.background_color = Color("#D98A5F")
			_warung_lamp.light_energy = 1.65
		else:
			_sun.light_energy = 1.4 if not raining else 0.82
			_sun.light_color = Color("#FFF3DC")
			_world_env.environment.background_color = Color("#82BCDE") if not raining else Color("#5C6F7E")
			_warung_lamp.light_energy = 1.05 if not raining else 1.75

	# Hujan 3D
	for drop in _rain_nodes:
		drop.visible = raining
		if raining:
			drop.position.y -= delta * 12.0
			if drop.position.y < 0.1:
				drop.position.y = 7.4

	# Teks melayang 3D (+Rp)
	for i in range(_floating_labels.size() - 1, -1, -1):
		var fl: Dictionary = _floating_labels[i]
		var lbl: Label3D = fl["node"]
		fl["life"] = float(fl["life"]) - delta
		lbl.position.y += delta * 1.15
		lbl.modulate.a = clampf(float(fl["life"]) / 0.8, 0.0, 1.0)
		if float(fl["life"]) <= 0.0:
			lbl.queue_free()
			_floating_labels.remove_at(i)

	# Gerakkan pelanggan 3D + payung hujan
	var to_remove: Array = []
	for uid in _customers_3d.keys():
		var info: Dictionary = _customers_3d[uid]
		var n: Node3D = info["node"]
		var umb: Node3D = info["umbrella"]
		var leg_l: Node3D = info["leg_l"]
		var leg_r: Node3D = info["leg_r"]
		umb.visible = raining

		var target: Vector3 = info["target"]
		var diff := target - n.position
		var dist := diff.length()
		if dist > 0.06:
			var step := minf(dist, delta * 2.8)
			n.position += diff.normalized() * step
			var swing := sin(_anim_t * 10.0 + float(info["phase"]))
			n.position.y = 0.14 + absf(swing) * 0.05
			leg_l.rotation_degrees.x = swing * 24.0
			leg_r.rotation_degrees.x = -swing * 24.0
			var look_target := Vector3(target.x, n.position.y, target.z)
			if n.position.distance_to(look_target) > 0.05:
				n.look_at(look_target, Vector3.UP)
		else:
			n.position.y = 0.14
			leg_l.rotation_degrees.x = 0.0
			leg_r.rotation_degrees.x = 0.0
			if bool(info["leaving"]):
				to_remove.append(uid)
			else:
				n.look_at(Vector3(0.55, n.position.y, 0.8), Vector3.UP)

	for uid in to_remove:
		if _customers_3d.has(uid):
			_customers_3d[uid]["node"].queue_free()
			_customers_3d.erase(uid)
