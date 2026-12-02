# Build res://level.tscn from the Unreal level exported by ue2godot (skill step X4).
# Run in CI: godot --headless --path game --script res://tools/build_level.gd -- res://level.json
# Every Unreal actor becomes a Node3D named "A_<actor name>" holding its models, lights and collision, so the
# game logic (game.gd) can show, hide, move or remove a whole actor the way the original level script does.
extends SceneTree

# actors whose parts never collide (pickups, characters, the player's own gun, effects)
const NO_COLLISION := ["meth_bag", "fish_h", "frendly_normalfish", "ThirdPersonCharacter", "Sedan", "triggerbox", "TriggerBox", "cratee", "BP_GoodSky", "SkeletalMeshActor", "Emitter", "ending_3character"]
var cache := {}   # glb path -> [[mesh, transform relative to the glb root], ...]

func _init():
	var args = OS.get_cmdline_user_args()
	var data = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	var root = Node3D.new(); root.name = "Level"
	var actors := {}
	var placed := 0; var missing := {}; var shapes := 0
	for m in data["meshes"]:
		if m.has("box") or m.has("cam"): continue   # trigger boxes and cameras: game.gd reads them from the level JSON
		if m.has("light"):   # a Blueprint actor's own light (SpongeBob's glow, the patties' spotlights)
			var la = _actor_node(root, actors, str(m.get("actor", "none")))
			var lt: Light3D
			if str(m["light"]).contains("Spot"):
				var sp = SpotLight3D.new(); sp.spot_range = 6.0; sp.spot_angle = 35.0; lt = sp
			else:
				var om = OmniLight3D.new(); om.omni_range = 4.0; lt = om
			lt.light_energy = 0.6; lt.name = str(m["name"]).validate_node_name()   # live lights kept soft (median ~0.6)
			var lx = _xf(m["xf"]); lt.transform = Transform3D(lx.basis.orthonormalized() * Basis(Vector3.UP, -PI / 2), lx.origin)
			lt.visible = bool(m.get("visible", true)); la.add_child(lt); lt.owner = root
			continue
		var path = "res://assets/meshes/" + str(m["mesh"]).trim_prefix("/")
		if not ResourceLoader.exists(path): missing[path] = true; continue
		var actor = str(m.get("actor", "none"))
		var an = _actor_node(root, actors, actor)
		var xf = m["xf"]
		var inst = Node3D.new(); inst.name = str(m["name"]).validate_node_name()
		inst.transform = _xf(xf)
		an.add_child(inst, true); inst.owner = root
		var visible = bool(m.get("visible", true))
		var skel = bool(m.get("skel", false))
		var collide = not skel and not _no_collision(actor)
		var mats = m.get("mats", [])
		var anim_json = _anim_path(m.get("anim"))
		if skel and anim_json != "":
			# a character playing its animation: the whole rigged model plus an AnimationPlayer looping it
			var ch = _animated(path, anim_json, root)
			if ch:
				inst.add_child(ch); ch.owner = root; _own(ch, root)   # the model's own root too, or nothing of it is saved
				for mi in ch.find_children("*", "MeshInstance3D", true, false): _materials(mi, mats)
				inst.visible = bool(m.get("visible", true)); inst.set_meta("skel", true); placed += 1
				continue
		for pair in _meshes(path):
			var mi = MeshInstance3D.new(); mi.mesh = pair[0]; mi.transform = pair[1]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if skel else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			inst.add_child(mi); mi.owner = root
			_materials(mi, mats)
			if not skel: _lightmap(mi, m.get("lm"))
			if collide:
				var body = StaticBody3D.new(); body.name = "Body"
				var cs = CollisionShape3D.new(); cs.shape = mi.mesh.create_trimesh_shape()
				body.add_child(cs); mi.add_child(body); body.owner = root; cs.owner = root; shapes += 1
				if not visible: body.collision_layer = 0   # hidden in game: no collision until the level script shows it
		inst.visible = visible
		if skel: inst.set_meta("skel", true)
		placed += 1
	# Unreal's terrain (landscape): one mesh, placed at the landscape actor, scaled to metres
	for l in data.get("landscapes", []):
		var p = "res://assets/meshes/" + str(l["path"]).split(":")[0].split(".")[0].trim_prefix("/") + "/" + str(l["path"]).split(".")[-1] + ".glb"
		p = p.replace("res://assets/meshes/" + str(l["path"]).split(".")[0], "")
		var found = _find("res://assets/meshes", "Landscape")
		if found == "": print("LANDSCAPE: glb not found"); continue
		var land = Node3D.new(); land.name = "A_Landscape"; root.add_child(land); land.owner = root
		var aabb := AABB()
		for pair in _meshes(found):
			var mi = MeshInstance3D.new(); mi.mesh = pair[0]; mi.transform = pair[1]
			land.add_child(mi); mi.owner = root
			aabb = aabb.merge(pair[1] * mi.mesh.get_aabb())
		var t = _xf(l)
		# the glb's size against the landscape's real size (components x quads x actor scale): scale it to fit
		var s = 1.0
		if aabb.size.x < 50.0: s = 100.0      # exported in hundredths
		elif aabb.size.x > 2000.0: s = 0.01   # exported in centimetres
		land.transform = Transform3D(t.basis.orthonormalized().scaled(Vector3(s, s, s)), t.origin)
		var sand = StandardMaterial3D.new(); sand.albedo_color = Color(0.86, 0.78, 0.55); sand.roughness = 1.0
		for mi in land.get_children():
			for i in mi.mesh.get_surface_count(): mi.set_surface_override_material(i, sand)
			var body = StaticBody3D.new(); var cs = CollisionShape3D.new(); cs.shape = mi.mesh.create_trimesh_shape()
			body.add_child(cs); mi.add_child(body); body.owner = root; cs.owner = root
		print("LANDSCAPE: %s aabb %s scale %s -> world %s" % [found, aabb, s, land.transform * aabb])
	# BSP brush geometry: the house's walls, floors and ceilings
	var bsp_root = Node3D.new(); bsp_root.name = "A_BSP"; root.add_child(bsp_root); bsp_root.owner = root
	var tris := 0
	for g in data.get("bsp", []):
		var p: Array = g["p"]; var uv: Array = g["uv"]; var nn: Array = g["n"]; var luv: Array = g.get("luv", [])
		if p.size() < 9: continue
		var st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(p.size() / 3):
			st.set_normal(Vector3(nn[i * 3], nn[i * 3 + 1], nn[i * 3 + 2]))
			st.set_uv(Vector2(uv[i * 2], uv[i * 2 + 1]))
			if luv.size() > i * 2 + 1: st.set_uv2(Vector2(luv[i * 2], luv[i * 2 + 1]))
			st.add_vertex(Vector3(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]))
		st.generate_tangents()
		var mi = MeshInstance3D.new(); mi.mesh = st.commit(); bsp_root.add_child(mi); mi.owner = root
		var info = g.get("mat")
		var mats = [info] if info != null else []
		_materials(mi, mats)
		if mi.get_surface_override_material(0) == null:
			var grey = StandardMaterial3D.new(); grey.albedo_color = Color(0.7, 0.68, 0.62); grey.cull_mode = BaseMaterial3D.CULL_DISABLED
			mi.set_surface_override_material(0, grey)
		_lightmap(mi, g.get("lm"))
		var body = StaticBody3D.new(); var cs = CollisionShape3D.new(); var shape = mi.mesh.create_trimesh_shape()
		shape.backface_collision = true; cs.shape = shape
		body.add_child(cs); mi.add_child(body); body.owner = root; cs.owner = root
		tris += p.size() / 9
	print("BSP: %d triangles in %d materials" % [tris, bsp_root.get_child_count()])
	# invisible walls (BlockingVolume brushes are 2 m cubes scaled by the actor)
	for o in data.get("objects", []):
		if o["cls"] == "BlockingVolume":
			var an = _actor_node(root, actors, o["name"])
			var body = StaticBody3D.new(); body.name = "Wall"
			var cs = CollisionShape3D.new(); var box = BoxShape3D.new()
			var sc = o["scale"]; box.size = Vector3(abs(sc[0]), abs(sc[1]), abs(sc[2])) * 2.0
			cs.shape = box; body.add_child(cs)
			var q = o["rot"]; body.transform = Transform3D(Basis(Quaternion(q[0], q[1], q[2], q[3]).normalized()), _v(o["pos"]))
			an.add_child(body); body.owner = root; cs.owner = root
			if o["name"] == "BlockingVolume8_6": body.collision_layer = 0   # the level script turns this one on later
	# lights (their brightness isn't exported: use moderate defaults)
	var nl := 0
	if lm_stats["lit"] > 100: data["lights"] = []   # static lights are baked into the lightmaps
	for l in data.get("lights", []):
		var an = _actor_node(root, actors, str(l.get("actor", l["name"])))
		var lt: Light3D
		match l["kind"]:
			"PointLight": var o = OmniLight3D.new(); o.omni_range = 8.0; lt = o; lt.light_energy = 0.6
			"SpotLight": var sp = SpotLight3D.new(); sp.spot_range = 12.0; sp.spot_angle = 40.0; lt = sp; lt.light_energy = 0.75
			_: continue
		lt.light_color = Color(1.0, 0.86, 0.7)
		var t = _xf(l["xf"]); lt.transform = Transform3D(t.basis.orthonormalized() * Basis(Vector3.UP, -PI / 2), t.origin)
		an.add_child(lt); lt.owner = root; nl += 1
	root.set_meta("lightmapped", lm_stats["lit"])
	var scene = PackedScene.new(); scene.pack(root)
	var out_path = args[1] if args.size() > 1 else "res://level.tscn"
	ResourceSaver.save(scene, out_path)
	print("MATERIALS: ", mat_stats)
	lm_stats["materials"] = lm_mats.size()
	print("LIGHTMAPS: ", lm_stats)
	print("ANIMATIONS: ", anim_stats)
	print("LEVEL BUILT: placed %d meshes, %d actors, %d collision shapes, %d lights, missing %d files" % [placed, actors.size(), shapes, nl, missing.size()])
	for k in missing.keys().slice(0, 10): print("  missing ", k)
	quit()

