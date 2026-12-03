class_name WarungProps3D
extends RefCounted

static func build_warung(parent: Node3D) -> Dictionary:
	var w_root := Node3D.new()
	parent.add_child(w_root)

	# 1. Bangunan Warung Utama (.glb siap produksi)
	GlbLoader.spawn(w_root, "res://assets/models/warung_building.glb", Vector3.ZERO)

	# Papan nama dinamis Label3D di dinding papan merah
	var sign_label := Label3D.new()
	sign_label.text = GameState.warung_name.to_upper()
	sign_label.font_size = 56
	sign_label.modulate = Color("#FFF8E1")
	sign_label.outline_size = 8
	sign_label.position = Vector3(-3.62, 2.26, 0.65)
	sign_label.rotation_degrees = Vector3(0, -90, 0)
	sign_label.pixel_size = 0.0044
	w_root.add_child(sign_label)

	# 2. Properti Modular Warung (.glb siap produksi)
	GlbLoader.spawn(w_root, "res://assets/models/etalase_kaca.glb", Vector3(0.55, 0.12, 1.05))
	GlbLoader.spawn(w_root, "res://assets/models/kulkas_minuman.glb", Vector3(-2.45, 0.12, -1.85))
	GlbLoader.spawn(w_root, "res://assets/models/rak_barang.glb", Vector3(0.65, 0.12, -2.28))
	GlbLoader.spawn(w_root, "res://assets/models/kaleng_kerupuk.glb", Vector3(-0.92, 1.48, 1.08))
	GlbLoader.spawn(w_root, "res://assets/models/bangku_kayu.glb", Vector3(-2.4, 0.12, 1.5))

	# Galon Air & Tabung Gas LPG 3kg (.glb)
	GlbLoader.spawn(w_root, "res://assets/models/galon_air.glb", Vector3(3.25, 0.24, -1.68))
	GlbLoader.spawn(w_root, "res://assets/models/galon_air.glb", Vector3(3.25, 0.24, -0.96))
	GlbLoader.spawn(w_root, "res://assets/models/gas_lpg.glb", Vector3(3.25, 0.24, 0.05))
	GlbLoader.spawn(w_root, "res://assets/models/gas_lpg.glb", Vector3(3.25, 0.24, 0.74))

	# Lampu indikator Auto Melayani di etalase
	var auto_beacon := MeshKit3D.add_sphere(w_root, 0.13, Vector3(-1.26, 1.56, 1.46), MeshKit3D.mat(Color("#455A64")))

	# 3. Upgrade 3D (.glb)
	var fan_root := GlbLoader.spawn(w_root, "res://assets/models/kipas_angin.glb", Vector3(3.6, 2.4, 1.38))
	var fan_blades: Node3D = null
	if fan_root != null:
		var found_b := fan_root.find_child("FanBlades", true, false)
		if found_b is Node3D:
			fan_blades = found_b

	var qris_node := GlbLoader.spawn(w_root, "res://assets/models/stand_qris.glb", Vector3(1.92, 1.44, 1.32))
	var neon_node := MeshKit3D.add_box(w_root, Vector3(4.7, 0.32, 0.12), Vector3(0.4, 2.92, 3.0), MeshKit3D.mat(Color("#FFD54F"), 0.3, 0.0, 1.0, Color("#FFB300")))

	var canopy_node := Node3D.new()
	w_root.add_child(canopy_node)
	MeshKit3D.add_box(canopy_node, Vector3(6.9, 0.08, 1.7), Vector3(0.4, 2.72, 3.55), MeshKit3D.mat(Color("#1E88E5"), 0.5), Vector3(12, 0, 0))

	return {
		"sign_label": sign_label,
		"auto_beacon": auto_beacon,
		"fan_root": fan_root,
		"fan_blades": fan_blades,
		"qris_node": qris_node,
		"neon_node": neon_node,
		"canopy_node": canopy_node,
	}
