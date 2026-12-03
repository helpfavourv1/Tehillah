class_name Actor
extends Node3D
## One footballer: the baked player model, its kit colours and its animation clips.

const MODEL := preload("res://assets/models/player.glb")

var model: Node3D
var skeleton: Skeleton3D
var anim: AnimationPlayer


func setup(kit_top: Variant, kit_shorts: Color, kit_socks: Color, skin_tint: Variant = null) -> void:
	model = MODEL.instantiate()
	add_child(model)
	skeleton = _find_skeleton(model)
	anim = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	for clip in ["stand", "gk_idle"]:
		if anim and anim.has_animation(clip):
			anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var src := mi.get_active_material(i) as StandardMaterial3D
			if src == null:
				continue
			var mat := src.duplicate() as StandardMaterial3D
			var n := src.resource_name
			if n == "Topmat" and kit_top is Color:
				mat.albedo_texture = null
				mat.albedo_color = kit_top
			elif n == "Bottommat" or n == "Shortsmat":
				mat.albedo_color = kit_shorts
			elif n == "Sockmat":
				mat.albedo_color = kit_socks
			elif n == "Bodymat" and skin_tint is Color:
				mat.albedo_color = skin_tint
			mat.roughness = max(mat.roughness, 0.55)
			mat.metallic = 0.0
			mi.set_surface_override_material(i, mat)


func play(clip: String, speed: float = 1.0, from: float = 0.0) -> void:
	if anim == null or not anim.has_animation(clip):
		push_warning("missing clip " + clip)
		return
	anim.play(clip, 0.12, speed)
	if from > 0.0:
		anim.seek(from, true)


func bone_world(name_part: String) -> Vector3:
	if skeleton == null:
		return global_position
	for i in skeleton.get_bone_count():
		if skeleton.get_bone_name(i).ends_with(name_part):
			return skeleton.global_transform * skeleton.get_bone_global_pose(i).origin
	return global_position


func _find_skeleton(root: Node) -> Skeleton3D:
	var found := root.find_children("*", "Skeleton3D", true, false)
	return found[0] as Skeleton3D if found.size() > 0 else null
