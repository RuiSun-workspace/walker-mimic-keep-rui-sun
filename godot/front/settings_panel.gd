extends CanvasLayer
## A10 run 6 (CHANGE-BRIEF.md §2.7, §7, Revision 7.3): the Settings panel, master volume 0..1. One panel
## for the title and the pause menu (front/app.gd opens it; it sits above both, layer 10, and runs while
## the tree is paused). Focus order: MasterVolume (←/→ change it by 0.05), Back (wraps). Esc, P and Back
## close it and return focus to the button that opened it.
## The only writer of the Master bus volume and mute. Every slider step that changes the value is saved
## through SaveStore.set_master_volume(), which writes only when the value changes (§7, Revision 7.3).

const MenuUtil := preload("res://front/menu_util.gd")

## Set by attach(); read and set_master_volume() only.
var store: SaveStore = null
## The volume applied to the bus now (also without a store).
var volume := 1.0
var _return_focus: Control = null

@onready var root: Control = $Root
@onready var slider: HSlider = $Root/MasterVolume
@onready var value_label: Label = $Root/VolumeValue
@onready var back_btn: Button = $Root/Back


const KeepUI := preload("res://front/keep_ui.gd")


func _apply_skin() -> void:
	$Root/Dim.color = Color("091126d9")
	$Root/Panel.color = Color.TRANSPARENT
	KeepUI.plate($Root/Panel,Rect2(-10,-12,520,304))
	KeepUI.button(back_btn,true)
	value_label.add_theme_color_override("font_color",KeepUI.MINT)
	slider.add_theme_stylebox_override("slider",KeepUI.style(KeepUI.INK,KeepUI.SOFT,5,2))
	for key in ["grabber_area","grabber_area_highlight"]:
		slider.add_theme_stylebox_override(key,KeepUI.style(KeepUI.GOLD,KeepUI.GOLD,5,2))


func _ready() -> void:
	_apply_skin()
	KeepUI.install(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	MenuUtil.name_it(root, "Settings")
	MenuUtil.name_it($Root/Dim, "Settings backdrop")
	MenuUtil.name_it($Root/Panel, "Settings panel")
	MenuUtil.name_it($Root/SettingsTitle, "Settings")
	MenuUtil.name_it($Root/VolumeName, "Master volume")
	MenuUtil.name_it(slider, "Master volume, 0 to 100 percent")
	MenuUtil.name_it(value_label, "Master volume value")
	MenuUtil.name_it(back_btn, "Back")
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	MenuUtil.chain([slider, back_btn], true)
	slider.value_changed.connect(_on_value_changed)
	back_btn.pressed.connect(close)


## Takes the session's store (or null) and applies its saved volume to the bus.
func attach(s: SaveStore) -> void:
	store = s
	apply_volume(s.master_volume() if s != null else 1.0)


func is_open() -> bool:
	return root.visible


func open(from: Control = null) -> void:
	_return_focus = from
	slider.set_value_no_signal(volume)
	_show_value(volume)
	root.show()
	MenuUtil.focus_later(slider)


func close() -> void:
	MenuUtil.close(root)
	if _return_focus != null:
		MenuUtil.focus_later(_return_focus)


func _input(event: InputEvent) -> void:
	if root.visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause")):
		get_viewport().set_input_as_handled()        # Esc/P close Settings only; they never resume the run
		close()


func _on_value_changed(v: float) -> void:
	if store != null:
		store.set_master_volume(v)
	apply_volume(v)


func apply_volume(v: float) -> void:
	volume = clampf(v, 0.0, 1.0)
	var bus := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_mute(bus, volume <= 0.0)
	AudioServer.set_bus_volume_db(bus, linear_to_db(volume) if volume > 0.0 else -80.0)
	_show_value(volume)


func _show_value(v: float) -> void:
	value_label.text = "%d %%" % roundi(v * 100.0)
