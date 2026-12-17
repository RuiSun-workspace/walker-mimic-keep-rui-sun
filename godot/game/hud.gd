extends CanvasLayer
## Status line, result banner and pause. Runs while the tree is paused so Esc/P can unpause.

@export var game_path: NodePath = ^".."

@onready var game: Game = get_node(game_path)
@onready var status: Label = $Status
@onready var banner: Label = $Banner
## A10 run 1 stand-in for the element disk (CHANGE-BRIEF.md §2.7): reads game.archer.current_element only.
@onready var element_label: Label = $Element


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Guarded: set only if this engine build has Control.accessibility_name (test_element_input prints which).
	if "accessibility_name" in element_label:
		element_label.set("accessibility_name", "Current arrow element")
	game.state_changed.connect(func(_s: Game.State) -> void: _refresh_banner())
	_refresh_banner()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and game.state == Game.State.PLAYING:
		get_tree().paused = not get_tree().paused
		_refresh_banner()
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	status.text = "Gate %d / %d     Time %s / %s     Burned down %d" % [
		ceili(game.gate_hp), int(Tuning.GATE_HP), _clock(game.elapsed), _clock(Tuning.SURVIVE_TIME), game.kills]
	var e: StringName = game.archer.current_element
	element_label.text = "Arrow: %s" % String(e).to_upper()
	element_label.add_theme_color_override("font_color", Tuning.ELEMENT_COLORS[e])


func _refresh_banner() -> void:
	match game.state:
		Game.State.WON:
			banner.text = "Mimi is safe!\nR / Enter to play again"
		Game.State.LOST:
			banner.text = "The gate fell...\nR / Enter to try again"
		_:
			banner.text = "Paused\nEsc / P to resume" if get_tree().paused else ""


static func _clock(seconds: float) -> String:
	var s := int(seconds)
	return "%d:%02d" % [s / 60, s % 60]
