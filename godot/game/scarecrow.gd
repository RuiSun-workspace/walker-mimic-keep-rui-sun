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
## A10 run 8d (moved here from water_slime.gd): the enemy froze / thawed. Only the slime types froze before
## run 8d; Frost Lv 3 (Revision 19.5) lets an ordinary enemy freeze too.
signal frozen_started
signal thawed

const BURN_END_EPSILON := 1e-9      # s; float residue below this counts as burnt out (also used for the chill)

## A10 run 8: the run's card levels (RunMods). Game.spawn_scarecrow() sets it to Main's instance before
## the enemy enters the tree; this script only reads it. An enemy made outside Main keeps its own empty
## RunMods, so every rule below is exactly the no-card rule.
var mods: RunMods = RunMods.new()
## A10 run 8 Wildfire: seconds until the next spread check while burning. Written only by this script.
var spread_left := 0.0
## Revision 24: this burn's ignition damage has been dealt (cleared when the burn ends; Wildfire does not set it).
var ignite_paid := false
## Revision 24: killed by a shatter (so it does not shatter in turn).
var _shattered_by := false

var hp: float = Tuning.SCARECROW_HP
var burn_time_left: float = 0.0
## A10: seconds of Chilled left; written only by this script (hit(), chill(), the countdown).
var chill_time_left: float = 0.0
## A10 run 8d (moved here from water_slime.gd): seconds of Frozen left, and of freeze immunity after a thaw.
## Written only by this script (and the slime's _apply_element). Always 0 for an ordinary enemy without Frost
## Lv 3, so every earlier rule is unchanged.
var freeze_time_left: float = 0.0
var freeze_immune_left: float = 0.0
## A10 run 8d (Revision 19.9): seconds of Hasted left (the Straw Giant's Stomp); written only by this script.
var haste_time_left: float = 0.0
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


## A10 run 8d (Revision 19.10): x hp_scale (Main sets it before the enemy enters the tree: the Endless HP factor,
## and a boss's 1.6^(n-1)); 1.0 everywhere else, so SCARECROW_HP * 1.0 is exactly SCARECROW_HP.
func max_hp() -> float:
	return Tuning.SCARECROW_HP * hp_scale


## The type's own top speed (no status); the slime's freeze immunity and the like do not change it.
func base_speed() -> float:
	return Tuning.SCARECROW_SPEED


## A10 run 8d (Revision 19.9 Stomp): the top speed now, base_speed() x HASTE_FACTOR while hasted; CrowdSteering's
## force-limit truncation and brake zone use it. Not hasted it is exactly base_speed().
func top_speed() -> float:
	return base_speed() * Tuning.HASTE_FACTOR if is_hasted() else base_speed()


## The max speed after statuses (Chilled x CHILL_SPEED_FACTOR, Frozen 0, Hasted x HASTE_FACTOR through top_speed());
## CrowdSteering's seek and combine use it. With no status it is exactly base_speed(), so the A9 walk is unchanged.
func speed_cap() -> float:
	if is_frozen():
		return 0.0
	return top_speed() * Tuning.CHILL_SPEED_FACTOR if is_chilled() else top_speed()


## A10 run 8d (Revision 19.9, Q13): the Straw Giant's Stomp hastes this enemy for `time` s (a refresh, never a
## stack). Public, so the status stays written only by this script.
func haste(time: float) -> void:
	if is_dead():
		return
	haste_time_left = time


func is_hasted() -> bool:
	return haste_time_left > 0.0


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


## A10 run 8d: the Frost Lv 3 freeze of an ordinary enemy (Revision 19.5); the slime types override it.
func freeze_duration() -> float:
	return Tuning.FROST_FREEZE_DURATION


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


## Burning damage per second: Tuning.BURN_DPS, or Blaze's 6 / 8 / 10 (Revision 19.4).
func burn_dps() -> float:
	return mods.burn_dps()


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


## Seconds of freeze immunity after a thaw: FROST_FREEZE_IMMUNITY for an ordinary enemy frozen by Frost Lv 3
## (Revision 19.5); the slime types override it.
func freeze_immunity_time() -> float:
	return Tuning.FROST_FREEZE_IMMUNITY


## Presentation: whether a hit raises the Assignment 6 straw chips (Revision 2.4: not on iron or slime).
func raises_straw_chips() -> bool:
	return true


func is_burning() -> bool:
	return burn_time_left > 0.0


func is_chilled() -> bool:
	return chill_time_left > 0.0


func is_frozen() -> bool:
	return freeze_time_left > 0.0


