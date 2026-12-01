# The main level (ThirdPersonExampleMap) and its logic, rebuilt from the decompiled blueprints:
#   ThirdPersonCharacter (third-person SpongeBob: move, jump, punch, snort a meth bag = game speed x3 for 12 s and
#   -5 health, the stomp on Plankton), the level blueprint (nine talks with Mr Krabs, Squidward, Plankton, Sandy
#   and Patrick, each with its own camera and voice line; getting in and out of the boat car; Mr Krabs' call and
#   the ending menu), triggerbox2-10 (who you can talk to, and when), TriggerBox_Blueprint(_2) (doors that move you
#   inside/outside), meth_bag (pick-ups), cratee (the crate for Patrick), fish_h_* (the fish walking about; the
#   three thieves Sandy wants punched) and the UI widget (objectives, speech boxes, meth bags, thieves, health).
extends Node3D

const T = preload("res://texts.gd")
const WALK_SPEED := 6.0        # CharacterMovement MaxWalkSpeed 600 cm/s (template default)
const JUMP := 6.0              # JumpZVelocity 600 cm/s
const GRAVITY := 9.8
const ARM := 3.0               # CameraBoom TargetArmLength 300 cm
const CAR_SPEED := 18.0
const STORY := ["krabs1", "krabs2", "squidward1", "plankton", "squidward2", "sandy1", "sandy2", "patrick1", "patrick2"]
# each talk: who can start it (flag set by its trigger box), the camera, the voice line, the box it removes
const SCENES := {
	"krabs1": {"can": "CanTalkToMrKrab1", "cam": "CameraActor_1", "snd": "krabs1", "box": "triggerbox2_C"},
	"krabs2": {"can": "CanTalkToMrKrabs2", "cam": "CameraActor_1", "snd": "krabs2", "box": "triggerbox3_C"},
	"squidward1": {"can": "CanTalkToSquidward1", "cam": "CameraActor2_3", "snd": "squiddy1", "box": "triggerbox4_C"},
	"plankton": {"can": "CanTalkToPlankton", "cam": "CameraActor3_3", "snd": "planktonspeech", "box": "triggerbox5_C"},
	"squidward2": {"can": "CanTalkToSquiddy2", "cam": "CameraActor2_3", "snd": "squiddy2", "box": "triggerbox6_C"},
	"sandy1": {"can": "CanTalkToSandy1", "cam": "CameraActor4_3", "snd": "sandy_1", "box": "triggerbox7_C"},
	"sandy2": {"can": "CanTalkToSandy2", "cam": "CameraActor4_3", "snd": "sandy2", "box": "triggerbox8_C"},
	"patrick1": {"can": "CanTalkToPatrick1", "cam": "CameraActor5_3", "snd": "patrick1", "box": "triggerbox9_C"},
	"patrick2": {"can": "CanTalkToPatrick2", "cam": "CameraActor5_3", "snd": "patrick2", "box": "triggerbox10_C"},
}
const FISH := ["fish_h_beach_C", "frendly_normalfish_C", "fish_h_normall_C"]

var main
var level_scene: PackedScene = null
var data := {}
var objs := {}                 # actor name -> object entry from the level JSON
var cdo := {}                  # blueprint class defaults
var level: Node3D
var player: CharacterBody3D
var model: Node3D              # SpongeBob
var pivot: Node3D              # camera boom pivot (control rotation)
var arm: SpringArm3D
var cam: Camera3D
var scene_cam: Camera3D        # the talks' fixed cameras
var touch
var hud: Control
var hud_obj: Label
var hud_speech: Label
var hud_speech_box: Panel
var hud_count: Label
var hud_overdue: Label
var hud_health: ProgressBar
var hud_bags: Label

# ThirdPersonCharacter's variables
var f := {}                    # the story flags, by their original names (CanTalkTo..., IsIn...Cutscene, HasFinished...)
var meth_bags := 0.0
var full_health := 100.0
var current_health := 100.0
var thieves := 0
var punching := false
var stomping := false
var disable_movement := false
var game_speed := 1.0
var crate_taken := false
var krabs_call := false
# the boat car (Sedan)
var car: CharacterBody3D = null
var car_skel: Node3D = null
var in_car := false
var car_v := 0.0
var car_near := false
var triggers := []             # {actor, cls, xf (box centre), ext (half size), inside}
var bags := []                 # {node, pos, taken}
var crate := {}
var fish := []
var cam_yaw := 0.0
var cam_pitch := -0.2
var t0 := 0
var once := {}

