extends Control
## A10 run 8c (CHANGE-BRIEF.md Revision 17.6): the boss bar at the top of the screen. One row per live boss,
## oldest (lowest spawn_index) first: a Label with the boss's name and a drawn bar filled to hp / max_hp().
## Hidden while no boss is alive. Reads the enemies' is_boss(), boss_name(), hp, max_hp() and spawn_index;
## writes only its own visibility, drawing, row Labels and their accessibility names
## ("Boss: Straw Giant, 420 of 600 HP"). Runs while paused so it stays current under the card screen.

const ROW_H := 40.0
const BAR_H := 7.0
const BACK := Color(0.1, 0.11, 0.16, 0.8)
const FILL := Color("ff7363")
const EDGE := Color("121d35")

@export var game_path: NodePath = ^"../.."

@onready var game: Game = get_node(game_path)

var _labels: Array[Label] = []
## Revision 21 (Endless review): one short note per row, right-aligned beside the name, saying what the weakness
## is doing now (notes()); the Slime Mother's bar also marks its 50 % split line until it has split.
var _notes: Array[Label] = []
var _note_text: Array[String] = []
var _split_mark: Array[float] = []    # -1 or the fraction where a line is drawn
var _rows: Array = []                 # [name, hp, max] per live boss (read-only for tests: rows())


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set("accessibility_name", "Boss health")
	_update()


func _process(_delta: float) -> void:
	_update()


## [[name, hp, max_hp], ...] for the bosses shown, oldest first.
func rows() -> Array:
	return _rows.duplicate(true)


## The note shown beside each row's name, oldest boss first (read-only for tests).
func notes() -> Array[String]:
	return _note_text.duplicate()


static func note_for(s: Scarecrow) -> String:
	match s.enemy_type():
		&"straw_giant":
			if s.is_burning():
				return "Burning: no Stomp, no summons"
			if s.has_method(&"is_enraged") and s.call(&"is_enraged"):
				return "Enraged: fast"
		&"iron_colossus":
			if s.is_chilled():
				return "Chilled: no Charge, no summons, lightning x2"
			if s.has_method(&"is_bulwark_up") and s.call(&"is_bulwark_up"):
				return "Bulwark: takes 25 %"
		&"slime_mother":
			if s.is_frozen():
				return "Frozen %.1f s: double damage" % s.freeze_time_left
			if s.is_freeze_immune():
				return "Ice immune %.1f s" % s.freeze_immune_left
	return ""


## The accessibility name of row i's Label ("" if there is no such row).
func row_name(i: int) -> String:
	return str(_labels[i].get("accessibility_name")) if i < _rows.size() else ""


func _update() -> void:
	var bosses: Array[Scarecrow] = []
	# By path: this node is ready before Main, whose @onready `enemies` is still null then.
	var box: Node = game.get_node_or_null("World/Enemies") if game != null else null
	if box != null:
		for c in box.get_children():
			var s := c as Scarecrow
			if s != null and s.is_boss() and not s.is_dead() and not s.is_queued_for_deletion():
				bosses.append(s)
	bosses.sort_custom(func(a: Scarecrow, b: Scarecrow) -> bool: return a.spawn_index < b.spawn_index)
	_rows.clear()
	_note_text.clear()
	_split_mark.clear()
	for s in bosses:
		_rows.append([s.boss_name(), s.hp, s.max_hp()])
		_note_text.append(note_for(s))
		var split := s.enemy_type() == &"slime_mother" and not bool(s.get(&"split_done"))
		_split_mark.append(Tuning.MOTHER_SPLIT_HP if split else -1.0)
	visible = not _rows.is_empty()
	while _labels.size() < _rows.size():
		var l := Label.new()
		l.add_theme_color_override("font_color", Color(1, 1, 1))
		l.add_theme_color_override("font_outline_color", EDGE)
		l.add_theme_constant_override("outline_size", 1)
		l.add_theme_font_size_override("font_size", 16)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(l)
		_labels.append(l)
	for i in _notes.size():
		_notes[i].visible = i < _rows.size()
	for i in _labels.size():
		var l := _labels[i]
		l.visible = i < _rows.size()
		if not l.visible:
			continue
		var r: Array = _rows[i]
		l.position = Vector2(48, i * ROW_H + 1.0)
		l.size = Vector2(160, 20)
		if l.text != r[0]:
			l.text = r[0]
		while _notes.size() <= i:
			var n := Label.new()
			n.add_theme_color_override("font_color", Color(1.0, 0.9, 0.55))
			n.add_theme_color_override("font_outline_color", EDGE)
			n.add_theme_constant_override("outline_size", 1)
			n.add_theme_font_size_override("font_size", 14)
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			n.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(n)
			_notes.append(n)
		_notes[i].position = Vector2(176, i * ROW_H + 2)
		_notes[i].size = Vector2(size.x-191, 20)
		_notes[i].text = _note_text[i]
		# Revision 31: the max is shown with ceili too (was roundi): R31's boss HP is fractional (350 x 1.15 = 402.4999...),
		# and roundi gave "403 of 402".
		l.set("accessibility_name", "Boss: %s, %d of %d HP" % [r[0], ceili(r[1]), ceili(r[2])])
	queue_redraw()


const TRIM := preload("res://art/regalia/trim.gd")
const KINGS := {
	"Straw Giant":preload("res://art/siege/straw.png"),
	"Iron Colossus":preload("res://art/siege/iron.png"),
	"Slime Mother":preload("res://art/siege/slime.png")
}
const HEAD := {
	"Straw Giant":Rect2(127,27,246,199),
	"Iron Colossus":Rect2(112,50,277,172),
	"Slime Mother":Rect2(116,94,280,260)
}


func _draw() -> void:
	var n := _rows.size()
	if n == 0:
		return
	TRIM.plate(self,Rect2(0,0,size.x,n*ROW_H+1),12)
	for i in n:
		var r: Array = _rows[i]
		var y := float(i*ROW_H)
		if i > 0:
			draw_line(Vector2(16,y),Vector2(size.x-16,y),Color("5c6784"),1.0,true)
		# Small portraits are cropped from the exact same boss pose as the field.
		var c := Vector2(25,y+20)
		draw_circle(c,15.5,TRIM.INK,true,-1,true)
		draw_circle(c,15.5,Color("ac8249"),false,1.5,true)
		if KINGS.has(r[0]):
			var from: Rect2 = HEAD[r[0]]
			var dim := Vector2(34,34*from.size.y/from.size.x)
			draw_texture_rect_region(KINGS[r[0]],Rect2(c-dim*.5,dim),from,Color.WHITE,false,true)
		var track := Rect2(48,y+25,size.x-64,BAR_H)
		TRIM.meter(self,track,clampf(float(r[1])/float(r[2]),0,1),Color("ff665d"),10)
		if _split_mark[i] > 0.0:
			var x := track.position.x+track.size.x*_split_mark[i]
			draw_line(Vector2(x,y+22),Vector2(x,y+35),TRIM.INK,4)
			TRIM.gem(self,Vector2(x,y+28.5),5.2,TRIM.PALE)