# The level gives many parts their own material (walls, floors, props on Unreal's basic cube): use the
# material's base colour texture (or colour) when the glTF's own material has no texture of its own.
var matcache := {}
var mat_stats := {"tex": 0, "col": 0, "kept": 0, "none": 0}
func _materials(mi: MeshInstance3D, mats: Array):
	for i in mi.mesh.get_surface_count():
		var info = mats[i] if i < mats.size() else null
		var own = mi.mesh.surface_get_material(i)
		var own_tex = own is BaseMaterial3D and own.albedo_texture != null
		if info == null:
			mat_stats["kept" if own_tex else "none"] += 1
			if own is BaseMaterial3D: mi.set_surface_override_material(i, _two_sided(own))
			continue
		# different packages reuse material names ("02_-_Default"): key on the looks too
		var key = "%s|%s|%s" % [info.get("name", ""), info.get("tex"), info.get("col")]
		if not matcache.has(key):
			var m: StandardMaterial3D = null
			var t = info.get("tex")
			if t != null and t != "":
				var p = "res://assets/tex/" + str(t).trim_prefix("/") + ".png"
				if ResourceLoader.exists(p):
					m = StandardMaterial3D.new(); m.albedo_texture = load(p); m.resource_name = key
			if m == null and key == "WorldGridMaterial":
				m = StandardMaterial3D.new(); m.albedo_texture = _world_grid(); m.resource_name = key
			if m == null and info.get("col") != null:
				var c = info["col"]; m = StandardMaterial3D.new(); m.albedo_color = Color(c[0], c[1], c[2]).linear_to_srgb(); m.resource_name = key
			if m: m.roughness = 0.85; m.cull_mode = BaseMaterial3D.CULL_DISABLED   # Unreal draws these two-sided
			matcache[key] = m
		var mm = matcache[key]
		if mm and (not own_tex or mm.albedo_texture != null):
			mi.set_surface_override_material(i, mm); mat_stats["tex" if mm.albedo_texture else "col"] += 1
		else:
			mat_stats["kept" if own_tex else "none"] += 1
			if own is BaseMaterial3D: mi.set_surface_override_material(i, _two_sided(own))

