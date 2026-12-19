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
## A10 run 8, presentation only: this enemy took a conducted hit that was not an arrow (Chain Lightning
## jump or Storm). ElementHitSpawner shows the conducting lightning effect on it.
signal chained(position: Vector2)
## A10 run 8, presentation only: an Overload burst centred here (HitFxSpawner draws it).
signal overloaded(position: Vector2, radius: float)
## A10 run 8c, presentation only: a Frost Nova centred here (HitFxSpawner draws its ring; Revision 17.2, 17.8).
signal frost_novaed(position: Vector2, radius: float)
## A10 run 8c bosses (Revision 17.6): this boss asks Main to summon `count` enemies of `type`; `n` is the
## summon's number (1, 2, ...). Main does the spawning; only a boss (summon_every() > 0) ever emits it.
signal summon_requested(type: StringName, count: int, n: int)

const BURN_END_EPSILON := 1e-9      # s; float residue below this counts as burnt out (also used for the chill)

## A10 run 8: the run's card levels (RunMods). Game.spawn_scarecrow() sets it to Main's instance before
## the enemy enters the tree; this script only reads it. An enemy made outside Main keeps its own empty
## RunMods, so every rule below is exactly the no-card rule.
var mods: RunMods = RunMods.new()
## A10 run 8 Wildfire: seconds until the next spread check while burning. Written only by this script.
var spread_left := 0.0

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
## A10 run 8c bosses (Revision 17.6): set once by Main before the enemy enters the tree, read-only afterwards.
## hp_scale multiplies a boss's base HP (1.6^(n-1)); summoned marks an enemy a boss summoned. 1.0 / false for
## every other enemy, which never reads hp_scale. Setting it sets hp to the new max_hp() here, in the enemy's
## own script, so a boss has its full scaled HP as soon as it enters the tree.
var hp_scale := 1.0:
	set(v):
		hp_scale = v
		hp = max_hp()
var summoned := false
## Seconds until this boss's next summon (counts only while not summon_blocked()); written only by this script.
var summon_left := 0.0
var summons_done := 0


func _init() -> void:
	hp = max_hp()
	velocity = Vector2(0.0, base_speed())


func _ready() -> void:
	add_to_group("enemies")
	at_wall = position.y >= Tuning.SCARECROW_STOP_Y
	summon_left = summon_every()       # A10 run 8c: 0 for every enemy but a boss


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


## Damage a hit of `element` adds on top of physical and reaction damage (conduction). 0 for straw, unless
## High Voltage is taken: then lightning shocks it for mods.shock() (5, 7.5, 10; Revision 14.3, 14.6).
func conduction_bonus(element: StringName) -> float:
	return mods.shock() if element == &"lightning" else 0.0


## A10 run 8: the share of an Overload burst this enemy takes (Revision 14.7: straw and slime 1, iron 0.5;
## a standing shield is blown off instead, ShieldScarecrow.overload_hit()).
func overload_factor() -> float:
	return 1.0


## A10 run 8 Wildfire: whether a burning neighbour can set this enemy alight (straw, and a shield
## scarecrow whose shield has fallen; Revision 14.6).
func can_catch_wildfire() -> bool:
	return true


## A10 run 8: the full length of each status in this run (the displays divide by these; Revision 14.4).
func burn_duration() -> float:
	return mods.burn_duration()


func chill_duration() -> float:
	return mods.chill_duration()


func freeze_duration() -> float:
	return mods.freeze_duration()


## Gate damage per second while at the wall.
func gate_dps() -> float:
	return Tuning.SCARECROW_GATE_DPS


## Separation radius used by CrowdSteering (and drawn by the F3 view).
func steer_radius() -> float:
	return Tuning.STEER_RADIUS


## A10 run 8c (Revision 17.1): a left click within this many px of the centre can mark this enemy.
func pick_radius() -> float:
	return Tuning.MARK_PICK_RADIUS


# ---- A10 run 8c boss hooks (Revision 17.6, 17.8); every default is exactly the run-8b value ----------

func is_boss() -> bool:
	return false


## The name the boss bar shows ("" for every other enemy).
func boss_name() -> String:
	return ""


## An arrow hits this enemy when its centre is within this many px (arrow.gd).
func hit_radius() -> float:
	return Tuning.ARROW_HIT_RADIUS


## Burning damage per second.
func burn_dps() -> float:
	return Tuning.BURN_DPS


## Seconds between summons; 0 = never summons (every enemy but a boss).
func summon_every() -> float:
	return 0.0


## While true the summon timer pauses (a boss's weakness).
func summon_blocked() -> bool:
	return false


func summon_type() -> StringName:
	return &""


func summon_count() -> int:
	return 0


## Seconds of freeze immunity after a thaw (only the slime types freeze).
func freeze_immunity_time() -> float:
	return Tuning.FREEZE_IMMUNITY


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


