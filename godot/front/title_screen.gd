extends CanvasLayer
## A10 run 6 (CHANGE-BRIEF.md §2.5, §2.7, Revision 7): the title screen. Level 1 and Level 2 are shown
## disabled ("coming soon", focus_mode NONE so ↑/↓ skip them) until run 7 gives them content (§13 T6), so
## the layout does not change later. Focus order: Encounter 1, Encounter 2, Endless, Settings, Quit (wraps).
## Shows the saved records and the latest save warning; reads the store only (never writes it).
## Esc does nothing here (Revision 7.3).

signal mode_chosen(mode: Game.Mode, from: Control)
signal settings_chosen(from: Control)
signal quit_chosen

const MenuUtil := preload("res://front/menu_util.gd")

## Set by front/app.gd; read only.
var store: SaveStore = null

@onready var root: Control = $Root
@onready var level_1: Button = $Root/Menu/Level1Row/Level1
@onready var level_2: Button = $Root/Menu/Level2Row/Level2
@onready var encounter_1: Button = $Root/Menu/Encounter1Row/Encounter1
@onready var encounter_2: Button = $Root/Menu/Encounter2Row/Encounter2
@onready var endless: Button = $Root/Menu/EndlessRow/Endless
@onready var settings_btn: Button = $Root/Menu/SettingsRow/Settings
@onready var quit_btn: Button = $Root/Menu/QuitRow/Quit
@onready var encounter_1_record: Label = $Root/Menu/Encounter1Row/Encounter1Record
@onready var encounter_2_record: Label = $Root/Menu/Encounter2Row/Encounter2Record
@onready var endless_record: Label = $Root/Menu/EndlessRow/EndlessRecord
@onready var save_warning: Label = $Root/SaveWarning


const KeepUI := preload("res://front/keep_ui.gd")


func _apply_skin() -> void:
	var art := preload("res://front/twilight.gd").new()
	$Root/Backdrop.add_child(art)
	var title: Label = $Root/GameTitle
	title.add_theme_font_size_override("font_size",108)
	title.add_theme_color_override("font_color",KeepUI.GOLD)
	title.add_theme_color_override("font_outline_color",KeepUI.INK)
	title.add_theme_color_override("font_shadow_color",Color("a05635"))
	title.add_theme_constant_override("shadow_offset_y",6)
	title.add_theme_constant_override("shadow_outline_size",5)
	title.add_theme_constant_override("outline_size",15)
	KeepUI.place(title,8,78,736,142)
	$Root/Subtitle.add_theme_font_size_override("font_size",24)
	$Root/Subtitle.add_theme_color_override("font_color",KeepUI.TEXT)
	KeepUI.place($Root/Subtitle,26,217,700,40)
	var paper := KeepUI.plate($Root/Backdrop,Rect2(732,55,488,575))
	KeepUI.caption(paper,Rect2(0,20,488,44),"Choose a mode",31,KeepUI.GOLD)
	var menu: VBoxContainer = $Root/Menu
	KeepUI.place(menu,768,136,416,450)
	menu.add_theme_constant_override("separation",14)
	for btn: Button in [encounter_1,encounter_2,endless,settings_btn,quit_btn]:
		var row := btn.get_parent() as Control
		MenuUtil.name_it(row,btn.text + " row")
		var featured := btn == endless
		var simple := btn == settings_btn or btn == quit_btn
		var h := 48 if simple else (98 if featured else 84)
		row.custom_minimum_size = Vector2(416,h)
		btn.custom_minimum_size = Vector2(416,h)
		KeepUI.place(btn,0,0,416,h)
		KeepUI.button(btn,featured)
		btn.add_theme_font_size_override("font_size",32 if featured else (20 if simple else 23))
		if simple:
			continue
		for state in ["normal","hover","pressed","hover_pressed"]:
			btn.get_theme_stylebox(state).content_margin_bottom = 29
		var record := row.get_child(1) as Label
		record.mouse_filter = Control.MOUSE_FILTER_IGNORE
		record.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		record.add_theme_font_size_override("font_size",17)
		record.add_theme_color_override("font_color",Color("634428") if featured else KeepUI.SOFT)
		KeepUI.place(record,0,h-36,416,27)
	$Root/Hint.text = "Up / Down   to choose      Enter / Space   to confirm"
	$Root/Hint.add_theme_color_override("font_color",KeepUI.SOFT)
	KeepUI.place($Root/Hint,740,577,472,32)
	$Root/SaveWarning.add_theme_constant_override("outline_size",6)
	$Root/SaveWarning.add_theme_color_override("font_outline_color",KeepUI.INK)