func is_freeze_immune() -> bool:
	return freeze_immune_left > 0.0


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
## Revision 26 (Mimi's Blessing; arrow.gd passes these only for a volley): `elec_scale` multiplies this hit's
## conduction or shock (0.5 for a volley's other arrows; their halved physical damage comes in `damage`), and
## `magic` is the claimant's flat damage, taken after defences and Brittle (ShieldScarecrow passes 0 while its shield
## stands). With the defaults (1.0, 0.0) every number is bit-identical to before: x 1.0 is exact and the magic line
## does not run.
## Revision 28: `chain_ok` false (a volley's arrows that did not claim it) means this hit never starts Chain Lightning;
## everything else about the hit is unchanged. Default true: every other hit chains exactly as before.
func hit(damage: float, element: StringName, elec_scale: float = 1.0, magic: float = 0.0, chain_ok: bool = true) -> void:
	if is_dead():
		return
	var taken := damage_taken_factor()       # A10 run 8c Brittle: the state before this hit (Revision 17.8)
	var dealt := damage
	var reaction := element == &"fire" and is_chilled()
	if reaction:
		dealt += mods.melt_damage()           # Tuning.FIRE_ON_CHILL_DAMAGE without Melt (Revision 14.5)
	var bonus := conduction_bonus(element) * elec_scale
	# A10 run 8 Overload (Revision 14.5, 14.7): only with the card; decided on the state before this hit.
	var overload := element == &"lightning" and mods.overload_damage() > 0.0 \
			and (is_burning() or is_shield_burning())
	hp -= (dealt * physical_factor() + bonus) * taken
	if magic > 0.0:
		hp -= magic                           # Revision 26: flat, after defences and Brittle
	if reaction:
		chill_time_left = 0.0     # O1: the reaction uses the ice up; and no element effect from this arrow
		reacted.emit(global_position)     # A10 run 7: presentation only (steam)
	else:
		var was_burning := is_burning()
		_apply_element(element)
		# Revision 22, 24: the first fire arrow on a burning body in this burn deals the ignition damage once: the one
		# that lit it, or (06) the first arrow on a body Wildfire lit. Refreshes pay nothing; the flag clears when the
		# burn ends. A standing shield burning is not the body. Straw takes the straw values (07).
		if element == &"fire" and is_burning() and not ignite_paid and (Tuning.IGNITE_AFTER_WILDFIRE or not was_burning):
			ignite_paid = true
			hp -= mods.ignite_damage(Tuning.IGNITE_STRAW_TABLE and enemy_type() == &"scarecrow") * taken
	if overload:
		_overload()
	# A10 run 8c Frost Nova (Revision 17.2, 17.8): every ice arrow hit, a lethal one included; never recursive.
	if element == &"ice" and mods.frost_nova_radius() > 0.0:
		_frost_nova()
	hit_taken.emit(global_position)
	struck.emit(global_position, element, bonus > 0.0)
	# A10 run 8 Chain Lightning: a conducting (or shocking) lightning arrow hit starts a chain, even when
	# this hit is lethal (Revision 14.4); jumps never start further chains.
	if chain_ok and element == &"lightning" and bonus > 0.0 and mods.chain_jumps() > 0:
		_chain()
	_check_death()


## A10 run 8d (Revision 19.2): a Pierce arrow passing through after its first hit: the physical damage only
## (damage x physical_factor(), x damage_taken_factor() for Brittle), no element effect, no conduction, no
## reaction, no Frost Nova, Overload or Chain. It raises the straw chips (hit_taken) but no element hit effect
## (no struck). Public, so HP is still written only by this script; ShieldScarecrow adds the chip.
func pierce_hit(damage: float) -> void:
	if is_dead():
		return
	hp -= damage * physical_factor() * damage_taken_factor()
	hit_taken.emit(global_position)
	_check_death()


## A10 run 8: a conducted hit that is not an arrow (a Chain Lightning jump, or Storm): this enemy's own
## lightning conduction (or shock) only; no physical damage, no element effect, no further chain.
## Public, so HP is still written only by this script. Does nothing if the bonus is 0 (a standing shield).
## A10 run 8d (Revision 19.7): `factor` is the jump's share, CHAIN_DECAY^k for jump k; Storm passes 1.0.
func conduct_hit(factor: float = 1.0) -> void:
	if is_dead():
		return
	var bonus := conduction_bonus(&"lightning")
	if bonus <= 0.0:
		return
	_lose_hp(bonus * factor)
	chained.emit(global_position)
	_check_death()


