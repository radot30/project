class_name Warung3DWorld
extends Node3D

var _sun: DirectionalLight3D
var _warung_lamp: OmniLight3D
var _world_env: WorldEnvironment
var _keeper_node: Node3D
var _fan_blades: Node3D
var _qris_node: Node3D
var _neon_node: MeshInstance3D
var _canopy_node: Node3D
var _auto_beacon: MeshInstance3D
var _rain_nodes: Array = []
var _customers_3d: Dictionary = {} # uid -> {node, target_pos, leaving, phase}
var _anim_t: float = 0.0

const QUEUE_SPOTS := [
	Vector3(0.1, 0.0, 2.25),
	Vector3(-0.75, 0.0, 2.85),
	Vector3(-1.55, 0.0, 3.4),
	Vector3(-2.35, 0.0, 3.9),
	Vector3(-3.15, 0.0, 4.35),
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
	cam.fov = 34.0
	cam.position = Vector3(-5.8, 7.6, 9.6)
	add_child(cam)
	cam.look_at(Vector3(0.2, 1.0, 0.9), Vector3.UP)

	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.light_energy = 1.35
	_sun.light_color = Color("#FFF4E0")
	_sun.rotation_degrees = Vector3(-48, -32, 0)
	add_child(_sun)

	_warung_lamp = OmniLight3D.new()
	_warung_lamp.position = Vector3(0.4, 2.7, 0.8)
	_warung_lamp.light_color = Color("#FFCC80")
	_warung_lamp.light_energy = 1.1
	_warung_lamp.omni_range = 8.5
	add_child(_warung_lamp)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#7CB6D9")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#FFEAD0")
	env.ambient_light_energy = 0.72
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
		m.emission_energy_multiplier = 1.4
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

func _add_cyl(parent: Node3D, r: float, h: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = r
	mesh.bottom_radius = r
	mesh.height = h
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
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
	# Tanah rumput & pelataran
	_add_box(self, Vector3(36, 0.2, 30), Vector3(0, -0.1, 2), _mat(Color("#5A8A3C")))
	# Trotoar keramik krem di depan warung
	_add_box(self, Vector3(14, 0.14, 6.2), Vector3(0.5, 0.07, 1.4), _mat(Color("#E6D5B8"), 0.85))
	# Jalan aspal
	_add_box(self, Vector3(36, 0.1, 6.5), Vector3(0, 0.02, 7.6), _mat(Color("#383E46"), 0.92))

	# Kanstin trotoar hitam-putih khas jalanan Indonesia
	var mat_w := _mat(Color("#F5F5F5"))
	var mat_b := _mat(Color("#222629"))
	for i in range(-10, 12):
		var col_m := mat_w if i % 2 == 0 else mat_b
		_add_box(self, Vector3(0.95, 0.22, 0.35), Vector3(float(i) * 1.0, 0.11, 4.5), col_m)

	# Zebra cross
	for i in range(4):
		_add_box(self, Vector3(0.45, 0.04, 2.2), Vector3(-2.6 + float(i) * 0.95, 0.08, 6.2), mat_w)

	# Pagar putih & Kubah Masjid hijau di kanan (suasana kampung Indonesia)
	_add_box(self, Vector3(6.5, 1.4, 0.28), Vector3(7.4, 0.7, 2.2), _mat(Color("#EFECE6")))
	_add_box(self, Vector3(4.2, 3.6, 4.2), Vector3(7.5, 1.8, -1.6), _mat(Color("#F4F1EA")))
	_add_sphere(self, 1.9, Vector3(7.5, 3.7, -1.6), _mat(Color("#2E8B57"), 0.4, 0.15))
	_add_cyl(self, 0.08, 0.8, Vector3(7.5, 5.7, -1.6), _mat(Color("#FBC02D"), 0.3, 0.6))

	# Pagar hitam kiri + semak & pohon tropis
	_add_box(self, Vector3(5.0, 1.3, 0.15), Vector3(-6.8, 0.65, 1.2), _mat(Color("#263238")))
	var bush_positions := [Vector3(-4.5, 0.55, 2.5), Vector3(-5.8, 0.65, 2.7), Vector3(4.8, 0.6, 2.9), Vector3(5.9, 0.55, 3.2), Vector3(-4.6, 0.7, -2.5)]
	for bp in bush_positions:
		_add_sphere(self, 0.75, bp, _mat(Color("#43A047")))
		_add_sphere(self, 0.52, bp + Vector3(0.35, 0.25, 0.15), _mat(Color("#66BB6A")))

func _build_warung_building() -> void:
	var w_root := Node3D.new()
	add_child(w_root)

	# Lantai teras warung
	_add_box(w_root, Vector3(7.8, 0.22, 5.2), Vector3(0.4, 0.11, -0.3), _mat(Color("#D7B899")))
	# Dinding belakang & samping (kayu / anyaman bambu hangat)
	var wall_mat := _mat(Color("#C68B59"))
	var wood_dark := _mat(Color("#5D3A1A"))
	_add_box(w_root, Vector3(7.4, 3.1, 0.25), Vector3(0.4, 1.65, -2.65), wall_mat)
	_add_box(w_root, Vector3(0.25, 3.1, 4.6), Vector3(-3.2, 1.65, -0.45), wall_mat)
	_add_box(w_root, Vector3(0.25, 3.1, 4.6), Vector3(4.0, 1.65, -0.45), wall_mat)

	# Tiang kayu depan
	_add_box(w_root, Vector3(0.22, 3.1, 0.22), Vector3(-3.1, 1.65, 1.85), wood_dark)
	_add_box(w_root, Vector3(0.22, 3.1, 0.22), Vector3(3.9, 1.65, 1.85), wood_dark)

	# Atap Genteng Terracotta miring + bilah genteng
	var roof_mat := _mat(Color("#B54724"), 0.7)
	var roof_dark := _mat(Color("#8E3317"), 0.75)
	_add_box(w_root, Vector3(8.6, 0.22, 6.2), Vector3(0.4, 3.65, -0.2), roof_mat, Vector3(16, 0, 0))
	for r in range(-4, 5):
		_add_box(w_root, Vector3(0.14, 0.16, 6.2), Vector3(0.4 + float(r) * 0.92, 3.74, -0.2), roof_dark, Vector3(16, 0, 0))

	# Papan nama WARUNG merah-putih di dinding kiri
	_add_box(w_root, Vector3(0.12, 1.0, 1.8), Vector3(-3.36, 2.25, 0.6), _mat(Color("#C62828")))

	# Kulkas Minuman Merah (Showcase Cooler)
	_add_box(w_root, Vector3(1.15, 2.15, 0.95), Vector3(-2.35, 1.2, -1.8), _mat(Color("#D32F2F"), 0.35))
	_add_box(w_root, Vector3(0.92, 1.65, 0.08), Vector3(-2.35, 1.3, -1.3), _mat(Color("#E1F5FE"), 0.1, 0.2, 0.45))
	var drink_cols := [Color("#FFCA28"), Color("#43A047"), Color("#29B6F6"), Color("#EF5350")]
	for row in range(3):
		for col in range(4):
			_add_cyl(w_root, 0.07, 0.24, Vector3(-2.65 + float(col) * 0.2, 0.8 + float(row) * 0.42, -1.55), _mat(drink_cols[col]))

	# Rak kayu belakang dengan barang warna-warni
	_add_box(w_root, Vector3(4.2, 2.2, 0.65), Vector3(0.65, 1.22, -2.18), wood_dark)
	var item_cols := [Color("#FF7043"), Color("#FFCA28"), Color("#66BB6A"), Color("#42A5F5"), Color("#AB47BC"), Color("#ECEFF1")]
	for row in range(3):
		for col in range(7):
			_add_box(w_root, Vector3(0.44, 0.34, 0.36), Vector3(-1.05 + float(col) * 0.56, 0.72 + float(row) * 0.52, -2.02), _mat(item_cols[(row * 7 + col) % item_cols.size()]))

	# Etalase Kaca depan (Counter utama warung)
	_add_box(w_root, Vector3(3.4, 0.52, 1.05), Vector3(0.55, 0.36, 1.05), _mat(Color("#A85B2D")))
	_add_box(w_root, Vector3(3.32, 0.74, 0.98), Vector3(0.55, 0.99, 1.05), _mat(Color("#E3F2FD"), 0.1, 0.15, 0.38))
	_add_box(w_root, Vector3(3.46, 0.08, 1.12), Vector3(0.55, 1.38, 1.05), _mat(Color("#C77C43")))
	for col in range(6):
		_add_box(w_root, Vector3(0.38, 0.24, 0.42), Vector3(-0.75 + float(col) * 0.52, 0.8, 1.05), _mat(item_cols[col % item_cols.size()]))

	# Galon Air Biru & Tabung Gas LPG 3kg di kanan warung
	var galon_mat := _mat(Color("#29B6F6"), 0.25, 0.0, 0.85)
	_add_cyl(w_root, 0.28, 0.72, Vector3(3.1, 0.56, -1.6), galon_mat)
	_add_cyl(w_root, 0.28, 0.72, Vector3(3.1, 0.56, -0.9), galon_mat)
	var lpg_mat := _mat(Color("#558B2F"), 0.45)
	_add_cyl(w_root, 0.25, 0.54, Vector3(3.1, 0.47, 0.1), lpg_mat)
	_add_cyl(w_root, 0.25, 0.54, Vector3(3.1, 0.47, 0.75), lpg_mat)

	# Lampu indikator Auto Melayani di pojok etalase
	_auto_beacon = _add_sphere(w_root, 0.13, Vector3(-1.0, 1.52, 1.4), _mat(Color("#455A64")))

func _build_keeper() -> void:
	_keeper_node = Node3D.new()
	_keeper_node.position = Vector3(0.65, 0.22, -0.15)
	add_child(_keeper_node)

	var p_col := Color(str(GameState.get_penjaga().get("color", "#E57373")))
	_add_cyl(_keeper_node, 0.22, 0.85, Vector3(0, 0.42, 0), _mat(Color("#37474F")))
	_add_box(_keeper_node, Vector3(0.56, 0.68, 0.34), Vector3(0, 1.15, 0), _mat(p_col))
	_add_sphere(_keeper_node, 0.24, Vector3(0, 1.72, 0), _mat(Color("#E6B89C")))
	_add_sphere(_keeper_node, 0.25, Vector3(0, 1.82, -0.03), _mat(Color("#261C15")))

func _build_upgrades_3d() -> void:
	# Kipas angin berputar di kanan atas
	var fan_root := Node3D.new()
	fan_root.position = Vector3(3.45, 2.35, 1.3)
	add_child(fan_root)
	_add_cyl(fan_root, 0.08, 0.3, Vector3(0, 0, 0), _mat(Color("#455A64")))
	_fan_blades = Node3D.new()
	_fan_blades.position = Vector3(0, 0, 0.18)
	fan_root.add_child(_fan_blades)
	_add_box(_fan_blades, Vector3(0.75, 0.12, 0.04), Vector3(0, 0, 0), _mat(Color("#80DEEA")))
	_add_box(_fan_blades, Vector3(0.12, 0.75, 0.04), Vector3(0, 0, 0), _mat(Color("#80DEEA")))

	# Stand QRIS di atas meja etalase
	_qris_node = Node3D.new()
	_qris_node.position = Vector3(1.85, 1.56, 1.3)
	add_child(_qris_node)
	_add_box(_qris_node, Vector3(0.28, 0.36, 0.06), Vector3(0, 0, 0), _mat(Color("#FFFFFF")))
	_add_box(_qris_node, Vector3(0.2, 0.2, 0.07), Vector3(0, 0.02, 0.01), _mat(Color("#212121")))

	# Spanduk Neon menyala di tepi atap
	_neon_node = _add_box(self, Vector3(4.4, 0.34, 0.12), Vector3(0.4, 2.86, 2.55), _mat(Color("#FFD54F"), 0.3, 0.0, 1.0, Color("#FFB300")))

	# Kanopi Anti Hujan tambahan
	_canopy_node = Node3D.new()
	add_child(_canopy_node)
	_add_box(_canopy_node, Vector3(6.6, 0.08, 1.6), Vector3(0.4, 2.68, 3.25), _mat(Color("#1E88E5"), 0.5), Vector3(12, 0, 0))

func _build_rain_pool() -> void:
	var rmat := _mat(Color(0.75, 0.9, 1.0, 0.6), 0.2, 0.0, 0.6)
	for _i in range(36):
		var drop := _add_box(self, Vector3(0.03, 0.55, 0.03), Vector3(randf_range(-6.0, 6.0), randf_range(0.5, 7.0), randf_range(-2.0, 6.5)), rmat)
		drop.visible = false
		_rain_nodes.append(drop)

func refresh_visual_state() -> void:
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
			var c_node := _create_customer_mesh(Color(str(c["color"])))
			c_node.position = Vector3(-5.8, 0.14, 3.9)
			add_child(c_node)
			_customers_3d[uid] = {"node": c_node, "target": spot, "leaving": false, "phase": randf() * TAU}
		else:
			_customers_3d[uid]["target"] = spot
			_customers_3d[uid]["leaving"] = false

	for uid in _customers_3d.keys():
		if not active_uids.has(uid) and not bool(_customers_3d[uid]["leaving"]):
			_customers_3d[uid]["leaving"] = true
			_customers_3d[uid]["target"] = Vector3(5.8, 0.14, 3.6)
			# Tambahkan kantong kresek hitam di tangan pelanggan yang selesai belanja!
			var c_node: Node3D = _customers_3d[uid]["node"]
			_add_box(c_node, Vector3(0.24, 0.34, 0.18), Vector3(0.36, 0.65, 0.14), _mat(Color("#1A1A1A"), 0.35))

func _create_customer_mesh(shirt_col: Color) -> Node3D:
	var n := Node3D.new()
	_add_cyl(n, 0.2, 0.78, Vector3(0, 0.39, 0), _mat(Color("#4E342E")))
	_add_box(n, Vector3(0.5, 0.64, 0.32), Vector3(0, 1.08, 0), _mat(shirt_col))
	_add_sphere(n, 0.22, Vector3(0, 1.62, 0), _mat(Color("#DDA884")))
	_add_sphere(n, 0.23, Vector3(0, 1.72, -0.02), _mat(shirt_col.darkened(0.45)))
	return n

func _process(delta: float) -> void:
	_anim_t += delta

	# Animasi penjaga warung
	if _keeper_node != null:
		_keeper_node.position.y = 0.22 + sin(_anim_t * 3.0) * 0.03

	# Putar kipas angin jika sudah di-upgrade
	if _fan_blades != null and _fan_blades.get_parent().visible:
		_fan_blades.rotation.z += delta * 9.0

	# Pencahayaan dinamis sesuai jam & cuaca
	if _sun != null and _world_env != null:
		var hr := GameState.current_hour
		if hr >= 18.0:
			_sun.light_energy = 0.45
			_sun.light_color = Color("#90A4AE")
			_world_env.environment.background_color = Color("#1A2639")
			_warung_lamp.light_energy = 2.4
		elif hr >= 15.5:
			_sun.light_energy = 1.05
			_sun.light_color = Color("#FFAB73")
			_world_env.environment.background_color = Color("#D98A5F")
			_warung_lamp.light_energy = 1.5
		else:
			_sun.light_energy = 1.35 if GameState.weather == "Cerah" else 0.85
			_sun.light_color = Color("#FFF4E0")
			_world_env.environment.background_color = Color("#7CB6D9") if GameState.weather == "Cerah" else Color("#5C6F7E")
			_warung_lamp.light_energy = 0.8

	# Hujan 3D
	var raining := GameState.weather == "Hujan"
	for drop in _rain_nodes:
		drop.visible = raining
		if raining:
			drop.position.y -= delta * 11.0
			if drop.position.y < 0.1:
				drop.position.y = 7.2

	# Gerakkan pelanggan 3D menuju antrean / keluar warung
	var to_remove: Array = []
	for uid in _customers_3d.keys():
		var info: Dictionary = _customers_3d[uid]
		var n: Node3D = info["node"]
		var target: Vector3 = info["target"]
		var diff := target - n.position
		var dist := diff.length()
		if dist > 0.06:
			var step := minf(dist, delta * 2.8)
			n.position += diff.normalized() * step
			n.position.y = 0.14 + absf(sin(_anim_t * 9.0 + float(info["phase"]))) * 0.06
			var look_target := Vector3(target.x, n.position.y, target.z)
			if n.position.distance_to(look_target) > 0.05:
				n.look_at(look_target, Vector3.UP)
		else:
			n.position.y = 0.14
			if bool(info["leaving"]):
				to_remove.append(uid)
			else:
				n.look_at(Vector3(0.55, n.position.y, 0.8), Vector3.UP)

	for uid in to_remove:
		if _customers_3d.has(uid):
			_customers_3d[uid]["node"].queue_free()
			_customers_3d.erase(uid)
