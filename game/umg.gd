# The original's UMG widget blueprints, rebuilt as Godot Controls from the WidgetTree that ue2godot exported
# (res://ui/<widget>.json: every widget and slot of the class's tree with its own saved properties).
#   CanvasPanelSlot LayoutData: anchors (min/max), offsets (left/top + width/height for point anchors, margins
#   for stretched ones) and alignment, in Unreal's 1920x1080 design units: scaled by the screen's shortest side
#   / 1080 (Unreal's default DPI curve).
#   TextBlock: text, font + size (Slate points at 96 DPI: px = size * 4/3), colour, justification, wrapping.
#   Image: brush texture or a plain quad, tint x ColorAndOpacity.   Button: Unreal's default button look, its
#   BackgroundColor, the content centred.   ProgressBar: Unreal's default bar, the fill colour.
#   Visibility: Hidden/Collapsed start hidden.
extends RefCounted
class_name UMG

const DESIGN_H := 1080.0

# Build widget `widget` into `parent` (a full-screen Control). Returns {widget name: Control, "": root}.
static func build(widget: String, parent: Control, font: Font, safe := Rect2()) -> Dictionary:
	var path = "res://ui/%s.json" % widget
	if not FileAccess.file_exists(path): push_error("UMG: no " + path); return {}
	var arr = JSON.parse_string(FileAccess.get_file_as_string(path))
	var by_path := {}
	for o in arr: by_path[_key(o)] = o
	var vp: Vector2 = parent.get_viewport_rect().size
	if safe.size == Vector2.ZERO: safe = Rect2(Vector2.ZERO, vp)
	var s: float = min(safe.size.x, safe.size.y) / DESIGN_H
	var ctx := {"by": by_path, "s": s, "font": font, "out": {}}
	var tree = null
	for o in arr:
		if o["Type"] == "WidgetTree": tree = o
	if tree == null: return {}
	var root_ref = tree["Properties"].get("RootWidget")
	var root = Control.new(); root.name = widget; root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.position = safe.position; root.size = safe.size
	parent.add_child(root)
	if root_ref:
		var rw = _make(ctx, by_path.get(_ref(root_ref)))
		if rw:
			rw.set_anchors_preset(Control.PRESET_FULL_RECT); rw.offset_left = 0; rw.offset_top = 0; rw.offset_right = 0; rw.offset_bottom = 0
			root.add_child(rw)
	ctx["out"][""] = root
	return ctx["out"]

# Unreal object paths: "Type'Pkg:Outer.Name'" -> "Pkg.Outer.Name"
static func _ref(r) -> String:
	if r == null: return ""
	var n = str(r.get("ObjectName", ""))
	var a = n.find("'"); var b = n.rfind("'")
	if a >= 0 and b > a: n = n.substr(a + 1, b - a - 1)
	return n.replace(":", ".")

static func _key(o) -> String:
	var outer = _ref(o.get("Outer")) if o.has("Outer") else ""
	return (outer + "." + str(o["Name"])) if outer != "" else str(o["Name"])

static func _col(c, def := Color.WHITE) -> Color:
	if c == null: return def
	if c.has("SpecifiedColor"): c = c["SpecifiedColor"]
	if c.has("Hex"):   # Unreal writes the sRGB value: RRGGBB, or AARRGGBB when not opaque
		var h = str(c["Hex"])
		if h.length() == 8: return Color.html("#" + h.substr(2, 6) + h.substr(0, 2))
		if h.length() == 6: return Color.html("#" + h)
	return Color(float(c.get("R", 1)), float(c.get("G", 1)), float(c.get("B", 1))).linear_to_srgb() * Color(1, 1, 1, float(c.get("A", 1)))

