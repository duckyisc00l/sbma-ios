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
	return inst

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
		var tp = a.add_track(Animation.TYPE_POSITION_3D); a.track_set_path(tp, path)
		var trr = a.add_track(Animation.TYPE_ROTATION_3D); a.track_set_path(trr, path)
		var P = tr["p"]; var R = tr["r"]
		for f in range(min(n, R.size() / 4)):
			var t = f / fps
			a.position_track_insert_key(tp, t, Vector3(P[f * 3], P[f * 3 + 1], P[f * 3 + 2]))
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
	return Transform3D(Basis(Quaternion(r[0], r[1], r[2], r[3]).normalized()).scaled(Vector3(s[0], s[1], s[2])), Vector3(x["pos"][0], x["pos"][1], x["pos"][2]))

# an Unreal camera or light's transform, turned so Godot's -Z looks along Unreal's +X
static func view_xf(x) -> Transform3D:
	var t = xf(x)
	return Transform3D(t.basis.orthonormalized() * Basis(Vector3.UP, -PI / 2), t.origin)
