extends Node
## A10 Revision 25, presentation only: App/Audio, made by app.gd. Plays the background music loop
## (res://assets/audio/music/keep_loop.ogg, generated with MusicGen; skipped if the file is missing) on the Master
## bus for the whole session, and the menu sounds: ui_move when focus moves after an arrow/Tab key, ui_confirm when
## Enter or Space presses a focused button. It writes no game or save state and never touches the bus volume (the
## Settings panel owns it). Runs while the tree is paused.

const MUSIC := "res://assets/audio/music/keep_loop.ogg"
const MUSIC_DB := -12.0
const NAV_WINDOW := 0.15                  # s: a focus change this soon after a navigation key is the player's move

var music: AudioStreamPlayer
var _ui: AudioStreamPlayer
var _move: AudioStream
var _confirm: AudioStream
var _nav_at := -10.0
var _clock := 0.0
var played: Array[StringName] = []        # menu sounds played, for tests


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	music = AudioStreamPlayer.new()
	music.name = "Music"
	music.bus = &"Master"
	music.volume_db = MUSIC_DB
	music.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(music)
	if ResourceLoader.exists(MUSIC):
		var s := load(MUSIC) as AudioStream
		if s is AudioStreamOggVorbis:
			(s as AudioStreamOggVorbis).loop = true
		music.stream = s
		if AudioOutput.plays():               # no device in a headless run unless a test opts in (AudioOutput)
			music.play()
	_ui = AudioStreamPlayer.new()
	_ui.bus = &"Master"
	_ui.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_ui)
	_move = load("res://assets/audio/sfx/ui_move.wav")
	_confirm = load("res://assets/audio/sfx/ui_confirm.wav")
	get_viewport().gui_focus_changed.connect(_on_focus_changed)


func _process(delta: float) -> void:
	_clock += delta


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down") or event.is_action_pressed("ui_left") \
			or event.is_action_pressed("ui_right") or event.is_action_pressed("ui_focus_next") or event.is_action_pressed("ui_focus_prev"):
		_nav_at = _clock
	elif event.is_action_pressed("ui_accept"):
		var f := get_viewport().gui_get_focus_owner()
		if f is BaseButton and f.is_visible_in_tree() and not (f as BaseButton).disabled:
			_play(_confirm, &"ui_confirm")


func _on_focus_changed(_c: Control) -> void:
	if _clock - _nav_at <= NAV_WINDOW:
		_play(_move, &"ui_move")


func _play(s: AudioStream, id: StringName) -> void:
	if s == null:
		return
	_ui.stream = s
	if AudioOutput.plays():
		_ui.play()
	played.append(id)


## Stops the music and the menu voice and lets go of their streams when App/Audio leaves the tree.
func _exit_tree() -> void:
	for p: AudioStreamPlayer in [music, _ui]:
		if p != null:
			p.stop()
			p.stream = null
