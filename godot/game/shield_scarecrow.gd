class_name ShieldScarecrow
extends Scarecrow
## Wooden-shield scarecrow (CHANGE-BRIEF.md §2.4 "Wooden shield", O2, Revision 2.5, Revision 15).
## While the shield stands: arrows and reactions deal 0 to the body (physical_factor 0), the body cannot burn,
## a fire hit sets the SHIELD burning, an ice hit puts a burning shield out (the durability already lost
## stays lost) and chills. A fire hit on a chilled shield is the reaction: 0 damage, chill over, nothing lit.
## Revision 15.1: the shield has SHIELD_DURABILITY. Every arrow hit on a standing shield (any element, Melt,
## each Multishot and Pierce arrow: each calls hit()) chips SHIELD_CHIP_FACTOR x the arrow's damage; burning
## removes SHIELD_BURN_DPS per second (Blaze does not change it). At 0 the shield falls, and from then on every
## hook is the straw scarecrow's (40 HP, 45 px/s, can burn). The arrow that breaks it spends its element on the
## shield (Revision 15.4): the body takes 0 and is not lit; an ice arrow's chill stays on the enemy. Chain,
## Storm and the High Voltage shock are blocked and never chip (they do not go through hit()); Overload blows
## a standing shield off (Revision 14.7).
## shield_durability and shield_burning are written only by this script.

signal shield_ignited
signal shield_extinguished
signal shield_fell

## Durability left on the shield; 0 = the shield has fallen (Revision 15.1, test-contract name, Revision 15.4).
var shield_durability: float = Tuning.SHIELD_DURABILITY
var shield_burning := false


func enemy_type() -> StringName:
	return &"shield"


func is_shield_standing() -> bool:
	return shield_durability > 0.0


func is_shield_burning() -> bool:
	return shield_burning


func base_speed() -> float:
	return Tuning.SHIELD_SPEED if is_shield_standing() else Tuning.SCARECROW_SPEED


func physical_factor() -> float:
	return 0.0 if is_shield_standing() else 1.0


func gate_dps() -> float:
	return Tuning.SHIELD_GATE_DPS


func steer_radius() -> float:
	return Tuning.SHIELD_RADIUS


## A10 run 8: a standing shield blocks High Voltage's shock (O2, Revision 14.6); once it falls the body
## is a straw scarecrow. Without the card both are 0, as before.
func conduction_bonus(element: StringName) -> float:
	return 0.0 if is_shield_standing() else super(element)


## A10 run 8 Wildfire: only once the shield has fallen (Revision 14.6).
func can_catch_wildfire() -> bool:
	return not is_shield_standing()


## Revision 15.1: an arrow's hit. Every rule of the hit itself is the base script's (the shield's element
## effects in _apply_element below); then, if the shield stood before the hit and still stands (an Overload
## from this same hit may have blown it off), the arrow chips it.
## Revision 26: the same signature as Scarecrow.hit(). A standing shield blocks the Blessing's magic (0 to the body);
## the chip below follows `damage`, which a volley's other arrows pass already halved.
func hit(damage: float, element: StringName, elec_scale: float = 1.0, magic: float = 0.0, chain_ok: bool = true) -> void:
	if is_dead():
		return
	var standing := is_shield_standing()
	super(damage, element, elec_scale, 0.0 if standing else magic, chain_ok)
	if standing and is_shield_standing() and not is_dead():
		shield_durability -= Tuning.SHIELD_CHIP_FACTOR * damage
		if shield_durability <= BURN_END_EPSILON:
			_shield_falls()


## A10 run 8d (Revision 19.2, plan Q5): a Pierce pass-through still chips a standing shield (0.5 x its
## damage), like any arrow; the body takes its physical damage only (0 while the shield stands).
func pierce_hit(damage: float) -> void:
	if is_dead():
		return
	var standing := is_shield_standing()
	super(damage)
	if standing and is_shield_standing() and not is_dead():
		shield_durability -= Tuning.SHIELD_CHIP_FACTOR * damage
		if shield_durability <= BURN_END_EPSILON:
			_shield_falls()


## A10 run 8 Overload (Revision 14.7): a standing shield caught in the burst is blown off at once and the
## burst's damage goes into the shield, so the body takes 0. A fallen-shield scarecrow takes the burst in
## full, like straw.
## Revision 24: a standing shield takes a shatter as a chip (SHIELD_CHIP_FACTOR x amount); the body takes nothing.
func shatter_hit(amount: float) -> void:
	if is_dead():
		return
	if is_shield_standing():
		shield_durability -= Tuning.SHIELD_CHIP_FACTOR * amount
		if shield_durability <= BURN_END_EPSILON:
			_shield_falls()
		return
	super(amount)


func overload_hit(amount: float, check: bool = true) -> void:
	if is_dead():
		return
	if is_shield_standing():
		_shield_falls()
		return
	super(amount, check)


func _shield_falls() -> void:
	shield_durability = 0.0
	shield_burning = false
	shield_fell.emit()


func _apply_element(element: StringName) -> void:
	if not is_shield_standing():
		super(element)
		return
	match element:
		&"fire":
			if not shield_burning:
				shield_burning = true
				shield_ignited.emit()
		&"ice":
			if shield_burning:
				shield_burning = false
				shield_extinguished.emit()
			_chill_or_freeze()                # Revision 19.5: a standing shield is an ordinary enemy for Frost Lv 3


func _tick_statuses(delta: float) -> void:
	if shield_burning:
		shield_durability -= Tuning.SHIELD_BURN_DPS * delta
		if shield_durability <= BURN_END_EPSILON:
			_shield_falls()