# Unreal's default grey grid material (WorldGridMaterial), as a generated texture
var _grid_tex: Texture2D
func _world_grid() -> Texture2D:
	if _grid_tex: return _grid_tex
	var n = 256; var img = Image.create(n, n, true, Image.FORMAT_RGB8)
	for y in n:
		for x in n:
			var v = 0.40
			if x % 32 == 0 or y % 32 == 0: v = 0.33
			if x < 2 or y < 2 or x >= n - 2 or y >= n - 2: v = 0.26
			img.set_pixel(x, y, Color(v, v, v))
	img.generate_mipmaps()
	_grid_tex = ImageTexture.create_from_image(img); return _grid_tex

# ---- character animations (exported per bone by ue2godot) ----
var anim_stats := {"characters": 0, "tracks": 0, "missing_bones": 0}
static func _anim_path(a) -> String:
	if a == null or str(a) == "" or str(a) == "None": return ""
	var t = str(a)
	if t.contains("'"): t = t.split("'")[1]
	t = t.split(".")[0]
	var p = "res://assets/anims/" + t + ".json"
	return p if FileAccess.file_exists(p) else ""

func _own(n: Node, root: Node):
	for c in n.get_children():
		c.owner = root; _own(c, root)

func _animated(glb: String, anim_json: String, root: Node) -> Node3D:
	var inst: Node3D = (load(glb) as PackedScene).instantiate()
	inst.scene_file_path = ""
	var sks = inst.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty(): inst.free(); return null
	var sk: Skeleton3D = sks[0]
	var a = make_animation(JSON.parse_string(FileAccess.get_file_as_string(anim_json)), sk, inst)
	var ap = AnimationPlayer.new(); ap.name = "Anim"
	var lib = AnimationLibrary.new(); lib.add_animation("play", a); ap.add_animation_library("", lib)
	ap.autoplay = "play"; inst.add_child(ap)
	anim_stats["characters"] += 1
	return inst