func _ready():
	process_mode = Node.PROCESS_MODE_PAUSABLE
	t0 = Time.get_ticks_msec()
	data = JSON.parse_string(FileAccess.get_file_as_string("res://levels/main.json"))
	for o in data["objects"]: objs[o["name"]] = o
	var cj = JSON.parse_string(FileAccess.get_file_as_string("res://levels/cdo.json")) if FileAccess.file_exists("res://levels/cdo.json") else {}
	if cj is Dictionary: cdo = cj
	if level_scene == null: level_scene = load("res://levels/main.tscn")
	level = level_scene.instantiate(); add_child(level)
	main.glog("game: level instanced")
	main._environment(self)
	if int(level.get_meta("lightmapped", 0)) > 100: _baked_light()
	_player()
	_car()
	_pickups()
	_fish()
	_triggers()
	# the level's hidden-at-start actors (dead Plankton) stay hidden; the start objective shows
	_hud()
	touch = load("res://touch.gd").new(); touch.game = self; add_child(touch)
	main.play_music("Spongebob_-_Battle_for_Bikini_Bottom_music_-_Bikini_Bottom_Sand_Mountain")
	main.shot_t0 = Time.get_ticks_msec()
	t0 = Time.get_ticks_msec()
	main.glog("game: ready, player at %s, %d triggers, %d bags, %d fish" % [player.global_position, triggers.size(), bags.size(), fish.size()])
	_lab_setup()

func _baked_light():
	for c in get_children():
		if c is WorldEnvironment: c.environment.ambient_light_energy = 0.45
		if c is DirectionalLight3D: c.light_energy = 0.35

func _exit_tree():
	Engine.time_scale = 1.0

# ---------- SpongeBob ----------
func _player():
	var o = objs.get("ThirdPersonCharacter_167", {"pos": [178.8, 2.26, -0.7], "rot": [0, 0, 0, 1], "scale": [1, 1, 1]})
	player = CharacterBody3D.new(); player.name = "Player"
	var cs = CollisionShape3D.new(); var cap = CapsuleShape3D.new(); cap.radius = 0.42; cap.height = 1.92
	cs.shape = cap; player.add_child(cs)
	player.floor_snap_length = 0.3; player.floor_max_angle = deg_to_rad(50)
	add_child(player)
	var axf = AnimUtil.xf(o)
	player.global_position = axf.origin
	player.rotation.y = _yaw_of(axf.basis.orthonormalized() * Vector3(1, 0, 0))
	# the model: the character's inherited Mesh component, where the level put it relative to the actor
	var src = level.get_node_or_null(("A_" + o["name"]).validate_node_name())
	var mesh_entry = null
	for m in data["meshes"]:
		if m.get("actor", "") == o["name"] and m.get("skel", false): mesh_entry = m; break
	var sp = "anims/spongebob"
	var anims = {"idle": AnimUtil.find("idle", sp), "run": AnimUtil.find("run", sp), "jump": AnimUtil.find("s_Jumping_Up", sp),
		"fall": AnimUtil.find("s_Fall_A_Loop", sp), "land": AnimUtil.find("s_Jumping_Down", sp), "punch": AnimUtil.find("s_Punching", sp), "stomp": AnimUtil.find("s_Stomp", sp), "sit": AnimUtil.find("Sitting_Idle", sp)}
	main.glog("player anims: %s" % anims)
	if mesh_entry:
		model = AnimUtil.character("res://assets/meshes/" + str(mesh_entry["mesh"]).trim_prefix("/"), anims, {"punch": false, "stomp": false, "jump": false, "land": false})
	if model:
		var holder = Node3D.new(); holder.name = "Model"; player.add_child(holder)
		holder.transform = Transform3D(Basis(Vector3.UP, player.rotation.y), player.global_position).affine_inverse() * AnimUtil.xf(mesh_entry["xf"])
		holder.add_child(model)
		for mi in model.find_children("*", "MeshInstance3D", true, false): mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		AnimUtil.play(model, "idle")
	if src: src.queue_free()
	pivot = Node3D.new(); pivot.name = "CameraBoom"; add_child(pivot)
	arm = SpringArm3D.new(); arm.spring_length = ARM; arm.margin = 0.2
	var sph = SphereShape3D.new(); sph.radius = 0.2; arm.shape = sph
	pivot.add_child(arm); arm.add_excluded_object(player.get_rid())
	cam = Camera3D.new(); cam.fov = 90.0; cam.near = 0.05; cam.far = 1500.0; arm.add_child(cam); cam.current = true
	cam_yaw = player.rotation.y - PI / 2   # the camera looks along the character's forward

static func _yaw_of(d: Vector3) -> float:   # body yaw that turns local +X (Unreal forward) to face d
	return atan2(-d.z, d.x)

func look(rel: Vector2):
	if in_car: cam_yaw -= rel.x * 0.005; return
	cam_yaw -= rel.x * 0.006
	cam_pitch = clamp(cam_pitch - rel.y * 0.005, -1.2, 0.7)

func jump():
	if in_car or disable_movement or not player.is_on_floor(): return
	player.velocity.y = JUMP
	AnimUtil.play(model, "jump", 0.1)

