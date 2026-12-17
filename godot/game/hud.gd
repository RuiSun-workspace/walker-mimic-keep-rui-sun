extends CanvasLayer
## Status line, result banner and pause. Runs while the tree is paused so Esc/P can unpause.

@export var game_path: NodePath = ^".."

@onready var game: Game = get_node(game_path)
@onready var status: Label = $Status
@onready var banner: Label = $Banner
## A10 run 1 stand-in for the element disk (CHANGE-BRIEF.md §2.7): reads game.archer.current_element only.
@onready var element_label: Label = $Element
## A10 run 5 (CHANGE-BRIEF.md §7, Revision 6.8): a save warning is shown here for NOTICE_TIME seconds,
## until run 6 gives it a place on the title screen. Reads game.save_store only.
@onready var save_notice: Label = $SaveNotice
const NOTICE_TIME := 10.0
var _notice_store: SaveStore = null
var _notice_seen := 0
var _notice_left := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Guarded: set only if this engine build has Control.accessibility_name (test_element_input prints which).
	if "accessibility_name" in element_label:
		element_label.set("accessibility_name", "Current arrow element")
	if "accessibility_name" in save_notice:
		save_notice.set("accessibility_name", "Save file notice")
	save_notice.text = ""
	game.state_changed.connect(func(_s: Game.State) -> void: _refresh_banner())
	_refresh_banner()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and game.state == Game.State.PLAYING:
		get_tree().paused = not get_tree().paused
		_refresh_banner()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_update_save_notice(delta)
	var line := "Gate %d / %d     Time %s / %s     Burned down %d" % [
		ceili(game.gate_hp), int(Tuning.GATE_HP), _clock(game.elapsed), _clock(Tuning.SURVIVE_TIME), game.kills]
	# A10 run 4 (minimal; run 6 brings the designed HUD): PROTOTYPE keeps today's line unchanged; the
	# other modes put their name first, and Endless shows the time survived instead of a limit.
	match game.mode:
		Game.Mode.PROTOTYPE:
			status.text = line
		Game.Mode.ENDLESS:
			status.text = "%s     Gate %d / %d     Survived %s     Burned down %d" % [
				game.mode_name(), ceili(game.gate_hp), int(Tuning.GATE_HP), _clock(game.elapsed), game.kills]
		_:
			status.text = "%s     %s" % [game.mode_name(), line]
	var e: StringName = game.archer.current_element
	element_label.text = "Arrow: %s" % String(e).to_upper()
	element_label.add_theme_color_override("font_color", Tuning.ELEMENT_COLORS[e])


## Shows each new save warning once, for NOTICE_TIME seconds (the store warns at most once per case).
func _update_save_notice(delta: float) -> void:
	var st := game.save_store
	if st != _notice_store:
		_notice_store = st
		_notice_seen = 0
	if st and st.warning_count() > _notice_seen:
		_notice_seen = st.warning_count()
		save_notice.text = st.warning_text()
		_notice_left = NOTICE_TIME
	elif _notice_left > 0.0:
		_notice_left -= delta
		if _notice_left <= 0.0:
			save_notice.text = ""


func _refresh_banner() -> void:
	match game.state:
		Game.State.WON:
			if game.mode == Game.Mode.PROTOTYPE:
				banner.text = "Mimi is safe!\nR / Enter to play again"
			else:
				banner.text = "%s cleared, gate %d / %d\nR / Enter to play again" % [
					game.mode_name(), ceili(game.gate_hp), int(Tuning.GATE_HP)]
		Game.State.LOST:
			if game.mode == Game.Mode.ENDLESS:
				banner.text = "The gate fell after %s\nR / Enter to try again" % _clock(game.elapsed)
			else:
				banner.text = "The gate fell...\nR / Enter to try again"
		_:
			banner.text = "Paused\nEsc / P to resume" if get_tree().paused else ""


static func _clock(seconds: float) -> String:
	var s := int(seconds)
	return "%d:%02d" % [s / 60, s % 60]
