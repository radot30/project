class_name Warung3DWorld
extends Node3D

var _sun: DirectionalLight3D
var _warung_lamp: OmniLight3D
var _world_env: WorldEnvironment
var _road_mat: StandardMaterial3D
var _street_bulb: MeshInstance3D
var _angkot: Node3D
var _motor: Node3D
var _sign_label: Label3D
var _keeper_node: Node3D
var _keeper_head: Node3D
var _keeper_eyes: Node3D
var _keeper_arm_r: Node3D
var _fan_root: Node3D
var _fan_blades: Node3D
var _qris_node: Node3D
var _neon_node: MeshInstance3D
var _canopy_node: Node3D
var _auto_beacon: MeshInstance3D
var _rain_nodes: Array = []
var _customers_3d: Dictionary = {}
var _floating_labels: Array = []
var _anim_t: float = 0.0
var _keeper_wave_timer: float = 0.0
var _keeper_blink_timer: float = 2.6

const QUEUE_SPOTS := [
	Vector3(0.15, 0.0, 2.15),
	Vector3(-0.7, 0.0, 2.75),
	Vector3(-1.55, 0.0, 3.35),
	Vector3(-2.4, 0.0, 3.9),
	Vector3(-3.2, 0.0, 4.4),
]

func _ready() -> void:
	_setup_camera_and_lighting()

	var env_refs := Environment3D.build_environment(self)
	_road_mat = env_refs["road_mat"]
	_street_bulb = env_refs["street_bulb"]
	_angkot = env_refs["angkot"]
	_motor = env_refs["motor"]

	var w_refs := WarungProps3D.build_warung(self)
	_sign_label = w_refs["sign_label"]
	_auto_beacon = w_refs["auto_beacon"]
	_fan_root = w_refs["fan_root"]
	_fan_blades = w_refs["fan_blades"]
	_qris_node = w_refs["qris_node"]
	_neon_node = w_refs["neon_node"]
	_canopy_node = w_refs["canopy_node"]

	var k_refs := Characters3D.build_keeper(self)
	_keeper_node = k_refs["node"]
	_keeper_head = k_refs["head"]
	_keeper_eyes = k_refs["eyes"]
	_keeper_arm_r = k_refs["arm_r"]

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
	env.ambient_light_energy = 0.76
	_world_env = WorldEnvironment.new()
	_world_env.environment = env
	add_child(_world_env)

func _build_rain_pool() -> void:
	var rmat := MeshKit3D.mat(Color(0.75, 0.9, 1.0, 0.62), 0.2, 0.0, 0.62)
	for _i in range(44):
		var drop := MeshKit3D.add_box(self, Vector3(0.025, 0.6, 0.025), Vector3(randf_range(-6.5, 6.5), randf_range(0.5, 7.2), randf_range(-2.0, 6.8)), rmat)
		drop.visible = false
		_rain_nodes.append(drop)

func trigger_sale_fx(amount: int) -> void:
	_keeper_wave_timer = 0.7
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
	if _fan_root != null:
		_fan_root.visible = int(GameState.upgrades["kipas"]["level"]) > 0
	if _qris_node != null:
		_qris_node.visible = int(GameState.upgrades["qris"]["level"]) > 0
	if _neon_node != null:
		_neon_node.visible = int(GameState.upgrades["spanduk"]["level"]) > 0
	if _canopy_node != null:
		_canopy_node.visible = int(GameState.upgrades["kanopi"]["level"]) > 0
	if _auto_beacon != null:
		if GameState.auto_serve_enabled:
			_auto_beacon.material_override = MeshKit3D.mat(Color("#2E9E5B"), 0.2, 0.0, 1.0, Color("#00E676"))
		else:
			_auto_beacon.material_override = MeshKit3D.mat(Color("#546E7A"))

func sync_customers(queue_list: Array) -> void:
	var active_uids := {}
	for idx in range(queue_list.size()):
		var c: Dictionary = queue_list[idx]
		var uid: int = int(c["uid"])
		active_uids[uid] = true
		var spot: Vector3 = QUEUE_SPOTS[mini(idx, QUEUE_SPOTS.size() - 1)]
		if not _customers_3d.has(uid):
			var c_data := Characters3D.build_customer(str(c["name"]), Color(str(c["color"])))
			var c_node: Node3D = c_data["node"]
			c_node.position = Vector3(-6.4, 0.14, 3.85)
			add_child(c_node)
			_customers_3d[uid] = {
				"node": c_node,
				"head": c_data["head"],
				"eyes": c_data["eyes"],
				"umbrella": c_data["umbrella"],
				"leg_l": c_data["leg_l"],
				"leg_r": c_data["leg_r"],
				"arm_l": c_data["arm_l"],
				"arm_r": c_data["arm_r"],
				"target": spot,
				"leaving": false,
				"phase": randf() * TAU,
				"blink_t": randf_range(1.5, 4.0),
			}
		else:
			_customers_3d[uid]["target"] = spot
			_customers_3d[uid]["leaving"] = false

	for uid in _customers_3d.keys():
		if not active_uids.has(uid) and not bool(_customers_3d[uid]["leaving"]):
			_customers_3d[uid]["leaving"] = true
			_customers_3d[uid]["target"] = Vector3(6.4, 0.14, 3.65)
			Characters3D.attach_kresek(_customers_3d[uid]["node"])