# punch (left mouse): s_Punching for 1 s; fish touching SpongeBob while he punches take their Damage
func punch():
	if in_car or disable_movement or punching or not player.is_on_floor(): return
	punching = true
	AnimUtil.play(model, "punch", 0.1)
	await get_tree().create_timer(0.35, false).timeout
	var fwd = player.global_transform.basis.x
	for fi in fish:
		if fi["dead"] or not is_instance_valid(fi["body"]): continue
		var d = fi["body"].global_position - player.global_position; d.y = 0
		if d.length() < 1.7 and d.normalized().dot(fwd) > 0.0: _hit_fish(fi)
	await get_tree().create_timer(0.65, false).timeout
	punching = false

# "Use" (meth): snort one bag: game speed to 3 for 12 s, full health -5
func use_meth():
	if meth_bags < 1.0 or in_car: return
	meth_bags -= 1.0
	main.play_sound("meth_snort")
	game_speed = 3.0
	full_health -= 5.0
	await get_tree().create_timer(12.0, false).timeout
	game_speed = 1.0

# E: the level blueprint's E handlers all run on the same press
func use():
	if krabs_call:   # the call from Mr Krabs: E brings up the ending menu
		krabs_call = false
		hud.visible = false; touch.visible = false
		main.ending_menu()
		return
	if _car_toggle(): return
	var ended := false
	for s in STORY:
		if f.get("IsIn_" + s, false):
			_end_scene(s); ended = true
	if ended: return
	for s in STORY:
		if f.get(SCENES[s]["can"], false):
			if s == "krabs2" and meth_bags < 5.0: continue
			_start_scene(s); return

func _start_scene(s: String):
	var sc = SCENES[s]
	if s == "krabs2": meth_bags -= 5.0
	main.glog("story: start %s" % s)
	_scene_camera(sc["cam"])
	f["IsIn_" + s] = true
	disable_movement = true
	model.visible = false
	main.play_sound(sc["snd"])

func _end_scene(s: String):
	main.glog("story: end %s" % s)
	cam.current = true
	if scene_cam: scene_cam.queue_free(); scene_cam = null
	model.visible = true
	disable_movement = false
	f["IsIn_" + s] = false
	f["HasFinished_" + s] = true
	_destroy_box(SCENES[s]["box"])
	match s:
		"plankton":   # SpongeBob stomps him: dead Plankton shows, the standing one goes, a scream
			_show_actor("dedpanky"); _hide_actor("p_Idle_5")
			main.play_sound("plakton_scream")
			_stomp()
		"patrick1": _hide_actor("mr__k_Drunk_Idle_8")
		"patrick2":
			await get_tree().create_timer(5.0, false).timeout
			_mr_krabs_call()

func _stomp():
	await get_tree().create_timer(0.2, false).timeout
	stomping = true
	AnimUtil.play(model, "stomp", 0.1)
	await get_tree().create_timer(1.87, false).timeout
	stomping = false

func _mr_krabs_call():
	main.glog("story: Mr Krabs calls")
	krabs_call = true
	disable_movement = true
	main.play_sound("krabs3")
	_destroy_box("triggerbox10_C")

func _scene_camera(actor: String):
	if scene_cam: scene_cam.queue_free()
	scene_cam = Camera3D.new(); scene_cam.fov = 90.0; scene_cam.near = 0.05; scene_cam.far = 1500.0
	add_child(scene_cam)
	if objs.has(actor): scene_cam.global_transform = AnimUtil.view_xf(objs[actor])
	scene_cam.current = true

# ---------- the boat car (Sedan) ----------
func _car():
	var o = null
	for x in data["objects"]:
		if x["cls"] == "Sedan_C": o = x
	if o == null: return
	car = CharacterBody3D.new(); car.name = "Car"; add_child(car)
	var axf = AnimUtil.xf(o)
	car.global_transform = Transform3D(axf.basis.orthonormalized(), axf.origin)
	var cs = CollisionShape3D.new(); var box = BoxShape3D.new(); box.size = Vector3(4.2, 1.4, 2.0); cs.shape = box; cs.position.y = 0.6
	car.add_child(cs); car.collision_layer = 2
	if arm: arm.add_excluded_object(car.get_rid())
	var src = level.get_node_or_null(("A_" + o["name"]).validate_node_name())
	if src:
		for c in src.get_children():
			var g = c.global_transform; src.remove_child(c); car.add_child(c); c.global_transform = g
			if c.name == "SkeletalMesh": car_skel = c; c.visible = false
			for b in c.find_children("*", "StaticBody3D", true, false): b.queue_free()
	main.glog("car at %s, parts %d, skeletal %s (visible %s)" % [car.global_position, car.get_child_count(), car_skel != null, car_skel.visible if car_skel else false])

