extends CanvasLayer
## Status line, result banner and pause. Runs while the tree is paused so Esc/P can unpause.
## A10 run 6: the only writer of get_tree().paused, through set_paused() (Esc/P here; the pause menu and
## card screen of game/run_menus.gd call it). Esc/P do nothing while a card offer is open.

signal paused_changed(is_paused: bool)

@export var game_path: NodePath = ^".."

@onready var game: Game = get_node(game_path)
@onready var status: Label = $Status
@onready var banner: Label = $Banner
## A10 run 7 (Revision 10.1): the run-1 HUD/Element label is gone; HUD/ElementDisk (element_disk.gd)
## shows the current element and reads game.archer.current_element itself.
## A10 run 5 (CHANGE-BRIEF.md §7, Revision 6.8): a save warning is shown here for NOTICE_TIME seconds,
## until run 6 gives it a place on the title screen. Reads game.save_store only.
@onready var save_notice: Label = $SaveNotice
const NOTICE_TIME := 10.0
var _notice_store: SaveStore = null
var _notice_seen := 0
var _notice_left := 0.0
## Revision 23: "Boss in N s" in the last Tuning.BOSS_WARNING seconds before each Endless boss (made in _ready).
var boss_warning: Label


const KeepUI := preload("res://front/keep_ui.gd")
var gate_meter: ColorRect
var blessing: Label
var xp_note: Label
var card_limit := 0


func _layout_hud() -> void:
	for card: Dictionary in Tuning.CARDS.values():
		card_limit += int(card["max"])
	var board := KeepUI.plate(self, Rect2(12,10,529,50), Color("101c34ed"), Color("273c55"),12)
	move_child(board,0)
	KeepUI.place(status,25,13,507,30)
	status.add_theme_font_size_override("font_size",18)
	status.add_theme_constant_override("outline_size",0)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var track := KeepUI.plate(board,Rect2(16,33,497,8),KeepUI.INK,KeepUI.INK,3)
	gate_meter = ColorRect.new()
	gate_meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_child(gate_meter)
	gate_meter.position = Vector2(1,1)
	KeepUI.place($BossBar,563,15,540,80)
	boss_warning.position = Vector2(580,16)
	blessing = KeepUI.caption(self,Rect2(18,61,435,27),"",17,KeepUI.GOLD)
	blessing.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	blessing.add_theme_constant_override("outline_size",5)
	blessing.add_theme_color_override("font_outline_color",KeepUI.INK)
	var left := KeepUI.plate(self,Rect2(28,625,472,60),Color("111d34ec"),Color("536783"),12)
	var right := KeepUI.plate(self,Rect2(780,625,472,60),Color("111d34ec"),Color("536783"),12)
	var controls: Label = $Controls
	controls.text = "A / D   Move       Space   Switch arrow       Esc / P   Pause"
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	controls.add_theme_color_override("font_color",KeepUI.TEXT)
	controls.add_theme_constant_override("outline_size",0)
	KeepUI.place(controls,29,626,470,58)
	move_child(left,controls.get_index())
	KeepUI.caption(right,Rect2(0,4,472,26),"Left click   Mark target        Right click   Clear",16)
	KeepUI.caption(right,Rect2(0,29,472,24),"Without a mark, aim follows the nearest enemy.",15,KeepUI.SOFT)
	xp_note = KeepUI.caption(self,Rect2(44,683,300,23),"",15,KeepUI.GOLD)
	xp_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	xp_note.add_theme_color_override("font_outline_color",KeepUI.INK)
	xp_note.add_theme_constant_override("outline_size",5)
	KeepUI.place(save_notice,60,479,1160,56)
	move_child(save_notice,get_child_count()-1)


