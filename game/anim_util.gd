# Characters with their original animations: the rigged glTF model (skeleton + skinned mesh) and the bone
# keyframes ue2godot exported from each Unreal AnimSequence, turned into Godot Animations at run time.
extends RefCounted
class_name AnimUtil

static var _anim_cache := {}    # json path -> parsed dictionary
static var _scene_cache := {}   # glb path -> PackedScene
static var _all_anims := []     # every exported animation (res:// json paths)

# every exported animation file (".json" or, in an export, still ".json": JSON files are copied as-is)
static func all_anims() -> Array:
	if _all_anims.is_empty(): _walk("res://assets/anims", _all_anims)
	return _all_anims

static func _walk(dir: String, out: Array):
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".json"): out.append(dir + "/" + f)
	for d in DirAccess.get_directories_at(dir): _walk(dir + "/" + d, out)

# find an animation by (part of) its file name, preferring a folder hint ("anims/spongebob", "npcs/fish_h")
static func find(name_part: String, folder_hint := "") -> String:
	var best := ""
	for p in all_anims():
		var base = p.get_file().get_basename()
		if base.to_lower() == name_part.to_lower() and (folder_hint == "" or p.contains(folder_hint)): return p
	for p in all_anims():
		var base = p.get_file().get_basename()
		if base.to_lower().contains(name_part.to_lower()) and (folder_hint == "" or p.contains(folder_hint)):
			if best == "" or base.length() < best.get_file().get_basename().length(): best = p
	return best

static func data(json_path: String):
	if not _anim_cache.has(json_path):
		_anim_cache[json_path] = JSON.parse_string(FileAccess.get_file_as_string(json_path)) if json_path != "" else null
	return _anim_cache[json_path]

# the rigged model with an AnimationPlayer called "Anim" holding the named animations ({"idle": json, ...})
static func character(glb: String, anims: Dictionary, loop := {}) -> Node3D:
	if not _scene_cache.has(glb):
		if not ResourceLoader.exists(glb): return null
		_scene_cache[glb] = load(glb)
	var inst: Node3D = _scene_cache[glb].instantiate()
	var sks = inst.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty(): return inst
	var sk: Skeleton3D = sks[0]
	var ap = AnimationPlayer.new(); ap.name = "Anim"
	var lib = AnimationLibrary.new()
	for k in anims:
		var d = data(anims[k])
		if d == null: continue
		lib.add_animation(k, make_animation(d, sk, inst, loop.get(k, true)))
	ap.add_animation_library("", lib)
	inst.add_child(ap)
	_pin_rigid_parts(inst, sk)
	_seat_parts(inst, glb)
	return inst

# Parts of a character that aren't skinned (SpongeBob's hat) ride on the nearest bone, as they would on its socket
static func _pin_rigid_parts(inst: Node3D, sk: Skeleton3D):
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		if mi.skin != null or mi.get_parent() is BoneAttachment3D: continue
		var c_local = _xf_to(mi, inst) * mi.get_aabb().get_center()
		var best = -1; var bd = 1e20
		for b in sk.get_bone_count():
			var bp = _xf_to(sk, inst) * sk.get_bone_global_rest(b).origin
			var dd = bp.distance_to(c_local)
			if dd < bd: bd = dd; best = b
		if best < 0: continue
		var att = BoneAttachment3D.new(); att.bone_name = sk.get_bone_name(best); sk.add_child(att)
		var bone_xf = _xf_to(sk, inst) * sk.get_bone_global_rest(best)
		var keep = bone_xf.affine_inverse() * _xf_to(mi, inst)
		mi.get_parent().remove_child(mi); att.add_child(mi); mi.transform = keep

# SpongeBob's hat is a separate shell in his mesh whose brim only grazes the top of his head, so in game it reads as
# floating; it is lowered onto the sponge (every vertex above the head's top, which is the hat and nothing else)
const SEAT := {"spongebob_drunk_bind": [0.0900, -0.0032]}
static var _seated := {}

static func _seat_parts(inst: Node3D, glb: String):
	var key = glb.get_file().get_basename()
	if not SEAT.has(key): return
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var src: Mesh = mi.mesh
		if src == null: continue
		if not _seated.has(src):
			var out = ArrayMesh.new()
			for si in src.get_surface_count():
				var arr = src.surface_get_arrays(si)
				var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				for i in v.size():
					if v[i].y > SEAT[key][0]: v[i].y += SEAT[key][1]
				arr[Mesh.ARRAY_VERTEX] = v
				var fmt = src.surface_get_format(si) & ~Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
				out.add_surface_from_arrays(src.surface_get_primitive_type(si), arr, [], {}, fmt)
				out.surface_set_material(si, src.surface_get_material(si))
			_seated[src] = out
		mi.mesh = _seated[src]