# Build a looping Animation from the exported bone keyframes for a skeleton inside `base`
func make_animation(d: Dictionary, sk: Skeleton3D, base: Node) -> Animation:
	var a = Animation.new(); var fps = max(1.0, float(d["fps"])); var n = int(d["frames"])
	a.length = max(0.1, (n - 1) / fps) if n > 1 else 0.1
	a.loop_mode = Animation.LOOP_LINEAR
	var skp = str(base.get_path_to(sk))
	for bone in d["tracks"]:
		var bi = sk.find_bone(bone)
		if bi < 0: bi = sk.find_bone(str(bone).validate_node_name())
		if bi < 0: anim_stats["missing_bones"] += 1; continue
		var tr = d["tracks"][bone]; var path = NodePath(skp + ":" + sk.get_bone_name(bi))
		var tp = a.add_track(Animation.TYPE_POSITION_3D); a.track_set_path(tp, path)
		var trr = a.add_track(Animation.TYPE_ROTATION_3D); a.track_set_path(trr, path)
		var P = tr["p"]; var R = tr["r"]
		for f in range(min(n, R.size() / 4)):
			var t = f / fps
			a.position_track_insert_key(tp, t, Vector3(P[f * 3], P[f * 3 + 1], P[f * 3 + 2]))
			a.rotation_track_insert_key(trr, t, Quaternion(R[f * 4], R[f * 4 + 1], R[f * 4 + 2], R[f * 4 + 3]).normalized())
		anim_stats["tracks"] += 1
	return a

