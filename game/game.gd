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
const ARM := 3.8               # CameraBoom TargetArmLength 300 cm + the FollowCamera set 80 cm further back
# the FollowCamera also sits 70 cm to the right and 50 cm up from the boom (over SpongeBob's right shoulder)
const CAM_SIDE := Vector3(0.7, 0.5, 0.0)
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
var side_arm: SpringArm3D
var cam: Camera3D
var scene_cam: Camera3D        # the talks' fixed cameras
var touch
var hud: Control               # the UI widget (HUD), rebuilt from its WidgetTree
var ui := {}                   # its widgets by name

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
var speedy_t := -1.0           # time into the "speedy game" timeline (-1: not playing)
var SPEEDY_LEN := 2.0          # its TimelineLength (read from timelines.json)
var crate_taken := false
var krabs_call := false
# the boat car (Sedan)
var car: CharacterBody3D = null
var car_skel: Node3D = null
var in_car := false
var car_v := 0.0
var car_near := false
var car_box_local := Transform3D.IDENTITY   # the Sedan's Box relative to the car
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
	var tl = JSON.parse_string(FileAccess.get_file_as_string("res://levels/timelines.json")) if FileAccess.file_exists("res://levels/timelines.json") else {}
	if tl is Dictionary and tl.has("ThirdPersonCharacter:speedy game_Template"): SPEEDY_LEN = float(tl["ThirdPersonCharacter:speedy game_Template"]["length"])
	if level_scene == null: level_scene = load("res://levels/main.tscn")
	level = level_scene.instantiate(); add_child(level)
	main.glog("game: level instanced")
	main._environment(self, int(level.get_meta("lightmapped", 0)) > 100, data)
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
	# the shoulder offset is its own short arm, so walls stop it too (the camera never ends up inside a wall)
	side_arm = SpringArm3D.new(); side_arm.spring_length = CAM_SIDE.x; side_arm.margin = 0.2; side_arm.shape = sph
	side_arm.position = Vector3(0, CAM_SIDE.y, 0); side_arm.rotation.y = PI / 2   # its +Z points to SpongeBob's right
	pivot.add_child(side_arm); side_arm.add_excluded_object(player.get_rid())
	var side_end = Node3D.new(); side_end.rotation.y = -PI / 2; side_arm.add_child(side_end)
	side_end.add_child(arm); arm.add_excluded_object(player.get_rid())
	cam = Camera3D.new(); cam.keep_aspect = Camera3D.KEEP_WIDTH; cam.fov = 90.0; cam.near = 0.05; cam.far = 1500.0; arm.add_child(cam); cam.current = true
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
	game_speed = 3.0; speedy_t = 0.0   # "speedy game".PlayFromStart()
	full_health -= 5.0
	await get_tree().create_timer(12.0, false).timeout   # Delay 12 (game time: shorter in real time while sped up)
	game_speed = 1.0; speedy_t = 0.0

# E: the level blueprint's E handlers all run on the same press
func use():
	if krabs_call:   # the call from Mr Krabs: E brings up the ending menu
		krabs_call = false
		hud.visible = false; touch.visible = false; main.close_pause()   # RemoveAllWidgets, then the ending_menu widget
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
	scene_cam = Camera3D.new(); scene_cam.keep_aspect = Camera3D.KEEP_WIDTH; scene_cam.fov = 90.0; scene_cam.near = 0.05; scene_cam.far = 1500.0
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
	if arm: arm.add_excluded_object(car.get_rid()); side_arm.add_excluded_object(car.get_rid())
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
	var boxes := {}
	for b in data.get("boxes", []):
		if b.has("extent"): boxes[b["actor"]] = b
	for o in data["objects"]:
		if o["cls"] != "meth_bag_C" and o["cls"] != "cratee_C": continue
		var n: Node3D = level.get_node_or_null(("A_" + o["name"]).validate_node_name())
		if n:   # the actor node at the actor's place, so it turns about its own axis
			var ax = AnimUtil.xf(o); ax = Transform3D(ax.basis.orthonormalized(), ax.origin)
			for c in n.get_children():
				if c is Node3D: c.transform = ax.affine_inverse() * n.transform * c.transform
			n.transform = ax
		var e = {"node": n, "pos": AnimUtil.xf(o).origin, "taken": false,
			"spin": float(o["props"].get("Rotation_Speed", _cdo(o["cls"]).get("Rotation_Speed", "30")))}
		if boxes.has(o["name"]) and n:   # the pick-up's own Box (it turns with the bag)
			var bx = AnimUtil.xf(boxes[o["name"]]["xf"]); var ee = boxes[o["name"]]["extent"]
			e["box_local"] = n.global_transform.affine_inverse() * Transform3D(bx.basis.orthonormalized(), bx.origin)
			e["ext"] = Vector3(abs(ee[0]), abs(ee[1]), abs(ee[2])) * bx.basis.get_scale()
		if o["cls"] == "meth_bag_C": bags.append(e)
		else: crate = e

