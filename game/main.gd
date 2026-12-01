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
	process_mode = Node.PROCESS_MODE_ALWAYS
	glog("SBMA starting: %s %s %s" % [OS.get_name(), RenderingServer.get_current_rendering_method(), DisplayServer.screen_get_size()])
	for k in ["LAB_AUTOSTART", "LAB_AT", "LAB_SHOTS", "LAB_PAGE", "LAB_STORY", "LAB_BAGS", "LAB_ENDING", "LAB_MOVE", "LAB_TOP", "LAB_PUNCH", "LAB_METH", "LAB_CAR", "LAB_LOOK", "LAB_ACT"]:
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
	if lab.get("LAB_PAGE", "") == "rep":   # lab: the UI widget's one picture, to see what it is
		var tr = TextureRect.new(); tr.texture = load("res://assets/tex/spongebobs_meth/Content/UI/rep.png"); tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; ui.add_child(tr)
		glog("rep.png size %s" % tr.texture.get_size())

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
	_environment(root, int(lv.get_meta("lightmapped", 0)) > 0)
	scene3d = root
	return root

func _environment(root: Node3D, baked := false):
	var we = WorldEnvironment.new(); var e = Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky = Sky.new(); var ps = ProceduralSkyMaterial.new()
	ps.sky_top_color = Color(0.18, 0.45, 0.85); ps.sky_horizon_color = Color(0.55, 0.78, 0.95)
	ps.ground_horizon_color = Color(0.55, 0.78, 0.95); ps.ground_bottom_color = Color(0.2, 0.35, 0.5)
	sky.sky_material = ps; e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.7, 0.75, 0.85); e.ambient_light_energy = 0.9
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = e; root.add_child(we)
	var sun = DirectionalLight3D.new(); sun.light_energy = 1.0; sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-55, 30, 0); root.add_child(sun)
	if baked:   # the walls and ground carry Unreal's own baked light: the fill only lifts what isn't baked
		e.ambient_light_energy = 0.45; sun.light_energy = 0.35

# a fixed camera placed like one of the map's CameraActors
func camera_at(level_json: Dictionary, actor: String, parent: Node) -> Camera3D:
	var c = Camera3D.new(); c.fov = 70.0; c.near = 0.05; c.far = 2000.0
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

# ---------- menus ----------
func _page(dim := 0.0) -> Control:
	if page: page.queue_free()
	page = Control.new(); page.set_anchors_preset(Control.PRESET_FULL_RECT); ui.add_child(page)
	ui.move_child(page, 0)
	if dim > 0:
		var d = ColorRect.new(); d.color = Color(0, 0, 0, dim); d.set_anchors_preset(Control.PRESET_FULL_RECT); page.add_child(d)
	return page

func show_menu():
	get_tree().paused = false
	if game: game.queue_free(); game = null
	var root = _load_scene3d("main_menu")
	if root: camera_at(level_json("main_menu"), "CameraActor_1", root)
	play_music("drunken_sailor")
	var p = _page()
	var box = _column(p, 230)
	box.offset_left = -560; box.offset_right = -100   # left of SpongeBob on his bed
	_button(box, T.PLAY, start_game)
	_button(box, T.CREDITS, show_credits)
	# the original's Quit button is left out: iPhone apps don't close themselves
	fade(false, 0.5)

func show_credits():
	var p = _page(0.75)
	var box = _column(p, 150)
	for link in T.CREDIT_LINKS:   # the original's name buttons open the voice actors' YouTube channels
		var url = link[2]
		var row = HBoxContainer.new(); row.alignment = BoxContainer.ALIGNMENT_CENTER; row.add_theme_constant_override("separation", 20)
		box.add_child(row)
		_button(row, link[0], func(): OS.shell_open(url), 32)
		var l = Label.new(); l.text = link[1]; _style(l, 30); row.add_child(l)
	box.offset_left = -560; box.offset_right = 560
	var back = _row(p); _button(back, T.BACK, show_menu)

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

# pause_menu widget: back (resume), controls, main menu, quit (left out on iPhone)
func pause_menu():
	if get_tree().paused or game == null: return
	get_tree().paused = true
	var p = _page(0.6); p.process_mode = Node.PROCESS_MODE_ALWAYS
	var box = _column(p, 200)
	_button(box, T.RESUME, resume)
	_button(box, T.CONTROLS, func(): _controls_page())
	_button(box, T.MAIN_MENU, func(): get_tree().paused = false; Engine.time_scale = 1.0; show_menu())

