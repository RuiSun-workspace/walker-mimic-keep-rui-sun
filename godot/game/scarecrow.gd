class_name Scarecrow
extends Node2D
## Straw Scarecrow: walks down to the wall and hits the gate. Straw burns.
## Owns the Burning state: burn_time_left > 0 means burning. Fire refreshes it to the full
## BURN_DURATION (a second hit does not stack damage). Timed in physics time, so it follows
## Engine.time_scale and stops while the tree is paused.
## A10: also owns Chilled (chill_time_left > 0), set by an ice hit; the element rules are in hit()
## (CHANGE-BRIEF.md §2.3, O1, O2, Revision 1). Burning and Chilled never hold at the same time.
## A10 run 2: the base of every enemy type. ShieldScarecrow, Iron and WaterSlime extend this script
## and override the hooks below (type, HP, speed, armour, conduction, gate damage, radius, element
## effect, extra timers), so every `as Scarecrow` cast (archer, arrow, steering) keeps working. For the
## straw scarecrow every hook returns today's value, and hit() computes the same numbers as run 1.
## Read-only for everyone else: enemy_type(), hp, the status queries and the time-left variables.

signal burning_started
signal burning_ended
signal died
signal attacking_gate(amount: float)
signal hit_taken(position: Vector2)
## A10 run 2, presentation only (ElementHitSpawner): emitted after hit_taken on every hit.
signal struck(position: Vector2, element: StringName, conducted: bool)
## A10 run 7, presentation only (HitFxSpawner, Revision 10.3): a fire hit on a chilled enemy (the +15
## reaction). Emitted inside hit() on the line where the reaction uses the chill up, before hit_taken and
## struck, whose order and arguments are unchanged. Damage and statuses are already applied when it fires.
signal reacted(position: Vector2)

const BURN_END_EPSILON := 1e-9      # s; float residue below this counts as burnt out (also used for the chill)

var hp: float = Tuning.SCARECROW_HP
var burn_time_left: float = 0.0
## A10: seconds of Chilled left; written only by this script (hit(), chill(), the countdown).
var chill_time_left: float = 0.0
var at_wall := false
## A9: written only by World/CrowdSteering, and only while walking; this script only reads it. A
## scarecrow with no neighbour keeps (0, SCARECROW_SPEED), today's straight-down walk (CHANGE-BRIEF.md §1).
## A10 run 2: the initial value is (0, base_speed()), set once in _init() before the enemy enters the tree.
var velocity := Vector2(0.0, Tuning.SCARECROW_SPEED)
## A9: set once by Game.spawn_scarecrow() before the scarecrow enters the tree; the steering tie-break.
var spawn_index := -1


func _init() -> void:
	hp = max_hp()
	velocity = Vector2(0.0, base_speed())


func _ready() -> void:
	add_to_group("enemies")
	at_wall = position.y >= Tuning.SCARECROW_STOP_Y


# ---- type hooks (overridden by the enemy types) ------------------------------------------------

func enemy_type() -> StringName:
	return &"scarecrow"


func max_hp() -> float:
	return Tuning.SCARECROW_HP


## The type's own top speed; CrowdSteering's force-limit truncation and brake zone use it.
func base_speed() -> float:
	return Tuning.SCARECROW_SPEED


## The max speed after statuses (Chilled x CHILL_SPEED_FACTOR); CrowdSteering's seek and combine use it.
## Unchilled it is exactly base_speed(), so the A9 walk is unchanged.
func speed_cap() -> float:
	return base_speed() * (Tuning.CHILL_SPEED_FACTOR if is_chilled() else 1.0)


## Multiplier on physical and reaction damage (O2). 1 for straw; a standing shield and iron override it.
func physical_factor() -> float:
	return 1.0


## Damage a hit of `element` adds on top of physical and reaction damage (conduction). 0 for straw.
func conduction_bonus(_element: StringName) -> float:
	return 0.0


## Gate damage per second while at the wall.
func gate_dps() -> float:
	return Tuning.SCARECROW_GATE_DPS


## Separation radius used by CrowdSteering (and drawn by the F3 view).
func steer_radius() -> float:
	return Tuning.STEER_RADIUS


## Presentation: whether a hit raises the Assignment 6 straw chips (Revision 2.4: not on iron or slime).
func raises_straw_chips() -> bool:
	return true


func is_burning() -> bool:
	return burn_time_left > 0.0


func is_chilled() -> bool:
	return chill_time_left > 0.0


func is_frozen() -> bool:
	return false


func is_freeze_immune() -> bool:
	return false


func is_shield_standing() -> bool:
	return false


func is_shield_burning() -> bool:
	return false


func is_dead() -> bool:
	return hp <= 0.0


# ---- hits and statuses --------------------------------------------------------------------------

func hit(damage: float, element: StringName) -> void:
	if is_dead():
		return
	var dealt := damage
	var reaction := element == &"fire" and is_chilled()
	if reaction:
		dealt += Tuning.FIRE_ON_CHILL_DAMAGE
	var bonus := conduction_bonus(element)
	hp -= dealt * physical_factor() + bonus
	if reaction:
		chill_time_left = 0.0     # O1: the reaction uses the ice up; and no element effect from this arrow
		reacted.emit(global_position)     # A10 run 7: presentation only (steam)
	else:
		_apply_element(element)
	hit_taken.emit(global_position)
	struck.emit(global_position, element, bonus > 0.0)
	_check_death()


## The element's effect when there is no reaction. Straw: fire ignites; ice puts a burn out, then chills
## (Revision 1.2); lightning does nothing.
func _apply_element(element: StringName) -> void:
	match element:
		&"fire":
			ignite()
		&"ice":
			extinguish()
			chill()


func ignite() -> void:
	var was_burning := is_burning()
	burn_time_left = Tuning.BURN_DURATION
	if not was_burning:
		burning_started.emit()


## Ends Burning at once (burn_time_left 0, burning_ended once). Does nothing if not burning.
func extinguish() -> void:
	if is_burning():
		burn_time_left = 0.0
		burning_ended.emit()


## Sets Chilled to the full CHILL_DURATION (a re-hit refreshes, never stacks).
func chill() -> void:
	chill_time_left = Tuning.CHILL_DURATION


## The types' own timers (shield burn, freeze, immunity); called every physics tick after the chill.
func _tick_statuses(_delta: float) -> void:
	pass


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
	if is_chilled():
		chill_time_left -= delta
		if chill_time_left <= BURN_END_EPSILON:
			chill_time_left = 0.0
	_tick_statuses(delta)
	if at_wall:
		var dps := gate_dps()
		if dps > 0.0:                  # a frozen slime deals none (Revision 2.3)
			attacking_gate.emit(dps * delta)
	elif not is_frozen():              # a frozen enemy never moves
		position.x += velocity.x * delta
		position.y = minf(position.y + velocity.y * delta, Tuning.SCARECROW_STOP_Y)
		at_wall = position.y >= Tuning.SCARECROW_STOP_Y


func _check_death() -> void:
	if is_dead():
		remove_from_group("enemies")
		died.emit()
		queue_free()