func _show_progress() -> void:
	var fraction := clampf(game.gate_hp/Tuning.GATE_HP,0.0,1.0)
	gate_meter.size = Vector2(495*fraction,6)
	gate_meter.color = KeepUI.MINT if fraction > 0.5 else (KeepUI.GOLD if fraction > 0.25 else Color("ff6a6b"))
	var lv := game.mods.blessing
	blessing.visible = game.cards_enabled() and lv > 0
	if blessing.visible:
		var bonus := Tuning.BLESSING_MAGIC[lv-1] + Tuning.BLESSING_MS_EXTRA[game.card_level(&"multishot")]
		blessing.text = "Mimi's Blessing  %d     +%d magic per volley" % [lv,int(bonus)]
	xp_note.visible = game.cards_enabled()
	if xp_note.visible:
		var bar = $CardBar
		xp_note.text = "%d / %d XP" % [bar.progress_kills,bar.progress_needed] if game.cards_taken.size() < card_limit else "All cards mastered"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Guarded: set only if this engine build has Control.accessibility_name (test_element_input prints which).
	if "accessibility_name" in save_notice:
		save_notice.set("accessibility_name", "Save file notice")
	save_notice.text = ""
	boss_warning = Label.new()
	boss_warning.name = "BossWarning"
	boss_warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_warning.position = Vector2(390, 176)
	boss_warning.size = Vector2(500, 32)
	boss_warning.add_theme_font_size_override("font_size", 24)
	boss_warning.add_theme_color_override("font_color", Color(1.0, 0.55, 0.3))
	boss_warning.add_theme_color_override("font_outline_color", Color("2b2b2b"))
	boss_warning.add_theme_constant_override("outline_size", 6)
	boss_warning.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_warning.visible = false
	add_child(boss_warning)
	_layout_hud()
	KeepUI.install(self)
	game.state_changed.connect(func(_s: Game.State) -> void: _refresh_banner())
	_refresh_banner()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and game.state == Game.State.PLAYING and game.card_offer.is_empty():
		set_paused(not get_tree().paused)
		get_viewport().set_input_as_handled()


## A10 run 6: the one place the tree is paused or resumed.
func set_paused(p: bool) -> void:
	get_tree().paused = p
	_refresh_banner()
	paused_changed.emit(p)


func _process(delta: float) -> void:
	_update_save_notice(delta)
	_show_progress()
	var left := game.boss_warning_left()
	boss_warning.visible = left > 0.0
	if boss_warning.visible:
		boss_warning.text = "Boss in %d s" % ceili(left)
		boss_warning.set("accessibility_name", boss_warning.text)
	var line := "Gate %d / %d     Time %s / %s     Kills %d" % [
		ceili(game.gate_hp), int(Tuning.GATE_HP), _clock(game.elapsed), _clock(Tuning.SURVIVE_TIME), game.kills]
	# A10 run 4 (minimal; run 6 brings the designed HUD): PROTOTYPE keeps today's line unchanged; the
	# other modes put their name first, and Endless shows the time survived instead of a limit.
	match game.mode:
		Game.Mode.PROTOTYPE:
			status.text = line
		Game.Mode.ENDLESS:
			status.text = "%s     Gate %d / %d     Survived %s     Kills %d" % [
				game.mode_name(), ceili(game.gate_hp), int(Tuning.GATE_HP), _clock(game.elapsed), game.kills]
			# A10 run 8b (Revision 15.2): the run-8 "Next card in N" text is replaced by HUD/CardBar.
		_:
			status.text = "%s     %s" % [game.mode_name(), line]


## Shows each new save warning once, for NOTICE_TIME seconds (the store warns at most once per case).
func _update_save_notice(delta: float) -> void:
	var st := game.save_store
	if st != _notice_store:
		_notice_store = st
		# A10 run 6: in a run the title started, a load warning is already on the title screen; only
		# warnings made during this run are shown here. main.tscn alone: unchanged (from 0).
		_notice_seen = st.warning_count() if st != null and game.menus_enabled else 0
	if st and st.warning_count() > _notice_seen:
		_notice_seen = st.warning_count()
		save_notice.text = st.warning_text()
		_notice_left = NOTICE_TIME
	elif _notice_left > 0.0:
		_notice_left -= delta
		if _notice_left <= 0.0:
			save_notice.text = ""


func _refresh_banner() -> void:
	# Menus render the same result on an opaque panel. Standalone runs use this banner.
	banner.visible = not game.menus_enabled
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
			banner.text = "Paused\nEsc / P to resume" if get_tree().paused and game.card_offer.is_empty() else ""


static func _clock(seconds: float) -> String:
	var s := int(seconds)
	return "%d:%02d" % [s / 60, s % 60]