## Revision 24 (Brittle Lv 2+): a frozen ordinary enemy died: every other live non-boss enemy within SHATTER_RADIUS
## takes shatter_hit(SHATTER_DAMAGE). Presentation through the "chain_fx" group. No recursion (_shattered_by).
func _shatter() -> void:
	get_tree().call_group(&"chain_fx", &"add_shatter", global_position)
	for e in get_tree().get_nodes_in_group("enemies"):
		var s := e as Scarecrow
		if s == null or s == self or s.is_dead() or s.is_queued_for_deletion() or s.is_boss():
			continue
		if s.global_position.distance_to(global_position) <= Tuning.SHATTER_RADIUS:
			s.shatter_hit(Tuning.SHATTER_DAMAGE)


## Revision 24: a shatter's damage (not reduced by the physical factor; Brittle applies). Public so HP is still
## written only here; ShieldScarecrow turns it into a chip while its shield stands.
func shatter_hit(amount: float) -> void:
	if is_dead():
		return
	_lose_hp(amount)
	if is_dead():
		_shattered_by = true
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


## Revision 26: caught in Mimi's Blessing pulse (Arrow._pulse(); never a boss or a standing shield): amount x
## overload_factor() (iron half). No status, no reaction, no signal of a hit, no further pulse; the normal death (and
## its shatter rule) follows. Public, so HP is still written only by this script.
## Revision 28 (Codex for Rui): flat: Brittle does not raise this pulse (it was x damage_taken_factor() through
## _lose_hp()); every other source keeps its Brittle.
func pulse_hit(amount: float) -> void:
	if is_dead() or is_boss() or is_shield_standing():
		return
	hp -= amount * overload_factor()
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
## Ties go to the lower spawn_index. A10 run 8d (Revision 19.7, plan Q6): jump k deals the target's own
## conduction x CHAIN_DECAY^k (the first jump 70 %).
func _chain() -> void:
	var visited: Array[Scarecrow] = [self]
	var from := global_position
	var rng_px := mods.chain_range()
	var factor := 1.0
	for jump in mods.chain_jumps():
		factor *= Tuning.CHAIN_DECAY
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
		# A10 Revision 19.11 (presentation only): World/CardFx draws an arc from the enemy struck last to this one.
		get_tree().call_group(&"chain_fx", &"add_arc", from, best.global_position)
		from = best.global_position
		best.conduct_hit(factor)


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
			_chill_or_freeze()


## A10 run 8d (Revision 19.5, plan Q8): the ice effect of an ordinary enemy (straw, a standing or fallen
## shield, iron; bosses only chill). While frozen, ice does nothing more. With Frost Lv 3, an ice hit on an
## enemy that is already chilled (before this hit), not freeze-immune and not a boss freezes it for
## freeze_duration() (1.5 s) and ends the chill (a frozen enemy is never chilled). Otherwise it chills, exactly
## as before run 8d.
func _chill_or_freeze() -> void:
	if is_frozen():
		return
	if mods.frost_freezes() and is_chilled() and not is_freeze_immune() and not is_boss():
		chill_time_left = 0.0
		freeze_time_left = freeze_duration()
		frozen_started.emit()
	else:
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
		ignite_paid = false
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
			ignite_paid = false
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
	_tick_freeze(delta)
	if is_hasted():
		haste_time_left -= delta
		if haste_time_left <= BURN_END_EPSILON:
			haste_time_left = 0.0
	_tick_statuses(delta)
	if summon_every() > 0.0:           # A10 run 8c: bosses only
		_tick_summon(delta)
	if at_wall:
		var dps := 0.0 if is_frozen() else gate_dps()
		if dps > 0.0:                  # a frozen enemy deals none (Revision 2.3, 19.5)
			attacking_gate.emit(dps * delta)
	elif not is_frozen():              # a frozen enemy never moves
		position.x += velocity.x * delta
		position.y = minf(position.y + velocity.y * delta, Tuning.SCARECROW_STOP_Y)
		at_wall = position.y >= Tuning.SCARECROW_STOP_Y


## A10 run 8d (moved here from water_slime.gd, unchanged): the freeze runs out, then freeze_immunity_time() s of
## immunity follow, then that runs out. Nothing happens while neither is set.
func _tick_freeze(delta: float) -> void:
	if is_frozen():
		freeze_time_left -= delta
		if freeze_time_left <= BURN_END_EPSILON:
			freeze_time_left = 0.0
			freeze_immune_left = freeze_immunity_time()
			thawed.emit()
	elif is_freeze_immune():
		freeze_immune_left -= delta
		if freeze_immune_left <= BURN_END_EPSILON:
			freeze_immune_left = 0.0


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
		var shatter := is_frozen() and not is_boss() and not _shattered_by and mods.shatters()
		remove_from_group("enemies")
		if shatter:
			_shatter()
		died.emit()
		queue_free()