func _controls_page():
	var p = _page(0.75); p.process_mode = Node.PROCESS_MODE_ALWAYS
	var l = Label.new(); l.text = T.CONTROLS_TEXT + "\n\n" + T.CONTROLS_IPHONE; _style(l, 28)
	l.set_anchors_and_offsets_preset(Control.PRESET_CENTER); l.offset_left = -560; l.offset_right = 560; l.offset_top = -260; l.offset_bottom = 160
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; p.add_child(l)
	var row = _row(p); _button(row, T.BACK, func(): get_tree().paused = false; pause_menu())

func resume():
	get_tree().paused = false
	if page: page.queue_free(); page = null

# ending_menu widget: the three choices
func ending_menu():
	var p = _page(0.55)
	var q = Label.new(); q.text = T.ENDING_QUESTION; _style(q, 40)
	q.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); q.offset_left = -600; q.offset_right = 600; q.offset_top = 60; q.offset_bottom = 160
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; p.add_child(q)
	var box = _column(p, 220)
	_button(box, T.KILL_KRABS, func(): play_ending(1))
	_button(box, T.KILL_PATRICK, func(): play_ending(2))
	_button(box, T.KILL_YOURSELF, func(): play_ending(3))

# the ending maps' level scripts: endin_1 music, three camera shots, the gunshot, back to the main menu
func play_ending(which: int):
	glog("ending %d" % which)
	Engine.time_scale = 1.0
	get_tree().paused = false
	if game: game.queue_free(); game = null
	if page: page.queue_free(); page = null
	music.stop()
	var name = "ending_%d" % which
	var root = _load_scene3d(name)
	if root == null: show_menu(); return
	var j = level_json(name)
	fade(false, 0.3)
	play_sound("endin_1")
	var sb = _ending_spongebob(root, j)
	if which == 3:
		# SpongeBob alone with the gun: standing, then the shot
		camera_at(j, "CameraActor_1", root)
		await _wait(5.0)
		camera_at(j, "CameraActor2", root)
		await _wait(5.0)
		play_sound("Gunshot_Sound_Effect")
		var black = ColorRect.new(); black.color = Color.BLACK; black.set_anchors_preset(Control.PRESET_FULL_RECT); ui.add_child(black); ui.move_child(black, 0)
		if sb: sb.queue_free()
		for a in ["Male_Laying_Pose_5", "gun_26", "blood_pool_35"]: set_actor_visible(root, a, true)
		await _wait(3.0)
		black.queue_free()
		camera_at(j, "CameraActor4", root)
		await _wait(10.0)
	else:
		camera_at(j, "CameraActor_1", root)
		await _wait(5.0)
		camera_at(j, "CameraActor2", root)
		await _wait(5.0)
		play_sound("Gunshot_Sound_Effect")
		if which == 1:
			set_actor_visible(root, "Dying_5", true); set_actor_visible(root, "blood_pool2_2", true); set_actor_visible(root, "mr__k_Drunk_Idle_2", false)
		else:
			set_actor_visible(root, "patrick_skel_Anim_5", true); set_actor_visible(root, "blood_pool2_2", true); set_actor_visible(root, "pat_Zombie_Idle_2", false)
		camera_at(j, "CameraActor3", root)
		await _wait(13.0)
	await fade(true, 0.6)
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

func _column(p, top) -> VBoxContainer:
	var b = VBoxContainer.new(); b.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	b.offset_left = -260; b.offset_right = 260; b.offset_top = top; b.offset_bottom = top + 420
	b.add_theme_constant_override("separation", 18); p.add_child(b); return b

func _row(p) -> HBoxContainer:
	var b = HBoxContainer.new(); b.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	b.offset_left = -400; b.offset_right = 400; b.offset_top = -130; b.offset_bottom = -40
	b.alignment = BoxContainer.ALIGNMENT_CENTER; b.add_theme_constant_override("separation", 60); p.add_child(b); return b

func _button(parent, text, cb, size := 46) -> Button:
	var b = Button.new(); b.text = text; b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(300, 76)
	var sb = StyleBoxFlat.new(); sb.bg_color = T.BUTTON_BG; sb.set_corner_radius_all(10); sb.content_margin_left = 18; sb.content_margin_right = 18
	var sh = sb.duplicate(); sh.bg_color = T.BUTTON_BG.lightened(0.25)
	b.add_theme_stylebox_override("normal", sb); b.add_theme_stylebox_override("hover", sh); b.add_theme_stylebox_override("pressed", sh)
	b.add_theme_font_override("font", font); b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", T.BUTTON_TEXT)
	b.add_theme_color_override("font_hover_color", T.BUTTON_TEXT); b.add_theme_color_override("font_pressed_color", T.BUTTON_TEXT)
	b.pressed.connect(func(): cb.call())
	parent.add_child(b); return b
