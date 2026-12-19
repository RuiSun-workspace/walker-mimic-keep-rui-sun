extends Control
## A10 run 8c (CHANGE-BRIEF.md Revision 17.6): the boss bar at the top of the screen. One row per live boss,
## oldest (lowest spawn_index) first: a Label with the boss's name and a drawn bar filled to hp / max_hp().
## Hidden while no boss is alive. Reads the enemies' is_boss(), boss_name(), hp, max_hp() and spawn_index;
## writes only its own visibility, drawing, row Labels and their accessibility names
## ("Boss: Straw Giant, 420 of 600 HP"). Runs while paused so it stays current under the card screen.

const ROW_H := 34.0
const BAR_H := 10.0
const BACK := Color(0.1, 0.11, 0.16, 0.8)
const FILL := Color(0.86, 0.22, 0.2)
const EDGE := Color("2b2b2b")

@export var game_path: NodePath = ^"../.."

@onready var game: Game = get_node(game_path)

var _labels: Array[Label] = []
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
	for s in bosses:
		_rows.append([s.boss_name(), s.hp, s.max_hp()])
	visible = not _rows.is_empty()
	while _labels.size() < _rows.size():
		var l := Label.new()
		l.add_theme_color_override("font_color", Color(1, 1, 1))
		l.add_theme_color_override("font_outline_color", EDGE)
		l.add_theme_constant_override("outline_size", 5)
		l.add_theme_font_size_override("font_size", 16)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(l)
		_labels.append(l)
	for i in _labels.size():
		var l := _labels[i]
		l.visible = i < _rows.size()
		if not l.visible:
			continue
		var r: Array = _rows[i]
		l.position = Vector2(0, i * ROW_H - 2.0)
		l.size = Vector2(size.x, 20)
		if l.text != r[0]:
			l.text = r[0]
		l.set("accessibility_name", "Boss: %s, %d of %d HP" % [r[0], ceili(r[1]), roundi(r[2])])
	queue_redraw()


func _draw() -> void:
	for i in _rows.size():
		var r: Array = _rows[i]
		var y := i * ROW_H + 20.0
		var back := Rect2(0, y, size.x, BAR_H)
		draw_rect(back, BACK, true)
		draw_rect(Rect2(0, y, size.x * clampf(float(r[1]) / float(r[2]), 0.0, 1.0), BAR_H), FILL, true)
		draw_rect(back, EDGE, false, 2.0)
