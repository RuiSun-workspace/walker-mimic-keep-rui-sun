class_name Game
extends Node2D
## One prototype run: survive SURVIVE_TIME seconds of scarecrows without losing the gate.
## Owns the run state (gate HP, elapsed time, kills, win/lose). Restart with R/Enter at the end.

signal state_changed(new_state: State)

enum State { PLAYING, WON, LOST }

const SCARECROW_SCENE := preload("res://game/scarecrow.tscn")
## A10 run 2: one scene per enemy type, by enemy_type(). Straw uses SCARECROW_SCENE, as before.
const ENEMY_SCENES := {
	&"scarecrow": SCARECROW_SCENE,
	&"shield": preload("res://game/shield_scarecrow.tscn"),
	&"iron": preload("res://game/iron.tscn"),
	&"slime": preload("res://game/water_slime.tscn"),
}
const ARCHER_START := Vector2(640, 572)

@export var spawning_enabled := true
## Test-only (A9 Step B): false = ignore the gate damage scarecrows report. Set only by the steering
## previews (S2, S3) and tests; the game keeps true. This script stays the only writer of gate_hp.
@export var gate_damage_enabled := true
## (start, end) spawn interval used instead of Tuning's when non-zero; only tools/balance_sim.gd sets it.
var spawn_interval_override := Vector2.ZERO
## A10 run 2, temporary until the modes of run 4: empty (the default) = today's prototype wave, exactly.
## Non-empty = every spawn event draws one entry with rng; &"slime" spawns a pack of PACK_SIZE slimes.
## Set only by previews/enemy_playground.tscn (and tests). This script still does all spawning.
var spawn_table: Array[StringName] = []

var state: State = State.PLAYING
var gate_hp: float = Tuning.GATE_HP
var elapsed := 0.0
var kills := 0
var spawn_timer := 0.0
var next_spawn_index := 0          # A9: the spawn order steering breaks ties by; zeroed in reset()
var spawn_events := 0              # A9: spawn events since the start of the run (R9 packs); zeroed in reset()
var rng := RandomNumberGenerator.new()

@onready var world: Node2D = $World
@onready var enemies: Node2D = $World/Enemies
@onready var arrows: Node2D = $World/Arrows
@onready var archer: Archer = $World/Archer


func _ready() -> void:
	rng.randomize()
	archer.arrows_parent = arrows
	reset()


func reset() -> void:
	for child in enemies.get_children() + arrows.get_children():
		if child.is_in_group("enemies"):
			child.remove_from_group("enemies")
		child.queue_free()
	gate_hp = Tuning.GATE_HP
	elapsed = 0.0
	kills = 0
	spawn_timer = 1.0
	next_spawn_index = 0
	spawn_events = 0
	archer.position = ARCHER_START
	archer.fire_cooldown = 0.0
	archer.cancel_shot()
	archer.reset_element()
	world.process_mode = Node.PROCESS_MODE_INHERIT
	_set_state(State.PLAYING)


func spawn_scarecrow(at: Vector2, type: StringName = &"scarecrow") -> Scarecrow:
	var s := (ENEMY_SCENES[type] as PackedScene).instantiate() as Scarecrow
	s.position = at
	s.spawn_index = next_spawn_index
	next_spawn_index += 1
	s.died.connect(func() -> void: kills += 1)
	s.attacking_gate.connect(_on_attacking_gate)
	enemies.add_child(s)
	return s


func spawn_interval() -> float:
	var t := clampf(elapsed / Tuning.SURVIVE_TIME, 0.0, 1.0)
	if spawn_interval_override != Vector2.ZERO:
		return lerpf(spawn_interval_override.x, spawn_interval_override.y, t)
	return lerpf(Tuning.SPAWN_INTERVAL_START, Tuning.SPAWN_INTERVAL_END, t)


func _physics_process(delta: float) -> void:
	if state != State.PLAYING:
		return
	elapsed += delta
	if elapsed >= Tuning.SURVIVE_TIME:
		_end(State.WON)
		return
	if spawning_enabled:
		spawn_timer -= delta
		if spawn_timer <= 0.0:
			spawn_events += 1
			if not spawn_table.is_empty():           # A10 run 2 preview only; empty by default
				_spawn_from_table()
			elif elapsed >= Tuning.PACK_START and spawn_events % Tuning.PACK_EVERY == 0:
				_spawn_pack()
			else:                                   # today's code path, unchanged (F7)
				spawn_timer += spawn_interval()
				spawn_scarecrow(Vector2(rng.randf_range(60.0, Tuning.VIEW.x - 60.0), -40.0))


## A9 R9: PACK_SIZE scarecrows PACK_GAP apart at y -40, centred at one rng x drawn so that every member
## stays inside the x range a single spawn uses; the next spawn waits PACK_TIMER_SCALE intervals.
func _spawn_pack(type: StringName = &"scarecrow") -> void:
	spawn_timer += spawn_interval() * Tuning.PACK_TIMER_SCALE
	var half := Tuning.PACK_GAP * (Tuning.PACK_SIZE - 1) / 2.0
	var cx := rng.randf_range(60.0 + half, Tuning.VIEW.x - 60.0 - half)
	for k in Tuning.PACK_SIZE:
		spawn_scarecrow(Vector2(cx - half + k * Tuning.PACK_GAP, -40.0), type)


## A10 run 2 (temporary, run 4 replaces it with the modes): one spawn event drawn from spawn_table.
func _spawn_from_table() -> void:
	var type: StringName = spawn_table[rng.randi_range(0, spawn_table.size() - 1)]
	if type == &"slime":
		_spawn_pack(type)                             # slimes come in packs of three (§2.4)
	else:
		spawn_timer += spawn_interval()
		spawn_scarecrow(Vector2(rng.randf_range(60.0, Tuning.VIEW.x - 60.0), -40.0), type)


func _unhandled_input(event: InputEvent) -> void:
	if state != State.PLAYING and event.is_action_pressed("restart"):
		reset()


func _on_attacking_gate(amount: float) -> void:
	if state != State.PLAYING or not gate_damage_enabled:
		return
	gate_hp = maxf(gate_hp - amount, 0.0)
	if gate_hp <= 0.0:
		_end(State.LOST)


func _end(result: State) -> void:
	world.process_mode = Node.PROCESS_MODE_DISABLED   # freeze the field; HUD shows the result
	_set_state(result)


func _set_state(s: State) -> void:
	state = s
	state_changed.emit(s)
