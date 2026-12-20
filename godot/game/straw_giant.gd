class_name StrawGiant
extends Scarecrow
## A10 run 8c boss (CHANGE-BRIEF.md Revision 17.6, 17.8): the Straw Giant. A straw scarecrow at 2.2x with a
## crown: every straw rule applies (fire ignites, ice puts a burn out then chills, lightning only shocks with
## High Voltage, Wildfire catches, Melt, Brittle, Frost Nova). 600 HP x hp_scale, 15 px/s, 25 gate damage per
## second. Summons 3 straw scarecrows every 8 s (Main places them). Weakness: while burning its burning deals
## 3 x BURN_DPS and the summon timer pauses.
## HP: max_hp() uses hp_scale, which Main sets before the boss enters the tree (its setter sets hp).
## A10 run 8d skills (CHANGE-BRIEF.md Revision 19.9, Q9, Q12, Q13):
##   Stomp: every GIANT_STOMP_EVERY s a GIANT_STOMP_WINDUP s wind-up (skill_state() &"stomp_windup"), then every
##          live non-boss enemy on screen is hasted for HASTE_TIME s. The cooldown and the wind-up pause while it
##          burns (its weakness); a Stomp that has landed is not undone.
##   Enrage: once its HP is strictly below GIANT_ENRAGE_HP of max HP (and it is alive) it is enraged for good:
##          speed x GIANT_ENRAGE_SPEED, drawn red by its SkillCue. Checked in _check_death(), which runs after every
##          HP loss.
## Timers and flags are written only by this script; tests read them.

## A10 run 8d: presentation only (its SkillCue): a Stomp landed.
signal stomped

var stomp_left: float = Tuning.GIANT_STOMP_EVERY
var stomp_windup_left := 0.0
var enraged := false


func skill_state() -> StringName:
	return &"stomp_windup" if stomp_windup_left > 0.0 else &"idle"


func is_enraged() -> bool:
	return enraged


func enemy_type() -> StringName:
	return &"straw_giant"


func is_boss() -> bool:
	return true


func boss_name() -> String:
	return "Straw Giant"


func max_hp() -> float:
	return Tuning.GIANT_HP * hp_scale


func base_speed() -> float:
	return Tuning.GIANT_SPEED * Tuning.GIANT_ENRAGE_SPEED if enraged else Tuning.GIANT_SPEED


func _tick_statuses(delta: float) -> void:
	if is_burning():                     # weakness: cooldown and wind-up pause
		return
	if stomp_windup_left > 0.0:
		stomp_windup_left -= delta
		if stomp_windup_left <= BURN_END_EPSILON:
			stomp_windup_left = 0.0
			_stomp()
	stomp_left -= delta
	if stomp_left <= BURN_END_EPSILON:
		stomp_left += Tuning.GIANT_STOMP_EVERY
		stomp_windup_left = Tuning.GIANT_STOMP_WINDUP


## Every live, non-boss enemy on screen (centre inside 0..VIEW, inclusive) is hasted, through its public haste().
func _stomp() -> void:
	stomped.emit()
	for e in get_tree().get_nodes_in_group("enemies"):
		var s := e as Scarecrow
		if s == null or s == self or s.is_boss() or s.is_dead() or s.is_queued_for_deletion():
			continue
		var p := s.global_position
		if p.x >= 0.0 and p.x <= Tuning.VIEW.x and p.y >= 0.0 and p.y <= Tuning.VIEW.y:
			s.haste(Tuning.HASTE_TIME)


func _check_death() -> void:
	if not enraged and not is_dead() and hp < max_hp() * Tuning.GIANT_ENRAGE_HP:
		enraged = true
	super()


func gate_dps() -> float:
	return Tuning.GIANT_GATE_DPS


func steer_radius() -> float:
	return Tuning.BOSS_RADIUS


func hit_radius() -> float:
	return Tuning.BOSS_HIT_RADIUS


func pick_radius() -> float:
	return Tuning.BOSS_PICK_RADIUS


## Revision 19.4: x3 of the run's burn rate (4, or Blaze's 6 / 8 / 10).
func burn_dps() -> float:
	return mods.burn_dps() * Tuning.GIANT_BURN_FACTOR


func summon_every() -> float:
	return Tuning.GIANT_SUMMON_EVERY


func summon_blocked() -> bool:
	return is_burning()


func summon_type() -> StringName:
	return &"scarecrow"


func summon_count() -> int:
	return Tuning.GIANT_SUMMON_COUNT
