class_name Environment3D
extends RefCounted

static func build_environment(parent: Node3D) -> Dictionary:
	# Rumput & trotoar bertekstur
	MeshKit3D.add_box(parent, Vector3(40, 0.2, 34), Vector3(0, -0.1, 2), MeshKit3D.mat(Color("#5A8C3C")))
	var trotoar_mat := MeshKit3D.tex_mat("res://assets/textures/porch_tile.png", Vector3(6.0, 2.6, 1.0), Color("#EAD7BC"), 0.85)
	MeshKit3D.add_box(parent, Vector3(16.5, 0.14, 6.4), Vector3(0.4, 0.07, 1.35), trotoar_mat)

	# Jalan aspal bertekstur
	var road_mat := MeshKit3D.tex_mat("res://assets/textures/asphalt_road.png", Vector3(8.0, 2.0, 1.0), Color.WHITE, 0.9)
	MeshKit3D.add_box(parent, Vector3(42, 0.1, 7.0), Vector3(0, 0.02, 7.9), road_mat)

	# Kanstin hitam-putih & zebra cross
	var mat_w := MeshKit3D.mat(Color("#F5F5F5"))
	var mat_b := MeshKit3D.mat(Color("#202428"))
	for i in range(-12, 14):
		MeshKit3D.add_box(parent, Vector3(0.96, 0.24, 0.36), Vector3(float(i) * 1.0, 0.12, 4.55), mat_w if i % 2 == 0 else mat_b)
	for i in range(4):
		MeshKit3D.add_box(parent, Vector3(0.48, 0.04, 2.3), Vector3(-2.7 + float(i) * 0.98, 0.08, 6.25), mat_w)
	for m in range(-9, 10, 2):
		MeshKit3D.add_box(parent, Vector3(1.1, 0.03, 0.16), Vector3(float(m) * 1.8, 0.08, 7.9), MeshKit3D.mat(Color("#FFEE58")))

	# Masjid Kampung (.glb) & pagar putih
	GlbLoader.spawn(parent, "res://assets/models/masjid_kampung.glb", Vector3(7.7, 0.0, -1.6))
	var mosque_plain := MeshKit3D.mat(Color("#F3EFE6"))
	MeshKit3D.add_box(parent, Vector3(6.8, 1.35, 0.28), Vector3(7.7, 0.68, 2.25), mosque_plain)
	MeshKit3D.add_box(parent, Vector3(0.42, 1.65, 0.42), Vector3(4.35, 0.82, 2.25), mosque_plain)

	# Pagar besi kiri & lampu jalan
	var iron := MeshKit3D.mat(Color("#22272C"), 0.4, 0.6)
	MeshKit3D.add_box(parent, Vector3(5.4, 0.12, 0.14), Vector3(-6.9, 1.25, 1.25), iron)
	MeshKit3D.add_box(parent, Vector3(5.4, 0.12, 0.14), Vector3(-6.9, 0.35, 1.25), iron)
	for bar in range(10):
		MeshKit3D.add_box(parent, Vector3(0.08, 1.35, 0.08), Vector3(-9.3 + float(bar) * 0.54, 0.72, 1.25), iron)
	MeshKit3D.add_cyl(parent, 0.07, 0.09, 4.2, Vector3(4.6, 2.1, 4.2), iron)
	MeshKit3D.add_box(parent, Vector3(0.8, 0.08, 0.08), Vector3(4.25, 4.15, 4.2), iron)
	var street_bulb := MeshKit3D.add_sphere(parent, 0.16, Vector3(3.9, 4.05, 4.2), MeshKit3D.mat(Color("#FFF59D"), 0.2, 0.0, 1.0, Color("#FFD54F")))

	# Pohon Tropis (.glb)
	var tree_spots := [Vector3(-5.1, 0.0, -2.2), Vector3(-5.9, 0.0, 2.65), Vector3(5.1, 0.0, 3.15), Vector3(6.2, 0.0, 3.45)]
	for tp in tree_spots:
		GlbLoader.spawn(parent, "res://assets/models/pohon_tropis.glb", tp)

	# Kendaraan 3D melintas (.glb)
	var angkot := GlbLoader.spawn(parent, "res://assets/models/angkot_biru.glb", Vector3(-16.0, 0.1, 6.7))
	var motor := GlbLoader.spawn(parent, "res://assets/models/motor_warung.glb", Vector3(16.0, 0.1, 9.0), Vector3(0, 180, 0))

	return {
		"road_mat": road_mat,
		"street_bulb": street_bulb,
		"angkot": angkot,
		"motor": motor,
	}
