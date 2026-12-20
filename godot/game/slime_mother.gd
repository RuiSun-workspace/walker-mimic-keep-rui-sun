class_name SlimeMother
extends WaterSlime
## A10 run 8c boss (CHANGE-BRIEF.md Revision 17.6, 17.8): the Slime Mother. A water slime at 2.2x with a crown:
## fire deals only physical damage and never lights it; lightning conducts 20 (x High Voltage's factor).
## 300 HP x hp_scale, 40 px/s, 20 gate damage per second. Summons a pack of 3 slimes every 12 s.
## Weakness: an ice hit freezes it; while frozen it takes x2 from every source (on top of Brittle), deals no gate
## damage and the summon timer pauses.
## A10 run 8d (Revision 19.9, Q9-Q11):
##   Ice resistance: frozen for MOTHER_FREEZE (0.8 s) at every Frost level, then MOTHER_IMMUNITY (5 s) immune (an
##          ice hit chills it instead).
##   Leap: every MOTHER_LEAP_EVERY s it jumps MOTHER_LEAP_DIST px sideways over MOTHER_LEAP_TIME s (skill_state()
##          &"leaping"), away from the archer's x (to the right when level with it), its x kept in [140, 1140]. This
##          script writes its own position. The cooldown pauses while it is frozen; a leap in motion finishes.
##   Split: once, the first time its HP falls to MOTHER_SPLIT_HP of max HP or below while it is still alive (not on a
##          lethal hit; also while frozen), it asks Main for MOTHER_SPLIT_COUNT slimes beside it (split_requested).
## `archer` is a read-only reference Main sets before the boss enters the tree; without one it leaps away from x 640.

## A10 run 8d: Main places `count` slimes MOTHER_SPLIT_SIDE px either side of this boss (summoned = true).
signal split_requested(count: int)
## Presentation only (its SkillCue): a leap began.
signal leaped

var archer: Node2D = null
var leap_every_left: float = Tuning.MOTHER_LEAP_EVERY
var leap_left := 0.0
var leap_dir := 0.0
var split_done := false


func enemy_type() -> StringName:
	return &"slime_mother"


func is_boss() -> bool:
	return true


func boss_name() -> String:
	return "Slime Mother"


func max_hp() -> float:
	return Tuning.MOTHER_HP * hp_scale


func base_speed() -> float:
	return Tuning.MOTHER_SPEED


func conduction_bonus(element: StringName) -> float:
	return Tuning.MOTHER_CONDUCTION * mods.conduction_factor() if element == &"lightning" else 0.0


func gate_dps() -> float:
	return 0.0 if is_frozen() else Tuning.MOTHER_GATE_DPS


## Revision 19.9: 0.8 s at every Frost level (Frost does not lengthen it).
func freeze_duration() -> float:
	return Tuning.MOTHER_FREEZE


func freeze_immunity_time() -> float:
	return Tuning.MOTHER_IMMUNITY


func damage_taken_factor() -> float:
	return super() * (Tuning.MOTHER_FROZEN_DAMAGE if is_frozen() else 1.0)


func steer_radius() -> float:
	return Tuning.BOSS_RADIUS


func hit_radius() -> float:
	return Tuning.BOSS_HIT_RADIUS


func pick_radius() -> float:
	return Tuning.BOSS_PICK_RADIUS


func summon_every() -> float:
	return Tuning.MOTHER_SUMMON_EVERY


func summon_blocked() -> bool:
	return is_frozen()


func summon_type() -> StringName:
	return &"slime"


func summon_count() -> int:
	return Tuning.PACK_SIZE


func skill_state() -> StringName:
	return &"leaping" if leap_left > 0.0 else &"idle"


func _tick_statuses(delta: float) -> void:
	if leap_left > 0.0:
		var step := minf(delta, leap_left)
		position.x = clampf(position.x + leap_dir * Tuning.MOTHER_LEAP_DIST / Tuning.MOTHER_LEAP_TIME * step,
				Tuning.MOTHER_LEAP_X_MIN, Tuning.MOTHER_LEAP_X_MAX)
		leap_left -= step
		if leap_left <= BURN_END_EPSILON:
			leap_left = 0.0
	if is_frozen():                      # weakness: the cooldown pauses
		return
	leap_every_left -= delta
	if leap_every_left <= BURN_END_EPSILON:
		leap_every_left += Tuning.MOTHER_LEAP_EVERY
		var ax := archer.global_position.x if is_instance_valid(archer) else Tuning.VIEW.x / 2.0
		leap_dir = 1.0 if position.x >= ax else -1.0
		leap_left = Tuning.MOTHER_LEAP_TIME
		leaped.emit()


func _check_death() -> void:
	if not split_done and not is_dead() and hp <= max_hp() * Tuning.MOTHER_SPLIT_HP:
		split_done = true
		split_requested.emit(Tuning.MOTHER_SPLIT_COUNT)
	super()
