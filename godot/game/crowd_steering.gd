class_name CrowdSteering
extends Node
## A9 decide-then-move coordinator (CHANGE-BRIEF.md §4.0). World's first child (main.tscn), so its
## _physics_process runs after Main spawns and before any scarecrow moves itself
## (evidence/a9-probes/summary.md §3). Reads every live scarecrow's position, at_wall, spawn_index,
## velocity and (A10) speed_cap() / base_speed(); writes only each WALKING scarecrow's velocity. scarecrow.gd moves by that velocity and
## stays the only writer of its position. Game over disables World, which freezes this node with it.

## Test-only switch (R10, cost_steering.gd): false = write nothing, so every velocity stays (0, 45).
@export var enabled := true

## The separation push of the last decision, by scarecrow instance id. This node's own state, kept
## for the debug view to read; nothing in the game reads it.
var last_push := {}

@onready var _enemies: Node = $"../Enemies"


func _physics_process(delta: float) -> void:
	if not enabled:
		return
	# 1. Snapshot every live scarecrow, sorted by spawn index so that the float sums in separation do
	#    not depend on child order (R6).
	var crows: Array[Scarecrow] = []
	for c in _enemies.get_children():
		var s := c as Scarecrow
		if s != null and not s.is_dead() and not s.is_queued_for_deletion():
			crows.append(s)
	crows.sort_custom(func(a: Scarecrow, b: Scarecrow) -> bool: return a.spawn_index < b.spawn_index)
	var n := crows.size()
	var pos := PackedVector2Array()
	var vel := PackedVector2Array()
	var idx := PackedInt32Array()
	var walls := PackedByteArray()
	var caps := PackedFloat64Array()     # A10: max speed after statuses (Chilled halves it)
	var tops := PackedFloat64Array()     # A10: the type's own top speed, for the force-limit truncation
	pos.resize(n)
	vel.resize(n)
	idx.resize(n)
	walls.resize(n)
	caps.resize(n)
	tops.resize(n)
	for i in n:
		pos[i] = crows[i].position
		vel[i] = crows[i].velocity
		idx[i] = crows[i].spawn_index
		walls[i] = 1 if crows[i].at_wall else 0
		caps[i] = crows[i].speed_cap()
		tops[i] = crows[i].base_speed()

	# 2. Decide every new velocity from the snapshot only.
	var new_vel := PackedVector2Array()
	new_vel.resize(n)
	last_push.clear()
	for i in n:
		if walls[i] != 0:
			continue
		var p := pos[i]
		# A10 (CHANGE-BRIEF.md §3, A10 Revision 1.3): seek and combine aim at the status-reduced cap;
		# steer() truncates at the type's top speed, so a chill slows the walk through the force limit
		# (2 px/s per tick) instead of snapping. Unchilled, caps[i] == tops[i] == SCARECROW_SPEED: A9 exactly.
		var seek := Steering.seek(p, Vector2(p.x, Tuning.SCARECROW_STOP_Y), caps[i])
		var push := Steering.separation(i, pos, idx, walls, Tuning.STEER_RADIUS)
		var desired := Steering.combine(seek, push, Tuning.STEER_SEP_WEIGHT, caps[i])
		# Brake zone (CHANGE-BRIEF.md Revision 1): near an edge, never desire to move further out.
		# Still derived from SCARECROW_SPEED: a chilled scarecrow is slower, so the zone stays safe (run 2: per type).
		if p.x < Tuning.STEER_BRAKE_ZONE:
			desired.x = maxf(desired.x, 0.0)
		elif p.x > Tuning.VIEW.x - Tuning.STEER_BRAKE_ZONE:
			desired.x = minf(desired.x, 0.0)
		var v := Steering.steer(vel[i], desired, Tuning.STEER_MAX_FORCE, tops[i], delta)
		v.y = maxf(v.y, 0.0)                                  # never walk back up
		var next_x := p.x + v.x * delta                       # the step scarecrow.gd will take
		if next_x < Tuning.STEER_EDGE_MARGIN or next_x > Tuning.VIEW.x - Tuning.STEER_EDGE_MARGIN:
			# Safety net (Revision 1): should never fire once the brake zone works; R4 reports it if it does.
			v.x = 0.0
		new_vel[i] = v
		last_push[crows[i].get_instance_id()] = push

	# 3. Write them all; each scarecrow then moves itself in its own _physics_process.
	for i in n:
		if walls[i] == 0:
			crows[i].velocity = new_vel[i]