func _car_toggle() -> bool:
	if car == null: return false
	if in_car:   # out: SpongeBob back, 2.5 m to the car's side (Unreal Y - 250)
		in_car = false
		player.global_position = car.global_position + Vector3(0, 0.9, -2.5)
		player.visible = true; player.process_mode = Node.PROCESS_MODE_INHERIT
		player.collision_layer = 1; player.collision_mask = 1
		model.visible = true
		return true
	if car_near and not disable_movement:
		in_car = true
		AnimUtil.play(model, "sit", 0.2)
		player.collision_layer = 0; player.collision_mask = 0
		cam_yaw = _yaw_of(car.global_transform.basis.x) - PI / 2
		return true
	return false

# ---------- pick-ups: meth bags (spin, + 1 bag) and the crate ----------
func _pickups():
	for o in data["objects"]:
		if o["cls"] == "meth_bag_C":
			var n = level.get_node_or_null(("A_" + o["name"]).validate_node_name())
			bags.append({"node": n, "pos": AnimUtil.xf(o).origin, "taken": false})
		elif o["cls"] == "cratee_C":
			crate = {"node": level.get_node_or_null(("A_" + o["name"]).validate_node_name()), "pos": AnimUtil.xf(o).origin}

func _bags_tick(dt):
	for b in bags:
		if b["taken"]: continue
		if b["node"]: b["node"].rotate_y(dt * 1.5)   # Rotation_Speed
		if player.global_position.distance_to(b["pos"]) < 1.5 and not in_car:
			b["taken"] = true; meth_bags += 1.0
			main.play_sound("pick_up")
			if b["node"]: b["node"].visible = false
	if not crate.is_empty() and not crate_taken and f.get("HasFinished_patrick1", false) and player.global_position.distance_to(crate["pos"]) < 1.8:
		crate_taken = true
		if crate["node"]: crate["node"].visible = false
		main.glog("story: crate picked up")

# ---------- fish ----------
func _fish():
	var walk = AnimUtil.find("fish_h_anim", "npcs/fish_h")
	if walk == "": walk = AnimUtil.find("walk", "npcs")
	var death = AnimUtil.find("fish_h_death", "npcs")
	for o in data["objects"]:
		if not o["cls"] in FISH: continue
		var entry = null
		for m in data["meshes"]:
			if m.get("actor", "") == o["name"] and m.get("skel", false): entry = m; break
		var src = level.get_node_or_null(("A_" + o["name"]).validate_node_name())
		if entry == null: continue
		var axf = AnimUtil.xf(o)
		var body = CharacterBody3D.new(); body.name = o["name"]; add_child(body)
		body.global_position = axf.origin; body.rotation.y = _yaw_of(axf.basis.orthonormalized() * Vector3(1, 0, 0))
		body.collision_layer = 4; body.collision_mask = 1
		var cs = CollisionShape3D.new(); var cap = CapsuleShape3D.new(); cap.radius = 0.4; cap.height = 1.8; cs.shape = cap; body.add_child(cs)
		var m = AnimUtil.character("res://assets/meshes/" + str(entry["mesh"]).trim_prefix("/"), {"walk": walk, "death": death}, {"death": false})
		if m:
			var holder = Node3D.new(); body.add_child(holder)
			holder.transform = Transform3D(Basis(Vector3.UP, body.rotation.y), body.global_position).affine_inverse() * AnimUtil.xf(entry["xf"])
			holder.add_child(m)
			AnimUtil.play(m, "walk")
		if src: src.queue_free()
		var d = _cdo(o["cls"])
		fish.append({"body": body, "model": m, "home": axf.origin, "target": axf.origin, "wait": randf() * 2.0,
			"health": int(d.get("Health", "100")), "damage": int(d.get("Damage", "25")), "thief": o["cls"] == "fish_h_normall_C",
			"speed": float(d.get("CharacterMovement.MaxWalkSpeed", "200")) / 100.0, "dead": false})

func _cdo(cls: String) -> Dictionary:
	for k in cdo:
		if k.ends_with(":Default__" + cls): return cdo[k]
	return {}

func _hit_fish(fi):
	main.play_sound("punch_sound_effect")
	fi["health"] -= fi["damage"]
	main.glog("fish %s hit, health %d" % [fi["body"].name, fi["health"]])
	if fi["health"] <= 0 and not fi["dead"]:
		fi["dead"] = true
		AnimUtil.play(fi["model"], "death", 0.1)
		await get_tree().create_timer(5.0, false).timeout
		if fi["thief"]: thieves += 1
		if is_instance_valid(fi["body"]): fi["body"].queue_free()

