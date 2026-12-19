class_name ShieldScarecrow
extends Scarecrow
## Wooden-shield scarecrow (CHANGE-BRIEF.md §2.4 "Wooden shield", O2, Revision 2.5).
## While the shield stands: arrows and reactions deal 0 (physical_factor 0), the body cannot burn, a fire
## hit sets the SHIELD burning, an ice hit puts a burning shield out (the burning already done is kept)
## and chills. A fire hit on a chilled shield is the reaction: 0 damage, chill over, nothing lit.
## A burning shield never goes out by itself; after SHIELD_BURN_TO_BREAK s of accumulated burning it
## falls, and from then on every hook is the straw scarecrow's (40 HP, 45 px/s, can burn). The body is
## not burning when the shield falls; fire on an already burning shield changes nothing (Revision 2.5).
## shield_burn_left and shield_burning are written only by this script.

signal shield_ignited
signal shield_extinguished
signal shield_fell

## Seconds of shield burning still needed to destroy it; 0 = the shield has fallen.
var shield_burn_left: float = Tuning.SHIELD_BURN_TO_BREAK
var shield_burning := false


func enemy_type() -> StringName:
	return &"shield"


func is_shield_standing() -> bool:
	return shield_burn_left > 0.0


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


## A10 run 8 Overload (Revision 14.7): a standing shield caught in the burst is blown off at once (it falls
## as when its burning reaches 5 s) and the burst's damage goes into the shield, so the body takes 0.
## A fallen-shield scarecrow takes the burst in full, like straw.
func overload_hit(amount: float, check: bool = true) -> void:
	if is_dead():
		return
	if is_shield_standing():
		_shield_falls()
		return
	super(amount, check)


func _shield_falls() -> void:
	shield_burn_left = 0.0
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
			chill()


func _tick_statuses(delta: float) -> void:
	if shield_burning:
		shield_burn_left -= delta
		if shield_burn_left <= BURN_END_EPSILON:
			_shield_falls()