# the level's own material for the character's mesh (the snow fish's mesh has no material of its own, only the one
# its actor sets), applied when the mesh's surface has no texture
static func apply_mats(model: Node, mats) -> void:
	if model == null or not (mats is Array) or mats.is_empty(): return
	var t = str(mats[0].get("tex", "")) if mats[0] is Dictionary else ""
	if t == "" or t == "<null>": return
	var p = "res://assets/tex/" + t.trim_prefix("/") + ".png"
	if not ResourceLoader.exists(p): return
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var cur = mi.mesh.surface_get_material(0) if mi.mesh and mi.mesh.get_surface_count() > 0 else null
		if cur is BaseMaterial3D and cur.albedo_texture != null: continue
		var m = StandardMaterial3D.new(); m.albedo_texture = load(p); m.roughness = 1.0
		mi.material_override = m

static func _xf_to(n: Node3D, root: Node3D) -> Transform3D:   # n's transform relative to root, without needing the scene tree
	var t = Transform3D.IDENTITY; var cur: Node = n
	while cur != null and cur != root:
		if cur is Node3D: t = cur.transform * t
		cur = cur.get_parent()
	return t

static func make_animation(d: Dictionary, sk: Skeleton3D, base: Node, looped := true) -> Animation:
	var a = Animation.new(); var fps = max(1.0, float(d["fps"])); var n = int(d["frames"])
	a.length = max(0.1, (n - 1) / fps) if n > 1 else 0.1
	a.loop_mode = Animation.LOOP_LINEAR if looped else Animation.LOOP_NONE
	var skp = str(base.get_path_to(sk))
	for bone in d["tracks"]:
		var bi = sk.find_bone(bone)
		if bi < 0: bi = sk.find_bone(str(bone).validate_node_name())
		if bi < 0: continue
		var tr = d["tracks"][bone]; var path = NodePath(skp + ":" + sk.get_bone_name(bi))
		# the fish share one skeleton but not one build: bones keep this mesh's own lengths, and only the
		# root-most moving bone takes the animation's movement (as an offset), so no mesh is pulled out of shape
		var rest: Transform3D = sk.get_bone_rest(bi)
		var is_root = sk.get_bone_parent(bi) < 0 or not d["tracks"].has(sk.get_bone_name(sk.get_bone_parent(bi)))
		var tp = a.add_track(Animation.TYPE_POSITION_3D); a.track_set_path(tp, path)
		var trr = a.add_track(Animation.TYPE_ROTATION_3D); a.track_set_path(trr, path)
		var P = tr["p"]; var R = tr["r"]
		var p0 = Vector3(P[0], P[1], P[2]) if P.size() >= 3 else Vector3.ZERO
		var k = rest.origin.length() / max(p0.length(), 1e-6) if is_root and p0.length() > 1e-4 else 1.0
		for f in range(min(n, R.size() / 4)):
			var t = f / fps
			var pos = Vector3(P[f * 3], P[f * 3 + 1], P[f * 3 + 2])
			a.position_track_insert_key(tp, t, rest.origin + (pos - p0) * k if is_root else rest.origin)
			a.rotation_track_insert_key(trr, t, Quaternion(R[f * 4], R[f * 4 + 1], R[f * 4 + 2], R[f * 4 + 3]).normalized())
	return a

static func play(model: Node, name: String, blend := 0.2, speed := 1.0):
	if model == null: return
	var ap: AnimationPlayer = model.get_node_or_null("Anim")
	if ap == null or not ap.has_animation(name): return
	if ap.current_animation == name and ap.is_playing(): return
	ap.play(name, blend, speed)

static func length(model: Node, name: String) -> float:
	var ap: AnimationPlayer = model.get_node_or_null("Anim") if model else null
	return ap.get_animation(name).length if ap and ap.has_animation(name) else 1.0

# Unreal transforms from the level JSON (already in Godot axes and metres)
static func xf(x) -> Transform3D:
	var r = x["rot"]; var s = x["scale"]
	return Transform3D(Basis(Quaternion(r[0], r[1], r[2], r[3]).normalized()).scaled_local(Vector3(s[0], s[1], s[2])), Vector3(x["pos"][0], x["pos"][1], x["pos"][2]))

# an Unreal camera or light's transform, turned so Godot's -Z looks along Unreal's +X
static func view_xf(x) -> Transform3D:
	var t = xf(x)
	return Transform3D(t.basis.orthonormalized() * Basis(Vector3.UP, -PI / 2), t.origin)