func _fish_tick(dt):
	for fi in fish:
		var b = fi["body"]
		if not is_instance_valid(b) or fi["dead"]: continue
		var v = Vector3.ZERO
		if fi["wait"] > 0:
			fi["wait"] -= dt
		else:
			var d = fi["target"] - b.global_position; d.y = 0
			if d.length() < 0.6 or b.get_slide_collision_count() > 2:
				# MoveTo reached (or stuck): a new random reachable point within 15 m of where it is
				var a = randf() * TAU; var r = randf_range(2.0, 15.0)
				fi["target"] = b.global_position + Vector3(cos(a) * r, 0, sin(a) * r)
				fi["wait"] = randf_range(0.0, 1.0)
			else:
				v = d.normalized() * min(fi["speed"], 3.0)
				b.rotation.y = lerp_angle(b.rotation.y, _yaw_of(d), 6.0 * dt)
		b.velocity.x = v.x; b.velocity.z = v.z
		b.velocity.y = 0.0 if b.is_on_floor() else b.velocity.y - GRAVITY * dt
		b.move_and_slide()

# ---------- trigger boxes ----------
func _triggers():
	var boxes := {}
	for m in data["meshes"]:
		if m.has("box"): boxes[m["actor"]] = m
	for o in data["objects"]:
		var cls = o["cls"]
		if not (cls.begins_with("triggerbox") or cls.begins_with("TriggerBox_Blueprint") or cls == "Sedan_C"): continue
		var t = {"actor": o["name"], "cls": cls, "inside": false}
		if boxes.has(o["name"]):
			var bx = AnimUtil.xf(boxes[o["name"]]["xf"])
			var e = boxes[o["name"]]["box"]
			t["xf"] = Transform3D(bx.basis.orthonormalized(), bx.origin)
			t["ext"] = Vector3(abs(e[0]), abs(e[1]), abs(e[2])) * bx.basis.get_scale()
		else:
			var ax = AnimUtil.xf(o)
			t["xf"] = Transform3D(ax.basis.orthonormalized(), ax.origin)
			t["ext"] = Vector3(0.32, 0.32, 0.32) * ax.basis.get_scale()
		if cls == "Sedan_C": t["ext"] = Vector3(3.2, 2.0, 3.2)
		if cls.begins_with("TriggerBox_Blueprint"): t["dest"] = _teleport_dest(o)
		triggers.append(t)
		main.glog("trigger %s %s at %s ext %s" % [o["name"], cls, t["xf"].origin, t["ext"]])

# TriggerBox_Blueprint: its Arrow sits at TeleportLocation (relative, Unreal cm/axes); entering moves you there
func _teleport_dest(o) -> Transform3D:
	var ax = AnimUtil.xf(o)
	var tl = str(o["props"].get("TeleportLocation", ""))
	var tr = _num(tl, "Translation"); var rot = _num(tl, "Rotation")
	var local = Vector3(tr[0], tr[2], tr[1]) * 0.01 if tr.size() >= 3 else Vector3.ZERO
	var q = Quaternion(rot[0], rot[2], rot[1], -rot[3]).normalized() if rot.size() >= 4 else Quaternion.IDENTITY
	return Transform3D(ax.basis.orthonormalized() * Basis(q), ax * local)

static func _num(s: String, key: String) -> Array:
	var i = s.find(key + "=")
	if i < 0: return []
	var rest = s.substr(i + key.length() + 1, 120)
	var out := []
	var rx = RegEx.new(); rx.compile("-?[0-9]+(\\.[0-9]+)?([eE]-?[0-9]+)?")
	for m in rx.search_all(rest):
		out.append(float(m.get_string()))
		if out.size() >= 4: break
	return out

func _inside(t, p: Vector3) -> bool:
	var l = t["xf"].affine_inverse() * p
	var e = t["ext"] + Vector3(0.4, 0.9, 0.4)   # the capsule's size: overlap, not containment
	return abs(l.x) <= e.x and abs(l.y) <= e.y and abs(l.z) <= e.z

func _triggers_tick():
	var p = car.global_position if in_car and car else player.global_position
	for t in triggers.duplicate():
		var now = _inside(t, p)
		if t["cls"] == "Sedan_C": now = not in_car and car != null and car.global_position.distance_to(p) < 3.6
		if now == t["inside"]: continue
		t["inside"] = now
		_overlap(t, now)

func _overlap(t, begin: bool):
	if t["cls"] == "Sedan_C": car_near = begin; return
	if in_car: return
	var cls: String = t["cls"]
	if cls.begins_with("TriggerBox_Blueprint"):
		if not begin: return
		if cls == "TriggerBox_Blueprint_2_C" and not f.get("HasFinished_squidward2", false): return
		player.global_position = t["dest"].origin
		player.velocity = Vector3.ZERO
		player.rotation.y = _yaw_of(t["dest"].basis.x)
		cam_yaw = player.rotation.y - PI / 2
		main.glog("door: moved to %s" % t["dest"].origin)
		return
	# triggerbox2..10: set "can talk" on begin / clear on end, when the story has reached them
	var need := {"triggerbox2_C": "", "triggerbox3_C": "HasFinished_krabs1", "triggerbox4_C": "HasFinished_krabs2",
		"triggerbox5_C": "HasFinished_squidward1", "triggerbox6_C": "HasFinished_plankton", "triggerbox7_C": "HasFinished_squidward2",
		"triggerbox9_C": "HasFinished_sandy2"}
	var ok := true
	if need.has(cls): ok = need[cls] == "" or f.get(need[cls], false)
	elif cls == "triggerbox8_C": ok = thieves >= 3
	elif cls == "triggerbox10_C": ok = crate_taken
	if not ok: return
	for s in SCENES:
		if SCENES[s]["box"] == cls: f[SCENES[s]["can"]] = begin