func _ready() -> void:
	_apply_skin()
	KeepUI.install(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	MenuUtil.name_it(root, "Title screen")
	MenuUtil.name_it($Root/Backdrop, "Title backdrop")
	MenuUtil.name_it($Root/GameTitle, "Mimic Keep")
	MenuUtil.name_it($Root/Subtitle, "Defend Mimi from the castle wall")
	MenuUtil.name_it(level_1, "Level 1, coming soon, not available yet")
	MenuUtil.name_it(level_2, "Level 2, coming soon, not available yet")
	MenuUtil.name_it(encounter_1, "Encounter 1: the fast enemy")
	MenuUtil.name_it(encounter_2, "Encounter 2: who first")
	MenuUtil.name_it(endless, "Endless")
	MenuUtil.name_it(settings_btn, "Settings")
	MenuUtil.name_it(quit_btn, "Quit the game")
	MenuUtil.name_it(encounter_1_record, "Encounter 1 record")
	MenuUtil.name_it(encounter_2_record, "Encounter 2 record")
	MenuUtil.name_it(endless_record, "Endless best time")
	MenuUtil.name_it($Root/Hint, "Controls")
	MenuUtil.name_it(save_warning, "Save file notice")
	for b: Button in [level_1, level_2]:
		b.disabled = true
		b.focus_mode = Control.FOCUS_NONE
	# Revision 23 (Rui's tuning plan): the teaching levels are not built for this submission, so their rows are hidden
	# (still present, disabled and unfocusable).
	$Root/Menu/Level1Row.visible = false
	$Root/Menu/Level2Row.visible = false
	MenuUtil.chain([encounter_1, encounter_2, endless, settings_btn, quit_btn], true)
	encounter_1.pressed.connect(func() -> void: mode_chosen.emit(Game.Mode.ENCOUNTER_1, encounter_1))
	encounter_2.pressed.connect(func() -> void: mode_chosen.emit(Game.Mode.ENCOUNTER_2, encounter_2))
	endless.pressed.connect(func() -> void: mode_chosen.emit(Game.Mode.ENDLESS, endless))
	settings_btn.pressed.connect(func() -> void: settings_chosen.emit(settings_btn))
	quit_btn.pressed.connect(func() -> void: quit_chosen.emit())


func is_open() -> bool:
	return root.visible


## Shows the title with fresh records; focus goes to `focus` (the button a Back returns to) or Encounter 1.
func open(focus: Control = null) -> void:
	refresh()
	root.show()
	MenuUtil.focus_later(focus if focus != null else encounter_1)


func close() -> void:
	MenuUtil.close(root)


func refresh() -> void:
	if store == null:
		for l: Label in [encounter_1_record, encounter_2_record, endless_record]:
			l.text = ""
		save_warning.text = "Records are not saved in this session."
		return
	encounter_1_record.text = _slot_text("encounter_1")
	encounter_2_record.text = _slot_text("encounter_2")
	var best := store.endless_best_time()
	endless_record.text = "Best %s" % clock(best) if best > 0.0 else "No best time yet"
	save_warning.text = store.warning_text()


func _slot_text(slot: String) -> String:
	if store.cleared(slot):
		return "Cleared, best gate %d / %d" % [ceili(store.best_gate_hp(slot)), int(Tuning.GATE_HP)]
	return "Not cleared yet"


## m:ss, the HUD's clock.
static func clock(seconds: float) -> String:
	var s := int(seconds)
	return "%d:%02d" % [s / 60, s % 60]
