class_name Scarecrow
extends Node2D
## Straw Scarecrow: walks down to the wall and hits the gate. Straw burns.
## Owns the Burning state: burn_time_left > 0 means burning. Fire refreshes it to the full
## BURN_DURATION (a second hit does not stack damage). Timed in physics time, so it follows
## Engine.time_scale and stops while the tree is paused.

signal burning_started
signal burning_ended
signal died
signal attacking_gate(amount: float)
signal hit_taken(position: Vector2)

const BURN_END_EPSILON := 1e-9      # s; float residue below this counts as burnt out

var hp: float = Tuning.SCARECROW_HP
var burn_time_left: float = 0.0
var at_wall := false
## A9: written only by World/CrowdSteering, and only while walking; this script only reads it. A
## scarecrow with no neighbour keeps (0, SCARECROW_SPEED), today's straight-down walk (CHANGE-BRIEF.md §1).
var velocity := Vector2(0.0, Tuning.SCARECROW_SPEED)
## A9: set once by Game.spawn_scarecrow() before the scarecrow enters the tree; the steering tie-break.
var spawn_index := -1


func _ready() -> void:
	add_to_group("enemies")
	at_wall = position.y >= Tuning.SCARECROW_STOP_Y


func is_burning() -> bool:
	return burn_time_left > 0.0


func is_dead() -> bool:
	return hp <= 0.0


func hit(damage: float, element: StringName) -> void:
	if is_dead():
		return
	hp -= damage
	if element == &"fire":
		ignite()
	hit_taken.emit(global_position)
	_check_death()


func ignite() -> void:
	var was_burning := is_burning()
	burn_time_left = Tuning.BURN_DURATION
	if not was_burning:
		burning_started.emit()


func _physics_process(delta: float) -> void:
	if is_dead() or is_queued_for_deletion():   # a reset in the same tick must not hit the gate
		return
	if is_burning():
		var burned := minf(delta, burn_time_left)
		hp -= Tuning.BURN_DPS * burned
		burn_time_left -= delta
		# Summing 240 deltas of 1/60 leaves ~1e-14 instead of 0, which used to add a 241st tick.
		if burn_time_left <= BURN_END_EPSILON:
			burn_time_left = 0.0
			burning_ended.emit()
		_check_death()
		if is_dead():
			return
	if at_wall:
		attacking_gate.emit(Tuning.SCARECROW_GATE_DPS * delta)
	else:
		position.x += velocity.x * delta
		position.y = minf(position.y + velocity.y * delta, Tuning.SCARECROW_STOP_Y)
		at_wall = position.y >= Tuning.SCARECROW_STOP_Y


func _check_death() -> void:
	if is_dead():
		remove_from_group("enemies")
		died.emit()
		queue_free()
