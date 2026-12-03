class_name GlbLoader
extends RefCounted

static var _scene_cache: Dictionary = {}

static func spawn(parent: Node3D, glb_path: String, pos: Vector3 = Vector3.ZERO, rot_deg: Vector3 = Vector3.ZERO, scale_v: Vector3 = Vector3.ONE) -> Node3D:
	var packed: PackedScene = null
	if _scene_cache.has(glb_path):
		packed = _scene_cache[glb_path]
	elif ResourceLoader.exists(glb_path):
		var res = load(glb_path)
		if res is PackedScene:
			packed = res
			_scene_cache[glb_path] = packed

	if packed == null:
		return null

	var inst := packed.instantiate()
	if inst is Node3D:
		inst.position = pos
		inst.rotation_degrees = rot_deg
		inst.scale = scale_v
		parent.add_child(inst)
		return inst
	inst.queue_free()
	return null
