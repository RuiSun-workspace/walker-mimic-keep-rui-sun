class_name CrowdSteering
extends Node
## A9 decide-then-move coordinator (CHANGE-BRIEF.md §4.0). World's first child (main.tscn), so its
## _physics_process runs after Main spawns and before any scarecrow moves itself
## (evidence/a9-probes/summary.md §3). Reads every live enemy's position, at_wall, spawn_index,
## velocity and (A10) speed_cap() / base_speed() / steer_radius() / is_frozen(); writes only each WALKING
## enemy's velocity. scarecrow.gd moves by that velocity and stays the only writer of its position.
## Game over disables World, which freezes this node with it.
##
## A10 run 2 (CHANGE-BRIEF.md §3, Revisions 1.3 and 2.1):
## - each enemy's own top speed (base_speed) truncates steer() and sets its brake zone
##   (Tuning.brake_zone(top)); its status-reduced cap (speed_cap) is what seek and combine aim at;
## - each enemy's own radius (separation_radii, pair radius = mean of the two);
## - a FROZEN enemy is not steered: its velocity is set to Vector2.ZERO at once. This is the ONLY
##   exception to the force limit (|velocity change| <= STEER_MAX_FORCE x delta per tick), Revision 2.1.
##   It stays in the snapshot as a neighbour and pushes others only sideways, like an enemy standing at
##   the wall (Revision 2.5). After the thaw it speeds up again through the force limit.
## For the straw scarecrow, top == cap == SCARECROW_SPEED, radius == STEER_RADIUS, never frozen and
## brake_zone(45) == STEER_BRAKE_ZONE, so every number is the A9 one.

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
	var walls := PackedByteArray()      # standing at the wall: not steered
	var frozen := PackedByteArray()     # A10 run 2: frozen: not steered, velocity set to 0
	var sideways := PackedByteArray()   # pushes others only sideways: at the wall or frozen
	var caps := PackedFloat64Array()     # A10: max speed after statuses (Chilled halves it, Frozen 0)
	var tops := PackedFloat64Array()     # A10: the type's own top speed, for truncation and the brake zone
	var radii := PackedFloat64Array()    # A10 run 2: each enemy's separation radius
	pos.resize(n)
	vel.resize(n)
	idx.resize(n)
	walls.resize(n)
	frozen.resize(n)
	sideways.resize(n)
	caps.resize(n)
	tops.resize(n)
	radii.resize(n)
	for i in n:
		pos[i] = crows[i].position
		vel[i] = crows[i].velocity
		idx[i] = crows[i].spawn_index
		walls[i] = 1 if crows[i].at_wall else 0
		frozen[i] = 1 if crows[i].is_frozen() else 0
		sideways[i] = 1 if walls[i] != 0 or frozen[i] != 0 else 0
		caps[i] = crows[i].speed_cap()
		# A10 run 8d (Revision 19.9 haste, Revision 1.3): the type's top speed now (x HASTE_FACTOR while hasted), but
		# never below the speed it already has, so when a haste ends the force limit brings it down (2 px/s per tick)
		# instead of the truncation snapping it. steer() keeps |v| <= this value, so for every enemy that is not
		# slowing down from a haste this is exactly top_speed() (base_speed(), as before run 8d).
		tops[i] = maxf(crows[i].top_speed(), crows[i].velocity.length())
		radii[i] = crows[i].steer_radius()

	# 2. Decide every new velocity from the snapshot only.
	var new_vel := PackedVector2Array()
	new_vel.resize(n)
	last_push.clear()
	for i in n:
		if walls[i] != 0:
			continue
		if frozen[i] != 0:
			new_vel[i] = Vector2.ZERO      # Revision 2.1: the one exception to the force limit
			continue
		var p := pos[i]
		# A10 (CHANGE-BRIEF.md §3, A10 Revision 1.3): seek and combine aim at the status-reduced cap;
		# steer() truncates at the type's top speed, so a chill slows the walk through the force limit
		# (2 px/s per tick) instead of snapping. Unchilled, caps[i] == tops[i] == SCARECROW_SPEED: A9 exactly.
		var seek := Steering.seek(p, Vector2(p.x, Tuning.SCARECROW_STOP_Y), caps[i])
		var push := Steering.separation_radii(i, pos, idx, sideways, radii)
		var desired := Steering.combine(seek, push, Tuning.STEER_SEP_WEIGHT, caps[i])
		# Brake zone (CHANGE-BRIEF.md Revision 1): near an edge, never desire to move further out.
		# A10 run 2: derived from this enemy's own top speed (a slime's zone is 168.8 px, a straw one's 44.875).
		var zone := Tuning.brake_zone(tops[i])
		if p.x < zone:
			desired.x = maxf(desired.x, 0.0)
		elif p.x > Tuning.VIEW.x - zone:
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
