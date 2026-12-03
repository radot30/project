class_name Characters3D
extends RefCounted

static func _extract_rig(root: Node3D) -> Dictionary:
	return {
		"node": root,
		"head": root.find_child("Head", true, false),
		"eyes": root.find_child("Eyes", true, false),
		"leg_l": root.find_child("Leg_L", true, false),
		"leg_r": root.find_child("Leg_R", true, false),
		"arm_l": root.find_child("Arm_L", true, false),
		"arm_r": root.find_child("Arm_R", true, false),
	}

static func build_keeper(parent: Node3D) -> Dictionary:
	var k := GlbLoader.spawn(parent, "res://assets/models/char_penjaga_pixar.glb", Vector3(0.65, 0.24, -0.15))
	if k == null:
		k = Node3D.new()
		k.position = Vector3(0.65, 0.24, -0.15)
		parent.add_child(k)
	return _extract_rig(k)

static func build_customer(customer_name: String, _shirt_col: Color) -> Dictionary:
	var lower_name := customer_name.to_lower()
	var glb_path := "res://assets/models/char_kantoran_pixar.glb"
	var scale_v := Vector3.ONE
	if lower_name.contains("nini") or lower_name.contains("ibu") or lower_name.contains("bu ") or lower_name.contains("mbak"):
		glb_path = "res://assets/models/char_ibu_hijab_pixar.glb"
	elif lower_name.contains("abah") or lower_name.contains("pak") or lower_name.contains("kang"):
		glb_path = "res://assets/models/char_bapak_sarung_pixar.glb"
	elif lower_name.contains("ojek"):
		glb_path = "res://assets/models/char_ojek_pixar.glb"
	elif lower_name.contains("sekolah"):
		glb_path = "res://assets/models/char_siswa_pixar.glb"
		scale_v = Vector3(0.84, 0.84, 0.84)

	var holder := Node3D.new()
	var model := GlbLoader.spawn(holder, glb_path, Vector3.ZERO, Vector3.ZERO, scale_v)
	var rig := _extract_rig(model if model != null else holder)
	rig["node"] = holder

	# Payung 3D (.glb) otomatis terbuka saat hujan
	var umb := GlbLoader.spawn(holder, "res://assets/models/payung_hujan.glb", Vector3(0.32, 1.15, 0.06))
	if umb != null:
		umb.visible = GameState.weather == "Hujan"
	rig["umbrella"] = umb
	return rig

static func attach_kresek(customer_root: Node3D) -> void:
	GlbLoader.spawn(customer_root, "res://assets/models/kresek_hitam.glb", Vector3(0.36, 0.48, 0.14))