func _destroy_box(cls: String):
	for t in triggers.duplicate():
		if t["cls"] == cls:
			if t["inside"]: _overlap(t, false)   # destroying an actor ends its overlaps
			triggers.erase(t)

# ---------- level actors ----------
func _actor(name: String) -> Node3D:
	return level.get_node_or_null(("A_" + name).validate_node_name())

func _show_actor(name: String):
	var n = _actor(name)
	if n:
		n.visible = true
		for c in n.get_children():
			if c is Node3D: c.visible = true

func _hide_actor(name: String):
	var n = _actor(name)
	if n: n.visible = false

# ---------- every frame ----------
func _physics_process(dt):
	# GlobalTimeDilation follows Game Speed through the "speedy game" timeline
	Engine.time_scale = move_toward(Engine.time_scale, game_speed, 2.0 * dt / max(Engine.time_scale, 0.01))
	_triggers_tick()
	_bags_tick(dt)
	_fish_tick(dt)
	if in_car: _drive(dt)
	else: _walk(dt)
	_camera(dt)
	_hud_tick()
	_lab_tick()

func _input_vec() -> Vector2:
	var v = touch.move if touch else Vector2.ZERO
	if lab_move_until > 0 and _secs() < lab_move_until: v = lab_move
	var k = Vector2(float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)), float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W)))
	if k != Vector2.ZERO: v = k.normalized()
	return v

func _walk(dt):
	var v = _input_vec()
	var dir = Vector3.ZERO
	if not disable_movement and not stomping:
		dir = Basis(Vector3.UP, cam_yaw) * Vector3(v.x, 0, v.y)
	var hv = Vector3(dir.x, 0, dir.z) * WALK_SPEED
	if punching and player.is_on_floor(): hv *= 0.0
	player.velocity.x = hv.x; player.velocity.z = hv.z
	if not player.is_on_floor(): player.velocity.y -= GRAVITY * dt
	player.move_and_slide()
	if hv.length() > 0.1:   # bOrientRotationToMovement
		player.rotation.y = lerp_angle(player.rotation.y, _yaw_of(hv), min(1.0, 10.0 * dt))
	if punching or stomping: return
	if not player.is_on_floor(): AnimUtil.play(model, "fall" if player.velocity.y < 0 else "jump", 0.2)
	elif hv.length() > 0.5: AnimUtil.play(model, "run", 0.2)
	else: AnimUtil.play(model, "idle", 0.25)

func _drive(dt):
	var v = _input_vec()
	var throttle = -v.y
	car_v = move_toward(car_v, throttle * CAR_SPEED, (10.0 if abs(throttle) > 0.1 else 6.0) * dt)
	if abs(car_v) > 0.5: car.rotation.y -= v.x * dt * 1.6 * sign(car_v)
	var fwd = car.global_transform.basis.x
	car.velocity.x = fwd.x * car_v; car.velocity.z = fwd.z * car_v
	car.velocity.y = 0.0 if car.is_on_floor() else car.velocity.y - GRAVITY * dt
	car.move_and_slide()
	player.rotation.y = car.rotation.y
	var holder = player.get_node_or_null("Model")
	if car_skel and holder:   # sit where the Sedan's own SpongeBob sits
		player.global_position = car_skel.global_position - (holder.global_position - player.global_position)
	else:
		player.global_position = car.global_position + Vector3(0, 0.75, 0)
	cam_yaw = lerp_angle(cam_yaw, _yaw_of(fwd) - PI / 2, min(1.0, 3.0 * dt))

func _camera(_dt):
	var target = car.global_position + Vector3(0, 1.4, 0) if in_car else player.global_position
	pivot.global_position = target
	pivot.rotation = Vector3(cam_pitch if not in_car else -0.25, cam_yaw, 0)
	arm.spring_length = ARM if not in_car else 7.0

