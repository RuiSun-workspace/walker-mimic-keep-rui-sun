extends Node
## A10 run 6 (CHANGE-BRIEF.md §2.5, §2.7, Revision 7): the front door, run/main_scene. Title -> enemy
## card -> a run of game/main.tscn in the chosen mode -> back to the title. Owns the session's one
## SaveStore (§7: loaded once, so a newer file keeps saving off for the whole session) and hands it to each
## run with Main.use_save_store(). A test session gets no store unless the test calls use_save_file().
##
## A run starts as: instantiate main.tscn, menus_enabled = true, use_save_store(), add_child, connect
## title_requested / settings_requested, start_mode(m). Main.quit_to_title() freezes the run and asks for
## the title; this script frees Main (every enemy, arrow, effect and status goes with it) and shows the
## title. This script never writes get_tree().paused (HUD.set_paused() is the only writer) and never
## writes the Master bus (the Settings panel is the only writer).

const MAIN_SCENE := preload("res://game/main.tscn")

var _save: SaveStore = null
var _game: Game = null

## Read-only for tests and the audit.
var save_store: SaveStore:
	get:
		return _save
## The running Main, or null at the title and on the enemy card.
var game: Game:
	get:
		return _game

# Untyped on purpose: their scripts have no class_name, and their methods are called dynamically.
@onready var title = $Title
@onready var enemy_card = $EnemyCard
@onready var settings = $Settings


func _ready() -> void:
	# A10 Revision 25: the music loop and the menu sounds (presentation only).
	var audio := preload("res://front/app_audio.gd").new()
	audio.name = "Audio"
	add_child(audio)
	title.mode_chosen.connect(func(m: Game.Mode, from: Control) -> void: enemy_card.open(m, from))
	title.settings_chosen.connect(func(from: Control) -> void: settings.open(from))
	title.quit_chosen.connect(func() -> void: get_tree().quit())
	enemy_card.start_chosen.connect(start_run)
	enemy_card.back_chosen.connect(func(from: Control) -> void: title.open(from))
	# Same rule as Main (run 5): a normal launch saves to user://save.json; a --script test session does not.
	if get_tree().get_script() == null:
		use_save_file(SaveStore.DEFAULT_PATH)
	else:
		settings.attach(null)
	title.open()


## The only writer of the session's store. Loads `path`, applies the saved volume, refreshes the title.
func use_save_file(path: String) -> void:
	_save = SaveStore.new(path)
	_save.load_file()
	title.store = _save
	settings.attach(_save)
	if title.is_open():
		title.refresh()


## &"title", &"enemy_card", &"game" or &"settings" (the panel, also when it is open over a paused run).
func screen() -> StringName:
	if settings.is_open():
		return &"settings"
	if _game != null:
		return &"game"
	if enemy_card.is_open():
		return &"enemy_card"
	if title.is_open():
		return &"title"
	return &""


func start_run(m: Game.Mode) -> void:
	title.close()
	enemy_card.close()
	_game = MAIN_SCENE.instantiate() as Game
	_game.menus_enabled = true
	if _save:
		_game.use_save_store(_save)
	add_child(_game)
	_game.title_requested.connect(_on_title_requested)
	_game.settings_requested.connect(func(from: Control) -> void: settings.open(from))
	_game.start_mode(m)


func _on_title_requested() -> void:
	var g := _game
	_game = null
	g.queue_free()
	title.open()