func _touching(e: Dictionary, p: Vector3, r := 1.5) -> bool:
	if e.has("box_local") and e["node"]:
		return _inside({"xf": e["node"].global_transform * e["box_local"], "ext": e["ext"]}, p)
	return p.distance_to(e["pos"]) < r

func _bags_tick(dt):
	for b in bags:
		if b["taken"]: continue
		if b["node"]: b["node"].rotate_object_local(Vector3.UP, -deg_to_rad(b["spin"]) * dt)   # Tick: AddActorLocalRotation(yaw Rotation_Speed * dt)
		if not in_car and _touching(b, player.global_position):
			b["taken"] = true; meth_bags += 1.0
			main.play_sound("pick_up")
			if b["node"]: b["node"].visible = false
	if not crate.is_empty() and not crate_taken and f.get("HasFinished_patrick1", false) and _touching(crate, player.global_position, 1.8):
		crate_taken = true
		if crate["node"]: crate["node"].visible = false
		main.glog("story: crate picked up")

# ---------- fish ----------
func _fish():
	var walk = AnimUtil.find("fish_h_anim", "npcs/fish_h")
	if walk == "": walk = AnimUtil.find("walk", "npcs")
	var death = AnimUtil.find("fish_h_death", "npcs")
	var idle = AnimUtil.find("fish_h_beach_Idle", "npcs")   # the fish AnimBP blends Idle and Walking by speed
	var walk2 = AnimUtil.find("fish_h_beach_Walking", "npcs")
	if walk2 != "": walk = walk2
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
		var m = AnimUtil.character("res://assets/meshes/" + str(entry["mesh"]).trim_prefix("/"), {"walk": walk, "idle": idle, "death": death}, {"death": false})
		if m:
			var holder = Node3D.new(); body.add_child(holder)
			holder.transform = Transform3D(Basis(Vector3.UP, body.rotation.y), body.global_position).affine_inverse() * AnimUtil.xf(entry["xf"])
			holder.add_child(m)
			AnimUtil.apply_mats(m, entry.get("mats", []))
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
	fi["health"] -= fi["damage"]; fi["flee"] = 2.5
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
		# the fish blueprints: on Tick, Delay(RandomFloatInRange(1, 3)), then AI MoveTo a random reachable point within
		# 1500 cm of the fish, with an acceptance radius of 5 m (so a new point every 1-3 s, stopping within 5 m of it)
		# Smarter than the original (asked for): a new point is only taken if the way there is clear, a fish that
		# hasn't moved for a second gives up and picks another, and a fish that's been punched runs off for a bit
		fi["wait"] -= dt
		var flee = fi.get("flee", 0.0)
		if flee > 0.0:
			fi["flee"] = flee - dt
			var away = b.global_position - player.global_position; away.y = 0
			fi["target"] = b.global_position + away.normalized() * 6.0
		elif fi["wait"] <= 0.0 or fi.get("stuck", 0.0) > 1.0:
			fi["target"] = _fish_point(b)
			fi["wait"] = randf_range(1.0, 3.0); fi["stuck"] = 0.0
		var d = fi["target"] - b.global_position; d.y = 0
		var want = d.length() > (5.0 if flee <= 0.0 else 0.5)
		if want:
			v = d.normalized() * min(fi["speed"], 3.0) * (1.6 if flee > 0.0 else 1.0)
			b.rotation.y = lerp_angle(b.rotation.y, _yaw_of(d), 6.0 * dt)
			var moved = b.global_position.distance_to(fi.get("last", b.global_position))
			fi["stuck"] = fi.get("stuck", 0.0) + dt if moved < 0.4 * dt else 0.0
		fi["last"] = b.global_position
		AnimUtil.play(fi["model"], "walk" if want else "idle")
		b.velocity.x = v.x; b.velocity.z = v.z
		b.velocity.y = 0.0 if b.is_on_floor() else b.velocity.y - GRAVITY * dt
		b.move_and_slide()

