class_name SlimeMother
extends WaterSlime
## A10 run 8c boss (CHANGE-BRIEF.md Revision 17.6, 17.8): the Slime Mother. A water slime at 2.2x with a crown:
## fire deals only physical damage and never lights it; lightning conducts 20 (x High Voltage's factor).
## 500 HP x hp_scale, 70 px/s, 30 gate damage per second. Summons a pack of 3 slimes every 10 s.
## Weakness: an ice hit freezes it for 1.5 s (0.5 x the slime's freeze, so Frost gives 2 / 2.5 / 3 s), then
## 4 s of immunity (an ice hit chills it instead). While frozen it takes x2 from every source (on top of
## Brittle), deals no gate damage and the summon timer pauses.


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


func freeze_duration() -> float:
	return mods.freeze_duration() * Tuning.MOTHER_FREEZE_SCALE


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
