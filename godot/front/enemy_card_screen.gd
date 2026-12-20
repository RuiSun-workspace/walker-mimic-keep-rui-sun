extends CanvasLayer
## A10 run 6 (CHANGE-BRIEF.md §2.5, Revision 7.2): the enemy card shown before every mode. One row per
## enemy the mode contains: its icon and one line of facts (facts, never tactics). The fact lines are
## Rui's, Revision 7.2, word for word. Focus order: Start, Back (wraps). Esc = Back.

signal start_chosen(mode: Game.Mode)
signal back_chosen(from: Control)

const MenuUtil := preload("res://front/menu_util.gd")
const EnemyIcon := preload("res://front/enemy_icon.gd")

## The enemies of each mode, in the order they are listed (§2.5, Revision 4.1, 4.2, 4.4).
const ENEMIES := {
	Game.Mode.ENCOUNTER_1: [&"scarecrow", &"slime"],
	Game.Mode.ENCOUNTER_2: [&"shield", &"iron", &"slime"],
	Game.Mode.ENDLESS: [&"scarecrow", &"shield", &"iron", &"slime"],
}
const NAMES := {
	&"scarecrow": "Scarecrow",
	&"shield": "Wooden-shield scarecrow",
	&"iron": "Iron",
	&"slime": "Water slime",
}
## Revision 7.2 (Rui), exactly.
const FACTS := {
	&"scarecrow": "Straw. Catches fire.",
	&"shield": "Arrows chip its shield; fire burns it faster.",     # Revision 15.4 (was Revision 7.2's line)
	&"iron": "Fire and plain arrows barely hurt it. Lightning runs through it.",
	&"slime": "Very fast, comes in threes, does not burn. Lightning runs through it; ice freezes it.",
}
const HEADINGS := {
	Game.Mode.ENCOUNTER_1: "Encounter 1: the fast enemy",
	Game.Mode.ENCOUNTER_2: "Encounter 2: who first",
	Game.Mode.ENDLESS: "Endless",
}

var mode: Game.Mode = Game.Mode.ENCOUNTER_1
var _from: Control = null

@onready var root: Control = $Root
@onready var heading: Label = $Root/Heading
@onready var rows: VBoxContainer = $Root/Rows
@onready var start_btn: Button = $Root/Buttons/Start
@onready var back_btn: Button = $Root/Buttons/Back


const KeepUI := preload("res://front/keep_ui.gd")


func _apply_skin() -> void:
	var art := preload("res://front/twilight.gd").new()
	art.show_mimi = false
	$Root/Backdrop.add_child(art)
	KeepUI.plate($Root/Backdrop,Rect2(155,22,970,676))
	heading.add_theme_constant_override("outline_size",0)
	KeepUI.place(heading,165,42,950,60)
	KeepUI.place($Root/Sub,165,104,950,40)
	KeepUI.place(rows,210,160,860,392)
	KeepUI.button(start_btn,true)
	KeepUI.button(back_btn)


func _ready() -> void:
	_apply_skin()
	KeepUI.install(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	MenuUtil.name_it(root, "Enemy card")
	MenuUtil.name_it($Root/Backdrop, "Enemy card backdrop")
	MenuUtil.name_it($Root/Sub, "Enemies in this mode")
	MenuUtil.name_it(start_btn, "Start")
	MenuUtil.name_it(back_btn, "Back to the title")
	MenuUtil.chain([start_btn, back_btn], true)
	start_btn.pressed.connect(func() -> void: start_chosen.emit(mode))
	back_btn.pressed.connect(_back)


func is_open() -> bool:
	return root.visible


## The enemy types listed now, in order (tests read this and each row's labels).
func listed() -> Array:
	return ENEMIES[mode].duplicate()


func open(m: Game.Mode, from: Control = null) -> void:
	mode = m
	_from = from
	heading.text = HEADINGS[m]
	$Root/Sub.text = "Hold the gate. A boss arrives every 2:30. Your first three boss kills grant Blessings." if m == Game.Mode.ENDLESS else "Hold the gate for 90 seconds. Learn which enemies to target first."
	$Root/Sub.accessibility_name = $Root/Sub.text
	MenuUtil.name_it(heading, HEADINGS[m])
	for c in rows.get_children():
		rows.remove_child(c)
		c.queue_free()
	for type: StringName in ENEMIES[m]:
		rows.add_child(_row(type))
	root.show()
	MenuUtil.focus_later(start_btn)


func close() -> void:
	MenuUtil.close(root)


func _row(type: StringName) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "Row_%s" % type
	row.add_theme_constant_override("separation", 20)
	var icon := EnemyIcon.new()
	icon.name = "Icon"
	icon.look = type
	MenuUtil.name_it(icon, "%s icon" % NAMES[type])
	row.add_child(icon)
	var text := VBoxContainer.new()
	text.name = "Text"
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name_label := Label.new()
	name_label.name = "Name"
	name_label.text = NAMES[type]
	name_label.add_theme_font_size_override("font_size", 24)
	name_label.add_theme_color_override("font_color", Color(1, 0.86, 0.55))
	MenuUtil.name_it(name_label, NAMES[type])
	var fact := Label.new()
	fact.name = "Fact"
	fact.text = FACTS[type]
	fact.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fact.add_theme_font_size_override("font_size", 19)
	MenuUtil.name_it(fact, FACTS[type])
	text.add_child(name_label)
	text.add_child(fact)
	row.add_child(text)
	return row


func _back() -> void:
	close()
	back_chosen.emit(_from)


func _unhandled_input(event: InputEvent) -> void:
	if root.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()