func _process(delta: float) -> void:
	_anim_t += delta

	# Animasi Penjaga Warung (.glb Pixar)
	if _keeper_node != null:
		var bounce := sin(_anim_t * 3.0) * 0.025
		if _keeper_wave_timer > 0.0:
			bounce += absf(sin(_anim_t * 14.0)) * 0.08
		_keeper_node.position.y = 0.24 + bounce
	if _keeper_head != null:
		_keeper_head.rotation_degrees.y = sin(_anim_t * 1.4) * 9.0
		_keeper_head.rotation_degrees.x = sin(_anim_t * 10.0) * 8.0 if _keeper_wave_timer > 0.0 else sin(_anim_t * 2.2) * 3.0
	if _keeper_eyes != null:
		_keeper_blink_timer -= delta
		if _keeper_blink_timer <= 0.0:
			_keeper_blink_timer = randf_range(2.6, 4.8)
		_keeper_eyes.scale.y = 0.12 if _keeper_blink_timer < 0.12 else 1.0
	if _keeper_arm_r != null:
		if _keeper_wave_timer > 0.0:
			_keeper_wave_timer -= delta
			_keeper_arm_r.rotation_degrees.x = -72.0 + sin(_anim_t * 20.0) * 24.0
			_keeper_arm_r.rotation_degrees.z = -18.0
		else:
			_keeper_arm_r.rotation_degrees.x = lerpf(_keeper_arm_r.rotation_degrees.x, 0.0, delta * 8.0)
			_keeper_arm_r.rotation_degrees.z = lerpf(_keeper_arm_r.rotation_degrees.z, 0.0, delta * 8.0)

	# Kipas angin (.glb) berputar
	if _fan_root != null and _fan_root.visible and _fan_blades != null:
		_fan_blades.rotation.z += delta * 9.5

	# Lalu lintas 3D (.glb Angkot & Motor)
	if _angkot != null:
		_angkot.position.x += delta * 4.2
		if _angkot.position.x > 19.0:
			_angkot.position.x = -19.0
	if _motor != null:
		_motor.position.x -= delta * 6.4
		if _motor.position.x < -19.0:
			_motor.position.x = 19.0

	# Pencahayaan dinamis & aspal basah saat hujan
	var raining := GameState.weather == "Hujan"
	if _road_mat != null:
		_road_mat.roughness = 0.26 if raining else 0.9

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

	# Gerakkan & animasikan pelanggan 3D (.glb Pixar)
	var to_remove: Array = []
	for uid in _customers_3d.keys():
		var info: Dictionary = _customers_3d[uid]
		var n: Node3D = info["node"]
		var head = info["head"]
		var eyes = info["eyes"]
		var umb = info["umbrella"]
		var leg_l = info["leg_l"]
		var leg_r = info["leg_r"]
		var arm_l = info["arm_l"]
		var arm_r = info["arm_r"]
		if umb != null:
			umb.visible = raining

		if eyes != null:
			info["blink_t"] = float(info["blink_t"]) - delta
			if float(info["blink_t"]) <= 0.0:
				info["blink_t"] = randf_range(2.2, 4.5)
			eyes.scale.y = 0.12 if float(info["blink_t"]) < 0.12 else 1.0

		var target: Vector3 = info["target"]
		var diff := target - n.position
		var dist := diff.length()
		if dist > 0.06:
			var step := minf(dist, delta * 2.8)
			n.position += diff.normalized() * step
			var swing := sin(_anim_t * 10.5 + float(info["phase"]))
			n.position.y = 0.14 + absf(swing) * 0.055
			if leg_l != null:
				leg_l.rotation_degrees.x = swing * 28.0
			if leg_r != null:
				leg_r.rotation_degrees.x = -swing * 28.0
			if arm_l != null:
				arm_l.rotation_degrees.x = -swing * 22.0
			if arm_r != null:
				arm_r.rotation_degrees.x = swing * 22.0
			if head != null:
				head.rotation_degrees.y = sin(_anim_t * 2.0 + float(info["phase"])) * 6.0
			var look_target := Vector3(target.x, n.position.y, target.z)
			if n.position.distance_to(look_target) > 0.05:
				n.look_at(look_target, Vector3.UP)
		else:
			n.position.y = 0.14 + sin(_anim_t * 3.2 + float(info["phase"])) * 0.018
			if leg_l != null:
				leg_l.rotation_degrees.x = lerpf(leg_l.rotation_degrees.x, 0.0, delta * 10.0)
			if leg_r != null:
				leg_r.rotation_degrees.x = lerpf(leg_r.rotation_degrees.x, 0.0, delta * 10.0)
			if arm_l != null:
				arm_l.rotation_degrees.x = lerpf(arm_l.rotation_degrees.x, 0.0, delta * 10.0)
			if arm_r != null:
				arm_r.rotation_degrees.x = lerpf(arm_r.rotation_degrees.x, -14.0 if raining else 0.0, delta * 10.0)
			if head != null:
				head.rotation_degrees.y = sin(_anim_t * 1.8 + float(info["phase"])) * 10.0
			if bool(info["leaving"]):
				to_remove.append(uid)
			else:
				n.look_at(Vector3(0.55, n.position.y, 0.8), Vector3.UP)

	for uid in to_remove:
		if _customers_3d.has(uid):
			_customers_3d[uid]["node"].queue_free()
			_customers_3d.erase(uid)