# ---------- the UI widget ----------
func _hud():
	hud = Control.new(); hud.set_anchors_preset(Control.PRESET_FULL_RECT); hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var layer = CanvasLayer.new(); layer.layer = 5; add_child(layer); layer.add_child(hud)
	var inset = 0.08 * get_viewport().get_visible_rect().size.x
	hud_obj = _label(hud, 28, Vector2(inset + 90, 24), Vector2(640, 110), HORIZONTAL_ALIGNMENT_LEFT)
	hud_count = _label(hud, 34, Vector2(inset + 90, 110), Vector2(400, 50), HORIZONTAL_ALIGNMENT_LEFT)
	hud_overdue = _label(hud, 34, Vector2(inset + 90, 160), Vector2(600, 50), HORIZONTAL_ALIGNMENT_LEFT)
	hud_health = ProgressBar.new(); hud_health.show_percentage = false; hud_health.min_value = 0; hud_health.max_value = 1; hud_health.step = 0.001
	hud_health.position = Vector2(get_viewport().get_visible_rect().size.x - inset - 360, 30); hud_health.size = Vector2(360, 30)
	var fg = StyleBoxFlat.new(); fg.bg_color = Color(0.85, 0.1, 0.1); var bg = StyleBoxFlat.new(); bg.bg_color = Color(0, 0, 0, 0.5)
	var rep = "res://assets/tex/spongebobs_meth/Content/UI/rep.png"   # the widget's sponge picture fills the bar
	if ResourceLoader.exists(rep):
		var tx = StyleBoxTexture.new(); tx.texture = load(rep); tx.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT; fg = tx
	hud_health.add_theme_stylebox_override("fill", fg); hud_health.add_theme_stylebox_override("background", bg); hud.add_child(hud_health)
	hud_bags = _label(hud, 28, Vector2(get_viewport().get_visible_rect().size.x - inset - 360, 66), Vector2(360, 40), HORIZONTAL_ALIGNMENT_RIGHT)
	hud_speech_box = Panel.new(); var sb = StyleBoxFlat.new(); sb.bg_color = Color(0, 0, 0, 0.6); sb.set_corner_radius_all(12)
	hud_speech_box.add_theme_stylebox_override("panel", sb); hud.add_child(hud_speech_box)
	hud_speech_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	hud_speech_box.offset_left = -470; hud_speech_box.offset_right = 470; hud_speech_box.offset_top = 210; hud_speech_box.offset_bottom = 400
	hud_speech = Label.new(); main._style(hud_speech, 30); hud_speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud_speech.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); hud_speech.offset_left = 24; hud_speech.offset_right = -24; hud_speech.offset_top = 12; hud_speech.offset_bottom = -12
	hud_speech.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; hud_speech.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_speech_box.add_child(hud_speech)

func _label(parent, size, pos, sz, align) -> Label:
	var l = Label.new(); main._style(l, size); l.position = pos; l.size = sz; l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.mouse_filter = Control.MOUSE_FILTER_IGNORE; parent.add_child(l); return l

var overdue_text := ""
func _overdue(t: String):   # "+/- Overdue meth money" for 4 s
	overdue_text = t
	await get_tree().create_timer(4.0, false).timeout
	if overdue_text == t: overdue_text = ""

func _hud_tick():
	# the widget's Tick, in order: which objective, which speech box, the counters
	var obj := "objective1"; var speech := ""; var count := ""
	if f.get("HasFinished_krabs1", false) or f.get("IsIn_krabs1", false): obj = "objective2"; count = "%d/5" % int(meth_bags)
	if f.get("HasFinished_krabs2", false) or f.get("IsIn_krabs2", false): obj = "objective3"; count = ""
	if f.get("HasFinished_squidward1", false) or f.get("IsIn_squidward1", false): obj = "objective4"
	if f.get("IsIn_plankton", false): obj = ""
	if f.get("HasFinished_plankton", false):
		obj = "objective5"
		if not once.has("plus"): once["plus"] = true; _overdue(T.OVERDUE_PLUS)
	if f.get("IsIn_squidward2", false) or f.get("HasFinished_squidward2", false):
		obj = "objective6"
		if not once.has("minus"): once["minus"] = true; _overdue(T.OVERDUE_MINUS)
	if f.get("IsIn_sandy1", false) or f.get("HasFinished_sandy1", false): obj = "objective7"; count = "%d/3" % thieves
	if f.get("HasFinished_sandy1", false) and thieves >= 3: obj = "objective8"
	if f.get("IsIn_sandy2", false) or f.get("HasFinished_sandy2", false): obj = "objective9"; count = ""
	if f.get("IsIn_patrick1", false) or f.get("HasFinished_patrick1", false): obj = "objective10"
	if crate_taken: obj = "objective11"
	if f.get("IsIn_patrick2", false) or f.get("HasFinished_patrick2", false): obj = ""
	var names = {"krabs1": "speech1", "krabs2": "speech2", "squidward1": "speech3", "plankton": "speech4", "squidward2": "speech5",
		"sandy1": "speech6", "sandy2": "speech7", "patrick1": "speech9", "patrick2": "speech10"}
	for s in names:
		if f.get("IsIn_" + s, false): speech = names[s]
	if krabs_call: speech = "speech11"
	hud_obj.text = T.OBJECTIVE.get(obj, "")
	hud_count.text = count
	hud_overdue.text = overdue_text
	hud_speech.text = T.SPEECH.get(speech, "")
	hud_speech_box.visible = speech != "" and hud_speech.text != ""
	hud_health.value = full_health / max(current_health, 1.0)   # GetPercent: Full Health / current health
	hud_bags.text = "Meth: %d" % int(meth_bags)
	if touch: touch.can_use = _can_use()