## A10 run 8c Brittle (Revision 17.2, 17.8): the multiplier on every source of damage this enemy takes now:
## 1 + bonus when chilled, 1 + 2 x bonus when frozen (a frozen enemy is never chilled, O3), else 1. Without
## the card it is exactly 1.0, so every damage number is bit-identical to before run 8c.
func damage_taken_factor() -> float:
	var b := mods.brittle_bonus()
	if b <= 0.0:
		return 1.0
	if is_frozen():
		return 1.0 + Tuning.FROZEN_BRITTLE_SCALE * b
	if is_chilled():
		return 1.0 + b
	return 1.0


## The one place HP goes down outside hit() (burning, conduct_hit, overload_hit): amount x the factor now.
func _lose_hp(amount: float) -> void:
	hp -= amount * damage_taken_factor()


# ---- hits and statuses --------------------------------------------------------------------------

## An arrow's hit. Without cards (mods at level 0) every line computes exactly the run-7 numbers.
func hit(damage: float, element: StringName) -> void:
	if is_dead():
		return
	var taken := damage_taken_factor()       # A10 run 8c Brittle: the state before this hit (Revision 17.8)
	var dealt := damage
	var reaction := element == &"fire" and is_chilled()
	if reaction:
		dealt += mods.melt_damage()           # Tuning.FIRE_ON_CHILL_DAMAGE without Melt (Revision 14.5)
	var bonus := conduction_bonus(element)
	# A10 run 8 Overload (Revision 14.5, 14.7): only with the card; decided on the state before this hit.
	var overload := element == &"lightning" and mods.overload_damage() > 0.0 \
			and (is_burning() or is_shield_burning())
	hp -= (dealt * physical_factor() + bonus) * taken
	if reaction:
		chill_time_left = 0.0     # O1: the reaction uses the ice up; and no element effect from this arrow
		reacted.emit(global_position)     # A10 run 7: presentation only (steam)
	else:
		_apply_element(element)
	if overload:
		_overload()
	# A10 run 8c Frost Nova (Revision 17.2, 17.8): every ice arrow hit, a lethal one included; never recursive.
	if element == &"ice" and mods.frost_nova_radius() > 0.0:
		_frost_nova()
	hit_taken.emit(global_position)
	struck.emit(global_position, element, bonus > 0.0)
	# A10 run 8 Chain Lightning: a conducting (or shocking) lightning arrow hit starts a chain, even when
	# this hit is lethal (Revision 14.4); jumps never start further chains.
	if element == &"lightning" and bonus > 0.0 and mods.chain_jumps() > 0:
		_chain()
	_check_death()


## A10 run 8: a conducted hit that is not an arrow (a Chain Lightning jump, or Storm): this enemy's own
## lightning conduction (or shock) only; no physical damage, no element effect, no further chain.
## Public, so HP is still written only by this script. Does nothing if the bonus is 0 (a standing shield).
func conduct_hit() -> void:
	if is_dead():
		return
	var bonus := conduction_bonus(&"lightning")
	if bonus <= 0.0:
		return
	_lose_hp(bonus)
	chained.emit(global_position)
	_check_death()


## A10 run 8: this enemy is caught in an Overload burst of `amount` (Revision 14.7). Takes
## amount x overload_factor(); ShieldScarecrow overrides it (a standing shield is blown off, the body
## takes 0). `check` false is used only for the struck enemy itself, whose hit() checks death once.
func overload_hit(amount: float, check: bool = true) -> void:
	if is_dead():
		return
	_lose_hp(amount * overload_factor())
	if check:
		_check_death()


## Overload: a burning body stops burning (a burning shield keeps burning), then every live enemy within
## the radius, centre to centre and inclusive, this one included, takes the burst.
func _overload() -> void:
	var amount := mods.overload_damage()
	var radius := mods.overload_radius()
	extinguish()
	overloaded.emit(global_position, radius)
	for e in get_tree().get_nodes_in_group("enemies"):
		var s := e as Scarecrow
		if s == null or s == self or s.is_dead() or s.is_queued_for_deletion():
			continue
		if s.global_position.distance_to(global_position) <= radius:
			s.overload_hit(amount)
	overload_hit(amount, false)


## Chain Lightning: up to chain_jumps() jumps, each to the nearest on-screen live enemy within
## chain_range() of the enemy struck last, that conducts (or can be shocked) and is not yet in this chain.
## Ties go to the lower spawn_index.
func _chain() -> void:
	var visited: Array[Scarecrow] = [self]
	var from := global_position
	var rng_px := mods.chain_range()
	for jump in mods.chain_jumps():
		var best: Scarecrow = null
		var best_d := INF
		for e in get_tree().get_nodes_in_group("enemies"):
			var s := e as Scarecrow
			if s == null or visited.has(s) or s.is_dead() or s.is_queued_for_deletion():
				continue
			var p := s.global_position
			if p.x < 0.0 or p.x > Tuning.VIEW.x or p.y < 0.0 or p.y > Tuning.VIEW.y:
				continue
			if s.conduction_bonus(&"lightning") <= 0.0:
				continue
			var d := p.distance_to(from)
			if d > rng_px:
				continue
			if d < best_d or (d == best_d and s.spawn_index < best.spawn_index):
				best = s
				best_d = d
		if best == null:
			return
		visited.append(best)
		from = best.global_position
		best.conduct_hit()


