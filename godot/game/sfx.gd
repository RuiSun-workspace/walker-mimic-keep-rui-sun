class_name GameSfx
extends Node
## A10 Revision 25 (Rui: "声音的部分优先做"), presentation only: Main/Sfx plays the synthesised effects in
## res://assets/audio/sfx/ (tools/audio/make_sfx.py) on game events. It reads signals and public state only and never
## writes game state; it uses its own RandomNumberGenerator for a small pitch spread, so no game rng is touched.
##   archer.fired -> bow; the archer's element changing -> element_switch
##   an enemy's struck(fire / ice / lightning) -> fire_hit / ice_hit / lightning_hit; any other hit_taken -> thud
##     (clank on iron, splash on the slime); reacted -> steam; frozen_started -> freeze; overloaded -> overload; died -> poof
##   attacking_gate while the gate takes damage -> gate_hit (at most every GATE_GAP s)
##   a boss entering -> boss_appear; the boss warning starting -> boss_warning
##   Main.storm_discharged -> storm; a Chain jump (add_arc via "chain_fx") -> lightning_hit; a shatter -> shatter
##   a card offer opening -> card_offer; a card taken -> card_pick; the run won / lost -> win / lose
## Each id has a minimum gap (GAP) and at most VOICES sounds play at once, so a busy field never stacks dozens; when
## every voice is busy the one that started first is cut and reused, so a new sound is never lost.
## The players run while the tree is paused (the card screen opens paused). Tests read `played` (the last ids).

const DIR := "res://assets/audio/sfx/"
const IDS := [&"bow", &"fire_hit", &"ice_hit", &"lightning_hit", &"thud", &"clank", &"splash", &"poof", &"gate_hit",
	&"steam", &"freeze", &"shatter", &"overload", &"storm", &"card_offer", &"card_pick", &"ui_move", &"ui_confirm",
	&"element_switch", &"boss_warning", &"boss_appear", &"win", &"lose"]
const VOICES := 10
const DEFAULT_GAP := 0.05
const GATE_GAP := 0.45
const GAP := {&"bow": 0.06, &"gate_hit": GATE_GAP, &"poof": 0.04, &"thud": 0.04, &"lightning_hit": 0.06,
	&"storm": 0.5, &"boss_warning": 1.0, &"boss_appear": 1.0, &"card_offer": 0.3, &"card_pick": 0.2}
## Volume offsets (dB) per id on top of the file's own level.
const VOLUME := {&"bow": -4.0, &"thud": -3.0, &"ui_move": -6.0, &"element_switch": -2.0}

var played: Array[StringName] = []        # the last 64 ids played, oldest first (tests read it)
var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _started: Array[float] = []           # when each player last started (this node's clock)
var _last := {}                           # id -> time (s, this node's clock) it last played
var _clock := 0.0
var _rng := RandomNumberGenerator.new()
var _game: Game
var _element: StringName = &""
var _offer_open := false
var _cards_taken := 0
var _warning := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(&"chain_fx")                 # gets add_arc / add_shatter / add_xp_pop with World/CardFx
	_rng.seed = 7270
	for id: StringName in IDS:
		var s := load(DIR + String(id) + ".wav") as AudioStream
		if s != null:
			_streams[id] = s
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(p)
		_players.append(p)
		_started.append(-1.0)
	_setup.call_deferred()                    # Main's @onready nodes are set after this child's _ready


## Stops every voice and lets go of its stream when Main/Sfx leaves the tree (quit, or Main freed).
func _exit_tree() -> void:
	for p in _players:
		p.stop()
		p.stream = null


func _setup() -> void:
	_game = get_parent() as Game
	if _game == null:
		return
	_game.archer.fired.connect(func(_a: Arrow) -> void: play(&"bow"))
	_game.enemies.child_entered_tree.connect(_on_enemy_added)
	_game.storm_discharged.connect(func() -> void: play(&"storm"))
	_game.card_offered.connect(func() -> void: play(&"card_offer"))
	_game.state_changed.connect(_on_state)
	_element = _game.archer.current_element


