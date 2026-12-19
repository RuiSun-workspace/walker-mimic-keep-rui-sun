class_name StrawGiant
extends Scarecrow
## A10 run 8c boss (CHANGE-BRIEF.md Revision 17.6, 17.8): the Straw Giant. A straw scarecrow at 2.2x with a
## crown: every straw rule applies (fire ignites, ice puts a burn out then chills, lightning only shocks with
## High Voltage, Wildfire catches, Melt, Brittle, Frost Nova). 600 HP x hp_scale, 15 px/s, 25 gate damage per
## second. Summons 3 straw scarecrows every 8 s (Main places them). Weakness: while burning its burning deals
## 3 x BURN_DPS and the summon timer pauses.
## HP: max_hp() uses hp_scale, which Main sets before the boss enters the tree (its setter sets hp).


func enemy_type() -> StringName:
	return &"straw_giant"


func is_boss() -> bool:
	return true


func boss_name() -> String:
	return "Straw Giant"


func max_hp() -> float:
	return Tuning.GIANT_HP * hp_scale


func base_speed() -> float:
	return Tuning.GIANT_SPEED


func gate_dps() -> float:
	return Tuning.GIANT_GATE_DPS


func steer_radius() -> float:
	return Tuning.BOSS_RADIUS


func hit_radius() -> float:
	return Tuning.BOSS_HIT_RADIUS


func pick_radius() -> float:
	return Tuning.BOSS_PICK_RADIUS


func burn_dps() -> float:
	return Tuning.BURN_DPS * Tuning.GIANT_BURN_FACTOR


func summon_every() -> float:
	return Tuning.GIANT_SUMMON_EVERY


func summon_blocked() -> bool:
	return is_burning()


func summon_type() -> StringName:
	return &"scarecrow"


func summon_count() -> int:
	return Tuning.GIANT_SUMMON_COUNT