func _can_use() -> bool:
	if krabs_call or car_near or in_car: return true
	for s in STORY:
		if f.get("IsIn_" + s, false) or f.get(SCENES[s]["can"], false): return true
	return false

func pause():
	main.pause_menu()

func status() -> String:
	return "t=%.1f pos=%s bags=%d thieves=%d health=%.2f speed=%.1f car=%s flags=%s" % [_secs(), player.global_position, meth_bags, thieves, full_health / current_health, Engine.time_scale, in_car, f.keys().filter(func(k): return f[k])]

func _secs() -> float: return (Time.get_ticks_msec() - t0) / 1000.0

# ---------- lab hooks (only used by the automatic tests) ----------
var lab := {}
var lab_move := Vector2.ZERO
var lab_move_until := 0.0
var lab_next_punch := 0.0
var lab_acts := []            # [seconds, callable], run in order by _lab_tick
func _at(t: float, c: Callable): lab_acts.append([t, c]); lab_acts.sort_custom(func(a, b): return a[0] < b[0])

func _lab_setup():
	lab = main.lab
	if lab.has("LAB_BAGS"): meth_bags = float(lab["LAB_BAGS"])
	if lab.has("LAB_STORY"): _lab_story(lab["LAB_STORY"])
	if lab.has("LAB_AT"):
		var p = lab["LAB_AT"].split(",")
		player.global_position = Vector3(float(p[0]), float(p[1]), float(p[2]))
		if p.size() > 3: cam_yaw = deg_to_rad(float(p[3])); player.rotation.y = cam_yaw + PI / 2
	if lab.has("LAB_MOVE"):
		var m = lab["LAB_MOVE"].split(","); lab_move = Vector2(float(m[0]), float(m[1])); lab_move_until = float(m[2])
	if lab.has("LAB_TOP"):
		var tp = lab["LAB_TOP"].split(","); var top = Camera3D.new(); top.projection = Camera3D.PROJECTION_ORTHOGONAL
		top.size = float(tp[2]); top.far = 800.0; add_child(top); top.global_position = Vector3(float(tp[0]), 300, float(tp[1]))
		top.rotation_degrees = Vector3(-90, 0, 0); top.current = true; touch.visible = false
	if lab.has("LAB_METH"): _at(1.0, use_meth)
	if lab.has("LAB_CAR"):
		player.global_position = car.global_position + Vector3(0, 0.9, -2.5)
		_at(1.0, use)
		_at(2.0, func(): lab_move = Vector2(0, -1); lab_move_until = 9.0)
		_at(4.5, func(): lab_move = Vector2(0.6, -1))

func _lab_story(s: String):
	var target = s.trim_suffix("-done")
	var idx = STORY.find(target)
	if s == "endmenu": idx = STORY.size()
	if idx < 0: return
	var upto = idx + (1 if s.ends_with("-done") else 0)
	for i in range(upto):
		f["HasFinished_" + STORY[i]] = true
		_destroy_box(SCENES[STORY[i]]["box"])
	if upto > STORY.find("sandy2") or target == "sandy2": thieves = 3
	if upto > STORY.find("patrick1"): crate_taken = true
	if s == "endmenu":
		_mr_krabs_call()
		_at(1.5, use)
		return
	if s.ends_with("-done"): return
	if target == "krabs2": meth_bags = max(meth_bags, 5.0)
	# stand in the talk's trigger box and press E
	for t in triggers:
		if t["cls"] == SCENES[target]["box"]:
			player.global_position = t["xf"].origin
	_at(1.2, use)
	if s == "plankton" or s == "patrick2": _at(4.6, use)

func _lab_tick():
	while not lab_acts.is_empty() and _secs() >= lab_acts[0][0]:
		var a = lab_acts.pop_front(); a[1].call()
	if lab.has("LAB_PUNCH") and _secs() > 2.0 and _secs() > lab_next_punch:
		lab_next_punch = _secs() + 1.2
		var near = null
		for fi in fish:
			if not fi["dead"] and is_instance_valid(fi["body"]) and fi["thief"]: near = fi; break
		if near:   # walk up to a thief and face it
			var d = near["body"].global_position - player.global_position; d.y = 0
			if d.length() > 1.2:
				var y = player.global_position.y
				player.global_position = near["body"].global_position - d.normalized() * 1.0; player.global_position.y = y
			player.rotation.y = _yaw_of(d)
		punch()
