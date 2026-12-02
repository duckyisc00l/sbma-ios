# Spongebob's Meth Addiction for iPhone: the menus and game flow, rebuilt from the original's maps and widgets
# (main_menu map + main_menu widget, UI, pause_menu, ending_menu, ending_1/2/3 maps + ending_3 widget).
# Texts are the original game's own (texts.gd).
extends Node

const T = preload("res://texts.gd")
const MUSIC_DIR := "res://assets/sounds"

var ui: CanvasLayer          # menus, messages, fades (above the touch controls)
var page: Control            # the current menu page
var fade_rect: ColorRect
var msg: Label
var music: AudioStreamPlayer
var click: AudioStreamPlayer
var font: Font
var title_font: Font
var game: Node = null        # the running level (game.gd)
var scene3d: Node3D = null   # the menu's or an ending's 3D scene
var lab := {}                # test hooks (lab only): LAB_* environment variables
var logf: FileAccess
var sounds := {}             # sound file base name (lower case) -> res:// path

func glog(m: String):
	print(m)
	if logf == null: logf = FileAccess.open("user://game-log.txt", FileAccess.WRITE)
	if logf: logf.store_line("%.1f %s" % [Time.get_ticks_msec() / 1000.0, m]); logf.flush()

func _ready():
	# phones run hot at full resolution: draw the 3D a bit smaller and scale it up (the HUD stays sharp)
	get_viewport().scaling_3d_scale = 0.8
	process_mode = Node.PROCESS_MODE_ALWAYS
	glog("SBMA starting: %s %s %s" % [OS.get_name(), RenderingServer.get_current_rendering_method(), DisplayServer.screen_get_size()])
	for k in ["LAB_AUTOSTART", "LAB_AT", "LAB_SHOTS", "LAB_PAGE", "LAB_STORY", "LAB_BAGS", "LAB_ENDING", "LAB_MOVE", "LAB_TOP", "LAB_PUNCH", "LAB_METH", "LAB_CAR", "LAB_LOOK", "LAB_ACT", "LAB_PAUSE", "LAB_LIGHT"]:
		if OS.get_environment(k) != "": lab[k] = OS.get_environment(k)
	for a in OS.get_cmdline_user_args() + OS.get_cmdline_args():   # iOS launch arguments: -LAB_AUTOSTART=1
		var kv = a.trim_prefix("-").split("=", true, 1)
		if kv.size() == 2 and kv[0].begins_with("LAB_"): lab[kv[0]] = kv[1]
	_index_sounds(MUSIC_DIR)
	font = _font(T.FONT_BODY); title_font = _font(T.FONT_TITLE)
	ui = CanvasLayer.new(); ui.layer = 20; add_child(ui)
	music = AudioStreamPlayer.new(); add_child(music)
	click = AudioStreamPlayer.new(); add_child(click)
	msg = Label.new(); msg.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.offset_left = -520; msg.offset_right = 520; msg.offset_top = -230; msg.offset_bottom = -150
	_style(msg, 34); msg.modulate.a = 0.0; msg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(msg)
	fade_rect = ColorRect.new(); fade_rect.color = Color.BLACK; fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE; fade_rect.modulate.a = 0.0; ui.add_child(fade_rect)
	if lab.has("LAB_SHOTS"): _shots()
	if lab.has("LAB_ENDING"): play_ending(int(lab["LAB_ENDING"])); return
	if lab.has("LAB_AUTOSTART"): start_game(); return
	show_menu()
	if lab.get("LAB_PAGE", "") == "credits": show_credits()

# ---------- sounds ----------
func _index_sounds(dir: String):
	for f in DirAccess.get_files_at(dir):
		var n = f.trim_suffix(".import")
		if n.ends_with(".ogg") or n.ends_with(".wav") or n.ends_with(".mp3"):
			sounds[n.get_basename().to_lower()] = dir + "/" + n
	for d in DirAccess.get_directories_at(dir): _index_sounds(dir + "/" + d)

# a sound by its Unreal cue or wave name ("krabs1_Cue" -> krabs1.ogg)
const SOUND_ALIAS := {"squiddy1": "dead_squid", "squiddy2": "good_job", "planktonspeech": "plankton"}
func snd(name: String) -> AudioStream:
	var n = name.to_lower().trim_suffix("_cue")
	n = SOUND_ALIAS.get(n, n)
	var p = sounds.get(n, "")
	if p == "":
		for k in sounds:
			if k.begins_with(n) or n.begins_with(k): p = sounds[k]; break
	if p == "" or not ResourceLoader.exists(p): glog("sound missing: " + name); return null
	return load(p)