# ---- baked lighting (Unreal lightmaps) ----
var lm_shader: Shader = null
var lm_mats := {}
var lm_stats := {"lit": 0, "no_uv2": 0, "no_tex": 0}
func _lightmap(mi: MeshInstance3D, lm) -> bool:
	if lm == null: return false
	var p = "res://assets/tex/" + str(lm["tex"]).trim_prefix("/") + ".png"
	if not ResourceLoader.exists(p): lm_stats["no_tex"] += 1; return false
	for i in mi.mesh.get_surface_count():
		if not (mi.mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_TEX_UV2): lm_stats["no_uv2"] += 1; return false
	if lm_shader == null: lm_shader = load("res://shaders/lightmapped.gdshader")
	for i in mi.mesh.get_surface_count():
		var src = mi.get_surface_override_material(i)
		if src == null: src = mi.mesh.surface_get_material(i)
		var tex: Texture2D = null; var col = Color.WHITE
		if src is BaseMaterial3D: tex = src.albedo_texture; col = src.albedo_color
		var sc = lm["scale"]; var bi = lm["bias"]; var sv = lm["sv"]; var av = lm["av"]
		var key = "%s|%s|%s|%s|%s|%s|%s" % [tex.resource_path if tex else "", col, p, sc, bi, sv, av]
		if not lm_mats.has(key):
			var m = ShaderMaterial.new(); m.shader = lm_shader
			m.set_shader_parameter("albedo_color", col); m.set_shader_parameter("use_tex", tex != null)
			if tex: m.set_shader_parameter("albedo_tex", tex)
			m.set_shader_parameter("lightmap_tex", load(p))
			m.set_shader_parameter("lm_sb", Vector4(sc[0], sc[1], bi[0], bi[1]))
			m.set_shader_parameter("lm_s0", Vector4(sv[0][0], sv[0][1], sv[0][2], sv[0][3]))
			m.set_shader_parameter("lm_a0", Vector4(av[0][0], av[0][1], av[0][2], av[0][3]))
			m.set_shader_parameter("lm_s1", Vector4(sv[1][0], sv[1][1], sv[1][2], sv[1][3]))
			m.set_shader_parameter("lm_a1", Vector4(av[1][0], av[1][1], av[1][2], av[1][3]))
			lm_mats[key] = m
		mi.set_surface_override_material(i, lm_mats[key])
	lm_stats["lit"] += 1
	return true

var two := {}
func _two_sided(m: BaseMaterial3D) -> BaseMaterial3D:
	if not two.has(m):
		var d = m.duplicate(); d.cull_mode = BaseMaterial3D.CULL_DISABLED; two[m] = d
	return two[m]

func _actor_node(root, actors, actor):
	if actors.has(actor): return actors[actor]
	var n = Node3D.new(); n.name = ("A_" + actor).validate_node_name()
	root.add_child(n); n.owner = root; actors[actor] = n
	return n

func _no_collision(actor):
	for p in NO_COLLISION:
		if actor.begins_with(p): return true
	return false

func _meshes(path):
	if cache.has(path): return cache[path]
	var src = (load(path) as PackedScene).instantiate()
	var out = []
	for mi in src.find_children("*", "MeshInstance3D", true, false):
		var t = Transform3D.IDENTITY; var n = mi
		while n != null and n != src: t = n.transform * t; n = n.get_parent()
		out.append([mi.mesh, t])
	src.free()
	cache[path] = out
	return out

func _find(dir, name_part):
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".glb") and f.contains(name_part): return dir + "/" + f
	for d in DirAccess.get_directories_at(dir):
		var r = _find(dir + "/" + d, name_part)
		if r != "": return r
	return ""

static func _v(a): return Vector3(a[0], a[1], a[2])
static func _xf(x):
	var r = x["rot"]; var s = x["scale"]
	return Transform3D(Basis(Quaternion(r[0], r[1], r[2], r[3]).normalized()).scaled_local(Vector3(s[0], s[1], s[2])), _v(x["pos"]))