func _process(delta: float) -> void:
	_clock += delta
	_flush_pending()
	if _game == null:
		return
	if _game.archer.current_element != _element:
		_element = _game.archer.current_element
		play(&"element_switch")
	if _game.cards_taken.size() > _cards_taken:
		play(&"card_pick")
	_cards_taken = _game.cards_taken.size()
	var warn := _game.boss_warning_left() > 0.0
	if warn and not _warning:
		play(&"boss_warning")
	_warning = warn


## Plays effect `id` unless it played less than its gap ago. Uses a free voice, else cuts the oldest one.
## Returns whether it played.
func play(id: StringName) -> bool:
	if not _streams.has(id):
		return false
	var gap: float = GAP.get(id, DEFAULT_GAP)
	if _last.has(id) and _clock - float(_last[id]) < gap:
		return false
	var k := -1
	for i in _players.size():
		if not _players[i].playing:
			k = i
			break
	if k < 0:
		k = 0
		for i in _players.size():
			if _started[i] < _started[k]:
				k = i
	var p := _players[k]
	p.stream = _streams[id]
	p.volume_db = float(VOLUME.get(id, 0.0))
	p.pitch_scale = _rng.randf_range(0.95, 1.05)
	if AudioOutput.plays():                   # no device in a headless run unless a test opts in (AudioOutput)
		p.play()
	_started[k] = _clock
	_last[id] = _clock
	played.append(id)
	if played.size() > 64:
		played.pop_front()
	return true


func _on_enemy_added(n: Node) -> void:
	var s := n as Scarecrow
	if s == null:
		return
	if s.is_boss():
		play(&"boss_appear")
	s.struck.connect(_on_struck.bind(s))
	s.hit_taken.connect(_on_hit_taken.bind(s))
	s.reacted.connect(func(_p: Vector2) -> void: play(&"steam"))
	s.frozen_started.connect(func() -> void: play(&"freeze"))
	s.overloaded.connect(func(_p: Vector2, _r: float) -> void: play(&"overload"))
	s.died.connect(func() -> void: play(&"poof"))
	s.attacking_gate.connect(func(_a: float) -> void:
		if _game != null and _game.gate_damage_enabled and _game.state == Game.State.PLAYING:
			play(&"gate_hit"))


## [instance id, material kind] of each hit_taken not (yet) followed by its own struck, oldest first. Flushed as
## material sounds in _process. Per enemy, so a direct hit and a Pierce pass-through on one frame cannot misroute
## each other (the old single flag could).
var _pending: Array = []


func _on_struck(_p: Vector2, element: StringName, _conducted: bool, s: Scarecrow) -> void:
	# struck follows its own hit_taken inside the same Scarecrow.hit() call: drop that enemy's latest pending entry.
	var id := s.get_instance_id() if is_instance_valid(s) else 0
	for i in range(_pending.size() - 1, -1, -1):
		if int(_pending[i][0]) == id:
			_pending.remove_at(i)
			break
	match element:
		&"fire":
			play(&"fire_hit")
		&"ice":
			play(&"ice_hit")
		&"lightning":
			play(&"lightning_hit")


## hit_taken comes before struck in Scarecrow.hit(); a Pierce pass-through has hit_taken and no struck. The entry
## waits in _pending; _on_struck removes it, and _flush_pending() plays a material sound for what is left.
func _on_hit_taken(_p: Vector2, s: Scarecrow) -> void:
	if not is_instance_valid(s):
		return
	_pending.append([s.get_instance_id(), s.enemy_type()])


func _flush_pending() -> void:
	var left := _pending
	_pending = []
	for entry: Array in left:
		match entry[1]:
			&"iron", &"iron_colossus":
				play(&"clank")
			&"slime", &"slime_mother":
				play(&"splash")
			_:
				play(&"thud")


func _on_state(st: Game.State) -> void:
	match st:
		Game.State.WON:
			play(&"win")
		Game.State.LOST:
			play(&"lose")


# ---- "chain_fx" group (shared with World/CardFx) --------------------------------------------------------------

func add_arc(_from: Vector2, _to: Vector2) -> void:
	play(&"lightning_hit")


func add_shatter(_at: Vector2) -> void:
	play(&"shatter")


func add_xp_pop(_at: Vector2, _xp: int) -> void:
	pass


## Revision 26: Mimi's Blessing pulse (no sound of its own this round; the group call must find the method).
func add_pulse(_at: Vector2, _radius: float) -> void:
	pass