func play_sound(name: String, vol_db := 0.0) -> AudioStreamPlayer:
	var s = snd(name)
	if s == null: return null
	var p = AudioStreamPlayer.new(); p.stream = s; p.volume_db = vol_db; p.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(p); p.play(); p.finished.connect(p.queue_free)
	return p

func play_music(name: String):
	var s = snd(name)
	if s == null: return
	if s is AudioStreamOggVorbis: s.loop = true
	music.stream = s; music.play()

# ---------- 3D backdrops (menu map, ending maps) ----------
func _load_scene3d(level: String) -> Node3D:
	if scene3d: scene3d.queue_free(); scene3d = null
	var path = "res://levels/%s.tscn" % level
	if not ResourceLoader.exists(path): return null
	var root = Node3D.new(); root.name = "Scene3D"; add_child(root); move_child(root, 0)
	var lv = load(path).instantiate(); root.add_child(lv)
	_environment(root, int(lv.get_meta("lightmapped", 0)) > 0, level_json(level))
	if level == "main_menu":
		# the store-page screenshot of the menu: a closed, dim bedroom with a black window, lit only by its baked light
		# and the 0.5 cd lamp; the sun never reaches inside, the post-process keeps exposure fixed at 1
		for n in root.find_children("*", "DirectionalLight3D", true, false): n.visible = false
		for n in root.find_children("*", "WorldEnvironment", true, false):
			n.environment.background_mode = Environment.BG_COLOR; n.environment.background_color = Color.BLACK
			n.environment.ambient_light_energy = 0.1
	scene3d = root
	return root

func _environment(root: Node3D, baked := false, lj := {}):
	var we = WorldEnvironment.new(); var e = Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky = Sky.new(); var ps = ProceduralSkyMaterial.new()
	ps.sky_top_color = Color(0.18, 0.45, 0.85); ps.sky_horizon_color = Color(0.55, 0.78, 0.95)
	ps.ground_horizon_color = Color(0.55, 0.78, 0.95); ps.ground_bottom_color = Color(0.2, 0.35, 0.5)
	sky.sky_material = ps; e.sky = sky
	# the maps' SkyLight (blue sky) as a colour fill; Unreal 4's filmic tonemapper is an ACES curve
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.55, 0.62, 0.75)
	e.ambient_light_energy = AMBIENT_BAKED if baked else 0.5
	e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_exposure = EXPOSURE
	we.environment = e; root.add_child(we)
	# the maps' DirectionalLight (stationary, so its direct light is not in the lightmaps): 2.75 lux, pitch -66.3,
	# yaw 7.7 (Unreal), as Godot energy 2.75 / pi
	var sun = DirectionalLight3D.new(); sun.light_energy = SUN; sun.shadow_enabled = true
	# phone GPUs: a bit more shadow bias, two cascades over 80 m, so open ground never ends up wholly in shadow
	sun.shadow_bias = 0.08; sun.shadow_normal_bias = 1.5; sun.directional_shadow_max_distance = 80.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.rotation_degrees = Vector3(-66.3, 0, 0)
	for o in lj.get("objects", []):
		if o["cls"] == "DirectionalLight": sun.basis = AnimUtil.view_xf(o).basis
	root.add_child(sun)
	if lab.has("LAB_LIGHT"):   # lab tuning: sun,ambient,exposure
		var v = lab["LAB_LIGHT"].split(",")
		sun.light_energy = float(v[0]); e.ambient_light_energy = float(v[1]); e.tonemap_exposure = float(v[2])

const SUN := 0.65
const AMBIENT_BAKED := 0.25
const EXPOSURE := 0.85

# a fixed camera placed like one of the map's CameraActors
func camera_at(level_json: Dictionary, actor: String, parent: Node) -> Camera3D:
	glog("camera %s" % actor)
	var c = Camera3D.new(); c.keep_aspect = Camera3D.KEEP_WIDTH; c.fov = 90.0; c.near = 0.05; c.far = 2000.0   # Unreal: 90 degrees across, whatever the screen shape
	for o in level_json["objects"]:
		if o["name"] == actor: c.transform = AnimUtil.view_xf(o)
	parent.add_child(c); c.make_current()
	return c