# a point within 15 m that the fish can walk straight to (nothing in the way at chest height)
func _fish_point(b: CharacterBody3D) -> Vector3:
	var space = get_world_3d().direct_space_state
	for i in 8:
		var a = randf() * TAU; var r = sqrt(randf()) * 15.0
		var p = b.global_position + Vector3(cos(a) * r, 0, sin(a) * r)
		var q = PhysicsRayQueryParameters3D.create(b.global_position + Vector3(0, 0.6, 0), p + Vector3(0, 0.6, 0)); q.collision_mask = 1
		if space.intersect_ray(q).is_empty(): return p
	return b.global_position

# ---------- trigger boxes ----------
func _triggers():
	# each actor's own box component as placed in the level: its world transform and its real BoxExtent
	# (the instance's, else its Blueprint template's, else BoxComponent's default 32 cm), times its scale
	var boxes := {}
	for b in data.get("boxes", []):
		if b.has("extent"): boxes[b["actor"]] = b
	for o in data["objects"]:
		var cls = o["cls"]
		if not (cls.begins_with("triggerbox") or cls.begins_with("TriggerBox_Blueprint") or cls == "Sedan_C"): continue
		var t = {"actor": o["name"], "cls": cls, "inside": false}
		var bx: Transform3D; var e: Vector3
		if boxes.has(o["name"]):
			bx = AnimUtil.xf(boxes[o["name"]]["xf"]); var ee = boxes[o["name"]]["extent"]; e = Vector3(ee[0], ee[1], ee[2])
		else:
			bx = AnimUtil.xf(o); e = Vector3(0.32, 0.32, 0.32)
		t["xf"] = Transform3D(bx.basis.orthonormalized(), bx.origin)
		t["ext"] = Vector3(abs(e.x), abs(e.y), abs(e.z)) * bx.basis.get_scale()
		if cls.begins_with("TriggerBox_Blueprint"): t["dest"] = _teleport_dest(o)
		if cls == "Sedan_C" and car: car_box_local = car.global_transform.affine_inverse() * t["xf"]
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
		if t["cls"] == "Sedan_C":   # the car's Box moves with the car
			now = not in_car and car != null and _inside({"xf": car.global_transform * car_box_local, "ext": t["ext"]}, p)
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
	# the "speedy game" timeline (exported: 2 s, its track linear 0 -> 1): each update sets GlobalTimeDilation to
	# Lerp(current dilation, Game Speed, track value); it runs in game time like the actor that owns it
	if speedy_t >= 0.0:
		speedy_t += dt
		var a = clampf(speedy_t / SPEEDY_LEN, 0.0, 1.0)
		Engine.time_scale = lerpf(Engine.time_scale, game_speed, a)
		if speedy_t >= SPEEDY_LEN: speedy_t = -1.0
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
	arm.spring_length = ARM if not in_car else 6.0   # the Sedan's SpringArm: 600 cm
	side_arm.spring_length = CAM_SIDE.x if not in_car else 0.0
	side_arm.position.y = CAM_SIDE.y if not in_car else 0.0

# ---------- the UI widget (HUD) ----------
func _hud():
	var layer = CanvasLayer.new(); layer.layer = 5; add_child(layer)
	hud = Control.new(); hud.set_anchors_preset(Control.PRESET_FULL_RECT); hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hud)
	ui = main.widget("UI", hud)

func _v(names: Array, on: bool): main.vis(ui, names, on)

# the bound texts: Meth_bags as Conv_FloatToText (0-3 decimals), Theifs killed, Full Health / current health
static func _float_text(v: float) -> String:
	var t = "%.3f" % v
	while t.contains(".") and (t.ends_with("0") or t.ends_with(".")): t = t.left(t.length() - 1)
	return t