static func _make(ctx: Dictionary, o) -> Control:
	if o == null: return null
	var p: Dictionary = o.get("Properties", {})
	var s: float = ctx["s"]
	var c: Control
	match str(o["Type"]):
		"CanvasPanel":
			c = Control.new(); c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var kids := []
			for sr in p.get("Slots", []):
				var slot = ctx["by"].get(_ref(sr))
				if slot == null: continue
				var child = _make(ctx, ctx["by"].get(_ref(slot["Properties"].get("Content"))))
				if child == null: continue
				_layout(child, slot["Properties"], s)
				kids.append([int(slot["Properties"].get("ZOrder", 0)), kids.size(), child])
			kids.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
			for k in kids: c.add_child(k[2])
		"TextBlock":
			var l = Label.new(); c = l
			var t = p.get("Text", {})
			l.text = str(t.get("LocalizedString", t.get("SourceString", ""))).replace("\r", "") if t is Dictionary else ""
			var f = p.get("Font", {})
			var size = float(f.get("Size", 24)) if f is Dictionary and f.get("Size") != null else 24.0
			l.add_theme_font_override("font", ctx["font"])
			l.add_theme_font_size_override("font_size", maxi(1, int(round(size * 4.0 / 3.0 * s))))
			l.add_theme_color_override("font_color", _col(p.get("ColorAndOpacity"), Color.WHITE))
			if p.has("ShadowOffset") or p.has("ShadowColorAndOpacity"):
				var so = p.get("ShadowOffset", {"X": 1, "Y": 1})
				l.add_theme_color_override("font_shadow_color", _col(p.get("ShadowColorAndOpacity"), Color(0, 0, 0, 0)))
				l.add_theme_constant_override("shadow_offset_x", int(float(so.get("X", 1)) * s)); l.add_theme_constant_override("shadow_offset_y", int(float(so.get("Y", 1)) * s))
			match str(p.get("Justification", "")):
				"ETextJustify::Center": l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				"ETextJustify::Right": l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			if bool(p.get("AutoWrapText", false)): l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		"Image":
			var brush = p.get("Brush", {})
			var tint = _col(brush.get("TintColor"), Color.WHITE) * _col(p.get("ColorAndOpacity"), Color.WHITE)
			var res = brush.get("ResourceObject")
			var tex: Texture2D = null
			if res:
				var tp = "res://assets/tex/" + str(res.get("ObjectPath", "")).split(".")[0] + ".png"
				if ResourceLoader.exists(tp): tex = load(tp)
			if tex:
				var tr = TextureRect.new(); tr.texture = tex; tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tr.stretch_mode = TextureRect.STRETCH_SCALE; tr.modulate = tint; c = tr
			else:
				var cr = ColorRect.new(); cr.color = tint; c = cr
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		"ProgressBar":
			var pb = ProgressBar.new(); pb.show_percentage = false; pb.min_value = 0.0; pb.max_value = 1.0; pb.step = 0.0
			pb.value = float(p.get("Percent", 0.0))
			var bg = StyleBoxFlat.new(); bg.bg_color = Color(0.2, 0.2, 0.2); bg.set_corner_radius_all(int(2 * s) + 1)
			var fg = StyleBoxFlat.new(); fg.bg_color = _col(p.get("FillColorAndOpacity"), Color(0, 0.5, 1.0)); fg.set_corner_radius_all(int(2 * s) + 1)
			pb.add_theme_stylebox_override("background", bg); pb.add_theme_stylebox_override("fill", fg)
			pb.mouse_filter = Control.MOUSE_FILTER_IGNORE; c = pb
		"Button":
			var b = Button.new(); b.focus_mode = Control.FOCUS_NONE; c = b
			var bgc = _col(p.get("BackgroundColor"), Color.WHITE)
			# Unreal's default button image: a light grey rounded box (brighter hovered, darker pressed), times BackgroundColor
			for st in [["normal", 0.85], ["hover", 1.0], ["pressed", 0.6], ["disabled", 0.5], ["focus", 0.85]]:
				var sb = StyleBoxFlat.new(); sb.bg_color = Color(st[1], st[1], st[1]) * bgc; sb.set_corner_radius_all(int(4 * s) + 1)
				if st[0] == "focus": sb.draw_center = false
				b.add_theme_stylebox_override(st[0], sb)
			for sr in p.get("Slots", []):
				var slot = ctx["by"].get(_ref(sr))
				if slot == null: continue
				var child = _make(ctx, ctx["by"].get(_ref(slot["Properties"].get("Content"))))
				if child == null: continue
				child.set_anchors_preset(Control.PRESET_FULL_RECT)
				var pad = slot["Properties"].get("Padding", {"Left": 4, "Top": 2, "Right": 4, "Bottom": 2})
				child.offset_left = float(pad.get("Left", 4)) * s; child.offset_top = float(pad.get("Top", 2)) * s
				child.offset_right = -float(pad.get("Right", 4)) * s; child.offset_bottom = -float(pad.get("Bottom", 2)) * s
				if child is Label:
					child.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; child.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				child.modulate = _col(p.get("ColorAndOpacity"), Color.WHITE)
				b.add_child(child)
		_:
			c = Control.new(); c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.name = str(o["Name"]).validate_node_name()
	var vis = str(p.get("Visibility", "ESlateVisibility::Visible"))
	c.visible = not (vis.ends_with("Hidden") or vis.ends_with("Collapsed"))
	if p.has("RenderOpacity"): c.modulate.a *= float(p["RenderOpacity"])
	ctx["out"][str(o["Name"])] = c
	return c

# CanvasPanelSlot: anchors + offsets (+ alignment) -> Godot anchors + offsets
static func _layout(c: Control, sp: Dictionary, s: float):
	var ld = sp.get("LayoutData", {})
	var off = ld.get("Offsets", {"Left": 0, "Top": 0, "Right": 100, "Bottom": 30})
	var an = ld.get("Anchors", {"Minimum": {"X": 0, "Y": 0}, "Maximum": {"X": 0, "Y": 0}})
	var al = ld.get("Alignment", {"X": 0, "Y": 0})
	var mn = Vector2(float(an["Minimum"]["X"]), float(an["Minimum"]["Y"])); var mx = Vector2(float(an["Maximum"]["X"]), float(an["Maximum"]["Y"]))
	var L = float(off.get("Left", 0)); var T = float(off.get("Top", 0)); var R = float(off.get("Right", 100)); var B = float(off.get("Bottom", 30))
	c.anchor_left = mn.x; c.anchor_right = mx.x; c.anchor_top = mn.y; c.anchor_bottom = mx.y
	if is_equal_approx(mn.x, mx.x):
		var x0 = L - float(al.get("X", 0)) * R
		c.offset_left = x0 * s; c.offset_right = (x0 + R) * s
	else:
		c.offset_left = L * s; c.offset_right = -R * s
	if is_equal_approx(mn.y, mx.y):
		var y0 = T - float(al.get("Y", 0)) * B
		c.offset_top = y0 * s; c.offset_bottom = (y0 + B) * s
	else:
		c.offset_top = T * s; c.offset_bottom = -B * s