static func level_json(name: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://levels/%s.json" % name))

# characters placed in a menu/ending map: give each its animation (the level build already did this)
func set_actor_visible(root: Node, actor: String, on: bool):
	var n = root.find_child(("A_" + actor).validate_node_name(), true, false)
	if n:
		for c in n.get_children():
			if c is Node3D: c.visible = on
		n.visible = on

# ---------- menus (the original's widgets, laid out from their exported WidgetTrees) ----------
func _page() -> Control:
	if page: page.queue_free()
	page = Control.new(); page.set_anchors_preset(Control.PRESET_FULL_RECT); page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(page); ui.move_child(page, 0)
	return page

# the screen area the widgets use: inside the notch / home-bar safe area, in viewport units
func safe_rect() -> Rect2:
	var vp = get_viewport().get_visible_rect().size
	var scr = Vector2(DisplayServer.screen_get_size())
	var sa = DisplayServer.get_display_safe_area()
	if scr.x <= 0 or sa.size.x <= 0 or OS.get_name() != "iOS": return Rect2(Vector2.ZERO, vp)
	var k = vp / scr
	return Rect2(Vector2(sa.position) * k, Vector2(sa.size) * k)

func widget(name: String, parent: Control) -> Dictionary:
	return UMG.build(name, parent, font, safe_rect())

# a widget button: Unreal's OnPressed fires on the press
func on_press(w: Dictionary, button: String, cb: Callable):
	if w.has(button) and w[button] is BaseButton: w[button].button_down.connect(cb)

# show / hide widgets by name, like the blueprints' SetVisibility calls
static func vis(w: Dictionary, names: Array, on: bool):
	for n in names:
		if w.has(n): w[n].visible = on

# main_menu map: drunken_sailor, CameraActor_1, the main_menu widget
var menu_w := {}
func show_menu():
	get_tree().paused = false
	close_pause()
	if game: game.queue_free(); game = null
	var root = _load_scene3d("main_menu")
	if root: camera_at(level_json("main_menu"), "CameraActor_1", root)
	play_music("drunken_sailor")
	menu_w = widget("main_menu", _page())
	on_press(menu_w, "Play", start_game)
	on_press(menu_w, "Credits", show_credits)
	on_press(menu_w, "back", func(): _credits(false))
	on_press(menu_w, "quit", func(): get_tree().quit())
	on_press(menu_w, "gab", func(): OS.shell_open("https://www.youtube.com/channel/UCWr30UZwacIXAdu3-YJdK9w"))
	on_press(menu_w, "gman", func(): OS.shell_open("https://www.youtube.com/channel/UCKnBdnhauNyrkHEa04BFhUw"))
	on_press(menu_w, "runnin", func(): OS.shell_open("https://www.youtube.com/channel/UChHad5mbz8kEHOvmHCFu-JA/videos"))
	fade(false, 0.5)

func show_credits(): _credits(true)

# main_menu's Credits / back handlers
func _credits(on: bool):
	vis(menu_w, ["Play", "Credits", "quit"], not on)
	vis(menu_w, ["Black", "credstext", "back", "gab", "gman", "TextBlock_3", "TextBlock_213", "TextBlock_5", "runnin"], on)

func start_game():
	glog("start_game: begin")
	music.stop()
	await fade(true, 0.4)
	if page: page.queue_free(); page = null
	if scene3d: scene3d.queue_free(); scene3d = null
	if game: game.queue_free()
	var loading = Label.new(); _style(loading, 40); loading.text = "Loading..."
	loading.set_anchors_and_offsets_preset(Control.PRESET_CENTER); loading.offset_left = -300; loading.offset_right = 300
	loading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; ui.add_child(loading)
	var t_load = Time.get_ticks_msec()
	ResourceLoader.load_threaded_request("res://levels/main.tscn")
	var progress = []
	var last_pc = -1
	while true:
		var st = ResourceLoader.load_threaded_get_status("res://levels/main.tscn", progress)
		if st != ResourceLoader.THREAD_LOAD_IN_PROGRESS: break
		var pc = int(progress[0] * 100 if progress.size() > 0 else 0)
		if pc != last_pc: last_pc = pc; glog("loading %d%%" % pc)
		loading.text = "Loading... %d%%" % pc
		await get_tree().process_frame
	var packed = ResourceLoader.load_threaded_get("res://levels/main.tscn")
	glog("start_game: level loaded in %d ms (%s)" % [Time.get_ticks_msec() - t_load, packed])
	loading.queue_free()
	game = load("res://game.gd").new()
	game.main = self; game.level_scene = packed
	add_child(game)
	glog("start_game: game ready")
	fade(false, 1.0)

# Escape / P in the level script: a pause_menu widget is added to the viewport. Nothing is paused: the game
# keeps running behind it (as in the original). back removes it; controls shows the controls text.
var pause_page: Control = null
var pause_w := {}
func pause_menu():
	if game == null or pause_page != null: return
	pause_page = Control.new(); pause_page.set_anchors_preset(Control.PRESET_FULL_RECT); pause_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(pause_page); ui.move_child(pause_page, 0)
	pause_w = widget("pause_menu", pause_page)
	on_press(pause_w, "back", close_pause)
	on_press(pause_w, "controls", func(): vis(pause_w, ["back", "controls", "mainmenu", "quit"], false); vis(pause_w, ["controls_text", "back_1"], true))
	on_press(pause_w, "back_1", func(): vis(pause_w, ["back", "controls", "mainmenu", "quit"], true); vis(pause_w, ["controls_text", "back_1"], false))
	on_press(pause_w, "mainmenu", func(): Engine.time_scale = 1.0; show_menu())
	on_press(pause_w, "quit", func(): get_tree().quit())

func close_pause():
	if pause_page: pause_page.queue_free()
	pause_page = null; pause_w = {}

# true where a touch lands on a shown menu button (the game's own touch controls leave those touches alone)
func ui_takes(p: Vector2) -> bool:
	for w in [pause_w, menu_w, end_w]:
		for k in w:
			var c = w[k]
			if c is BaseButton and is_instance_valid(c) and c.is_visible_in_tree() and c.get_global_rect().has_point(p): return true
	return false

# ending_menu widget: Kill Mr Krabs -> ending_1, Kill Patrick -> ending_2, Kill yourself -> ending_3
var end_w := {}
func ending_menu():
	end_w = widget("ending_menu", _page())
	on_press(end_w, "KillMrkrabs", func(): play_ending(1))
	on_press(end_w, "killpatrick", func(): play_ending(2))
	on_press(end_w, "Killyourself", func(): play_ending(3))

# the ending maps' level scripts (ending_1/2/3):
#  1, 2: endin_1, CameraActor_1 5 s, CameraActor2 5 s, then the ending_3 widget (its black Image_38 stays shown:
#        the widget only hides it for an ending_3character player, and the player is the game mode's
#        ThirdPersonCharacter), the gunshot, the dead character and blood shown, CameraActor3, 3 + 10 s, main menu
#  3:    Kamakani music, CameraActor_1, 2, 3 for 5 s each, the ending_3 widget (black), SpongeBob removed and the
#        body, gun and blood shown, 3 s, all widgets removed, CameraActor4 9.5 s, main menu
func play_ending(which: int):
	glog("ending %d" % which)
	Engine.time_scale = 1.0
	get_tree().paused = false
	close_pause()
	if game: game.queue_free(); game = null
	if page: page.queue_free(); page = null
	end_w = {}
	music.stop()
	var name = "ending_%d" % which
	var root = _load_scene3d(name)
	if root == null: show_menu(); return
	var j = level_json(name)
	var sb = _ending_spongebob(root, j)
	# BeginPlay comes once the map is loaded: let the loading frame (a long one) pass before the timers start
	await get_tree().process_frame; await get_tree().process_frame
	fade(false, 0.3)
	if which == 3:
		play_sound("SpongeBob_Production_music_Kamakani_B")
		camera_at(j, "CameraActor_1", root)
		await _wait(5.0)
		camera_at(j, "CameraActor2", root)
		await _wait(5.0)
		camera_at(j, "CameraActor3", root)
		await _wait(5.0)
		var black = _page(); widget("ending_3", black)
		for a in ["Male_Laying_Pose_5", "gun_26", "blood_pool_35"]: set_actor_visible(root, a, true)
		if sb: sb.queue_free()
		await _wait(3.0)
		if page: page.queue_free(); page = null
		camera_at(j, "CameraActor4", root)
		await _wait(9.5)
	else:
		play_sound("endin_1")
		camera_at(j, "CameraActor_1", root)
		await _wait(5.0)
		camera_at(j, "CameraActor2", root)
		await _wait(5.0)
		widget("ending_3", _page())
		play_sound("Gunshot_Sound_Effect")
		if which == 1:
			set_actor_visible(root, "Dying_5", true); set_actor_visible(root, "blood_pool2_2", true); set_actor_visible(root, "mr__k_Drunk_Idle_2", false)
		else:
			set_actor_visible(root, "patrick_skel_Anim_5", true); set_actor_visible(root, "blood_pool2_2", true); set_actor_visible(root, "pat_Zombie_Idle_2", false)
		camera_at(j, "CameraActor3", root)
		await _wait(13.0)
	show_menu()

func _ending_spongebob(root: Node3D, j: Dictionary) -> Node3D:
	for o in j["objects"]:
		if o["cls"] == "ending_3character_C":
			var still = root.find_child(("A_" + o["name"]).validate_node_name(), true, false)
			var mesh_xf = null
			for m in j["meshes"]:
				if m.get("actor", "") == o["name"] and m.get("skel", false): mesh_xf = AnimUtil.xf(m["xf"])
			if still: still.visible = false
			var m = _player_model()
			if m == null or mesh_xf == null: return null
			var holder = Node3D.new(); root.add_child(holder); holder.transform = mesh_xf
			holder.add_child(m)
			AnimUtil.play(m, "idle")
			return holder
	return null

# SpongeBob's own model and animations (ThirdPersonCharacter's mesh + spongebobanimbp's sequences)
func _player_model() -> Node3D:
	var j = level_json("main")
	for m in j["meshes"]:
		if str(m.get("actor", "")).begins_with("ThirdPersonCharacter") and m.get("skel", false):
			return AnimUtil.character("res://assets/meshes/" + str(m["mesh"]).trim_prefix("/"), {"idle": AnimUtil.find("idle", "anims/spongebob")})
	return null

func _wait(s: float):
	await get_tree().create_timer(s, true, false, true).timeout

func show_message(text: String, secs := 3.0):
	msg.text = text
	var t = create_tween(); t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t.tween_property(msg, "modulate:a", 1.0, 0.25); t.tween_interval(secs); t.tween_property(msg, "modulate:a", 0.0, 0.6)

func fade(to_black: bool, secs: float):
	if lab.has("LAB_SHOTS"): secs = 0.01
	var t = create_tween(); t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t.tween_property(fade_rect, "modulate:a", 1.0 if to_black else 0.0, secs)
	await t.finished

# lab only: screenshots at real-time seconds ("seconds:name,...") into SHOT_DIR, then quit
var shot_t0 := 0            # the lab's clock: from app start, or from when the level is ready (LAB_AUTOSTART)
func _shots():
	shot_t0 = Time.get_ticks_msec()
	if lab.has("LAB_AUTOSTART"): shot_t0 = -1
	for spec in lab["LAB_SHOTS"].split(","):
		var kv = spec.split(":")
		while shot_t0 < 0 or (Time.get_ticks_msec() - shot_t0) / 1000.0 < float(kv[0]): await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var dir = OS.get_environment("SHOT_DIR")
		if dir == "": dir = "user://"
		get_viewport().get_texture().get_image().save_png(dir + "/" + kv[1] + ".png"); print("SHOT ", kv[1], " ", game.status() if game else "")
	get_tree().quit()

# ---------- helpers ----------
func _font(part: String) -> Font:
	for f in DirAccess.get_files_at("res://assets/fonts"):
		var n = f.trim_suffix(".import")
		if n.to_lower().contains(part.to_lower()) and (n.ends_with(".ttf") or n.ends_with(".otf")) and ResourceLoader.exists("res://assets/fonts/" + n):
			return load("res://assets/fonts/" + n)
	for f in DirAccess.get_files_at("res://assets/fonts"):   # any of the game's fonts before Godot's own
		var n = f.trim_suffix(".import")
		if (n.ends_with(".ttf") or n.ends_with(".otf")) and ResourceLoader.exists("res://assets/fonts/" + n): return load("res://assets/fonts/" + n)
	return ThemeDB.fallback_font

func _style(l: Label, size: int, f: Font = null, col := Color.WHITE):
	l.add_theme_font_override("font", f if f else font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 10)
