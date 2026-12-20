extends RefCounted
## Shared visual language. Resolve Fredoka after assets have been imported on a clean checkout.
const BODY := preload("res://assets/fonts/fredoka_body.tres")
const GOLD := Color("ffda86")
const MINT := Color("78f4da")
const INK := Color("111a32")
const TEXT := Color("fff6df")
const SOFT := Color("c7d8ed")

static func install(layer: CanvasLayer) -> void:
	# CanvasLayer boundaries need one theme per top-level control.
	var theme := Theme.new()
	theme.default_font = BODY
	theme.set_font("font","Label",BODY)
	theme.set_font("font","Button",BODY)
	for control in layer.get_children():
		if control is Control:
			control.theme = theme


static func style(fill: Color, edge: Color, radius := 14, border := 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_corner_radius_all(radius)
	s.set_border_width_all(border)
	return s


static func place(n: Control, x: float, y: float, w: float, h: float) -> void:
	n.position = Vector2(x,y)
	n.size = Vector2(w,h)


static func plate(parent: Node, rect: Rect2, fill := Color("121e37f7"), edge := Color("b48856"), radius := 20) -> Panel:
	var n := Panel.new()
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.accessibility_name = "Panel background"
	var s := style(fill, edge, radius)
	s.shadow_color = Color("040c2066")
	s.shadow_size = 9
	s.shadow_offset = Vector2(0,5)
	n.add_theme_stylebox_override("panel",s)
	parent.add_child(n)
	n.position = rect.position
	n.size = rect.size
	return n


static func caption(parent: Node, rect: Rect2, value: String, px := 18, color := TEXT) -> Label:
	var l := Label.new()
	l.text = value
	l.accessibility_name = value
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_color_override("font_color",color)
	l.add_theme_font_size_override("font_size",px)
	parent.add_child(l)
	l.position = rect.position
	l.size = rect.size
	return l


static func button(b: Button, gold := false, card := false) -> void:
	var normal := Color("ffcb69") if gold else Color("243958")
	var edge := Color("ffedaf") if gold else Color("496181")
	var fg := INK if gold else TEXT
	for state in ["normal","hover","pressed","hover_pressed"]:
		var s := style(normal if state == "normal" else normal.lightened(0.13),edge,16 if card else 12)
		s.border_width_bottom = 2 if "pressed" in state else 4
		if state == "hover":
			s.border_color = Color.WHITE
		b.add_theme_stylebox_override(state,s)
	for key in ["font_color","font_hover_color","font_focus_color","font_pressed_color","font_hover_pressed_color"]:
		b.add_theme_color_override(key,fg)
	var ring := style(Color.TRANSPARENT,MINT,19 if card else 15,3)
	ring.set_expand_margin_all(5)
	b.add_theme_stylebox_override("focus",ring)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