## Frost Nova: every other live, on-screen enemy within the radius (centre to centre, inclusive) gets
## frost_nova_hit(): the ice element effect of its own type, with no damage, no shield chip and no nova.
func _frost_nova() -> void:
	var radius := mods.frost_nova_radius()
	frost_novaed.emit(global_position, radius)
	for e in get_tree().get_nodes_in_group("enemies"):
		var s := e as Scarecrow
		if s == null or s == self or s.is_dead() or s.is_queued_for_deletion():
			continue
		var p := s.global_position
		if p.x < 0.0 or p.x > Tuning.VIEW.x or p.y < 0.0 or p.y > Tuning.VIEW.y:
			continue
		if p.distance_to(global_position) <= radius:
			s.frost_nova_hit()


## A10 run 8c: caught in another enemy's Frost Nova. Public, so statuses stay written only by this script.
## Exactly the ice effect an ice arrow's hit would apply (straw: put a burn out, then chill; a standing
## shield: put its fire out, then chill; iron: chill; slime: freeze, or chill while immune, nothing while
## frozen). No damage, so a shield is not chipped; it never starts another nova.
func frost_nova_hit() -> void:
	if is_dead():
		return
	_apply_element(&"ice")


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
	burn_time_left = mods.burn_duration()      # Tuning.BURN_DURATION without Blaze
	if not was_burning:
		spread_left = Tuning.WILDFIRE_CHECK     # A10 run 8: Wildfire checks 1 s after ignition, then every 1 s
		burning_started.emit()


## Ends Burning at once (burn_time_left 0, burning_ended once). Does nothing if not burning.
func extinguish() -> void:
	if is_burning():
		burn_time_left = 0.0
		burning_ended.emit()


## Sets Chilled to the full CHILL_DURATION (a re-hit refreshes, never stacks).
func chill() -> void:
	chill_time_left = mods.chill_duration()    # Tuning.CHILL_DURATION without Frost


## The types' own timers (shield burn, freeze, immunity); called every physics tick after the chill.
func _tick_statuses(_delta: float) -> void:
	pass


func _physics_process(delta: float) -> void:
	if is_dead() or is_queued_for_deletion():   # a reset in the same tick must not hit the gate
		return
	if is_burning():
		var burned := minf(delta, burn_time_left)
		_lose_hp(burn_dps() * burned)       # Tuning.BURN_DPS for every enemy but the Straw Giant
		burn_time_left -= delta
		# Summing 240 deltas of 1/60 leaves ~1e-14 instead of 0, which used to add a 241st tick.
		if burn_time_left <= BURN_END_EPSILON:
			burn_time_left = 0.0
			burning_ended.emit()
		_check_death()
		if is_dead():
			return
		if is_burning():
			_tick_wildfire(delta)
	if is_chilled():
		chill_time_left -= delta
		if chill_time_left <= BURN_END_EPSILON:
			chill_time_left = 0.0
	_tick_statuses(delta)
	if summon_every() > 0.0:           # A10 run 8c: bosses only
		_tick_summon(delta)
	if at_wall:
		var dps := gate_dps()
		if dps > 0.0:                  # a frozen slime deals none (Revision 2.3)
			attacking_gate.emit(dps * delta)
	elif not is_frozen():              # a frozen enemy never moves
		position.x += velocity.x * delta
		position.y = minf(position.y + velocity.y * delta, Tuning.SCARECROW_STOP_Y)
		at_wall = position.y >= Tuning.SCARECROW_STOP_Y


## A10 run 8c (Revision 17.6, 17.8): a boss summons every summon_every() s from when it entered, also at the
## wall; while summon_blocked() the timer pauses (it is not reset). Main places the summoned enemies.
func _tick_summon(delta: float) -> void:
	if summon_blocked():
		return
	summon_left -= delta
	if summon_left <= BURN_END_EPSILON:
		summon_left += summon_every()
		summons_done += 1
		summon_requested.emit(summon_type(), summon_count(), summons_done)


## A10 run 8 Wildfire (Revision 14.3, 14.6): while burning and the card is taken, every WILDFIRE_CHECK s
## from ignition, ignite every other live enemy within the radius (centre to centre, inclusive) that can
## catch it (straw, a fallen-shield scarecrow), is not burning and is not chilled. Through ignite() only.
func _tick_wildfire(delta: float) -> void:
	var radius := mods.wildfire_radius()
	if radius <= 0.0:
		return
	spread_left -= delta
	if spread_left > BURN_END_EPSILON:
		return
	spread_left += Tuning.WILDFIRE_CHECK
	for e in get_tree().get_nodes_in_group("enemies"):
		var s := e as Scarecrow
		if s == null or s == self or s.is_dead() or s.is_queued_for_deletion():
			continue
		if not s.can_catch_wildfire() or s.is_burning() or s.is_chilled():
			continue
		if s.global_position.distance_to(global_position) <= radius:
			s.ignite()


func _check_death() -> void:
	if is_dead():
		remove_from_group("enemies")
		died.emit()
		queue_free()