# UI_C's Tick, block for block: each step shows / hides its widgets and stops at the first cutscene running;
# the two "DoOnce" parts show the +/- overdue meth money for 4 s
var once_plus := false
var once_minus := false
func _hud_tick():
	if ui.is_empty(): return
	if ui.has("TextBlock_168"): ui["TextBlock_168"].text = _float_text(meth_bags)
	if ui.has("number"): ui["number"].text = _float_text(meth_bags)
	if ui.has("number2"): ui["number2"].text = str(thieves)
	if ui.has("ProgressBar_70"): ui["ProgressBar_70"].value = full_health / max(current_health, 0.0001)
	if touch: touch.can_use = _can_use()
	if f.get("IsIn_krabs1", false):
		_v(["box", "speech1", "objective2", "number", "outof5"], true); _v(["objective1"], false); return
	_v(["box", "speech1"], false)
	if f.get("IsIn_krabs2", false):
		_v(["speech2", "box2", "objective3"], true); _v(["objective2", "box", "number", "outof5"], false); return
	_v(["box2", "speech2"], false)
	if f.get("IsIn_squidward1", false):
		_v(["speech3", "box3", "objective4"], true); _v(["objective3"], false); return
	_v(["speech3", "box3"], false)
	if f.get("IsIn_plankton", false):
		_v(["box4", "speech4"], true); _v(["objective4"], false); return
	_v(["box4", "speech4"], false)
	if not f.get("HasFinished_plankton", false): return
	if not once_plus:
		once_plus = true
		_v(["objective5", "+overduemethmoney"], true)
		get_tree().create_timer(4.0, false).timeout.connect(func(): _v(["+overduemethmoney"], false))
	if f.get("IsIn_squidward2", false):
		if not once_minus:
			once_minus = true
			_v(["speech5", "box5", "objective6", "-overduemethmoney"], true)
			get_tree().create_timer(4.0, false).timeout.connect(func(): _v(["-overduemethmoney", "objective5"], false))
		return
	_v(["box5", "speech5"], false)
	if f.get("IsIn_sandy1", false):
		_v(["speech6", "box6", "objective7", "number2", "3"], true); _v(["objective6"], false); return
	_v(["speech6", "box6"], false)
	if not f.get("HasFinished_sandy1", false): return
	if thieves < 3: return
	_v(["objective7"], false); _v(["objective8"], true)
	if f.get("IsIn_sandy2", false):
		_v(["box7", "objective9", "speech7"], true); _v(["objective8", "3", "number2"], false); return
	_v(["speech7", "box7"], false)
	if not f.get("HasFinished_sandy2", false): return
	_v(["objective8"], false)
	if f.get("IsIn_patrick1", false):
		_v(["box8", "speech9", "objective10"], true); _v(["objective9"], false); return
	_v(["box8", "speech9"], false)
	if not crate_taken: return
	_v(["objective10"], false); _v(["objective11"], true)
	if f.get("IsIn_patrick2", false):
		_v(["speech10", "box9"], true); _v(["objective11"], false); return
	_v(["speech10", "box9"], false)
	if not f.get("HasFinished_patrick2", false): return
	_v(["objective11"], false)
	if krabs_call:
		_v(["box10", "speech11"], true); return
	_v(["speech11", "box10"], false)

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
	if lab.has("LAB_PAUSE"):   # the pause menu over the running game (and its controls page)
		_at(1.0, pause)
		lab_move = Vector2(0, -1); lab_move_until = 8.0
		if lab["LAB_PAUSE"] == "controls": _at(2.0, func(): main.pause_w["controls"].button_down.emit())
	if lab.has("LAB_CAR"):   # beside the car, inside its Box
		player.global_position = car.global_transform * (car_box_local * Vector3(0, 0, 0)) + car.global_transform.basis.z.normalized() * -1.6 + Vector3(0, 0.3, 0)
		_at(1.0, use)
		_at(2.0, func(): lab_move = Vector2(0, -1); lab_move_until = 9.0)
		_at(4.5, func(): lab_move = Vector2(0.6, -1))

func _lab_story(s: String):
	var target = s.trim_suffix("-done")
	var idx = STORY.find(target)
	if s == "endmenu": idx = STORY.size()
	if idx < 0: return
	var upto = idx + (1 if s.ends_with("-done") else 0)
	# play the earlier talks through (in and out of each), so the UI widget's Tick walks its states as in play
	for i in range(upto):
		if STORY[i] == "sandy2": thieves = 3
		if STORY[i] == "patrick2": crate_taken = true
		f["IsIn_" + STORY[i]] = true; _hud_tick()
		f["IsIn_" + STORY[i]] = false; f["HasFinished_" + STORY[i]] = true; _hud_tick()
		_destroy_box(SCENES[STORY[i]]["box"])
	if upto > STORY.find("sandy2") or target == "sandy2": thieves = 3
	if upto > STORY.find("patrick1"): crate_taken = true
	_hud_tick()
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
