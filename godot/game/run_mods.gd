class_name RunMods
extends RefCounted
## A10 run 8 (CHANGE-BRIEF.md Revision 14): the card levels of one run and what they change. Main owns one
## instance and is the only writer of `levels` (Game.take_card() and Game.reset()); the archer, every
## enemy and the views hold a reference and only read it through the getters below.
## At level 0 every getter returns the Tuning constant itself (or exactly 1.0 / 0), so a run without cards
## (every encounter, every earlier test, main.tscn on its own) computes exactly what it did before run 8.

## card id -> level (absent = 0). Written only by Game.
var levels := {}


func level(id: StringName) -> int:
	return int(levels.get(id, 0))


func _v(id: StringName, key: String = "values") -> Variant:
	return Tuning.CARDS[id][key][level(id) - 1]


func pierce() -> int:
	return int(_v(&"pierce")) if level(&"pierce") > 0 else 0


## Arrows per release (1 without the card).
func multishot() -> int:
	return int(_v(&"multishot")) if level(&"multishot") > 0 else 1


func homing() -> bool:
	return level(&"homing") > 0


func fire_interval() -> float:
	return float(_v(&"quick_shot")) if level(&"quick_shot") > 0 else Tuning.FIRE_INTERVAL


## The main arrow's physical damage: ARROW_DAMAGE (10), or Sharp Arrows' 20 / 30 / 40 (Revision 31). Extra arrows
## always deal Tuning.SIDE_ARROW_DAMAGE.
func arrow_damage() -> float:
	return float(_v(&"sharp_arrows")) if level(&"sharp_arrows") > 0 else Tuning.ARROW_DAMAGE


## Revision 19.4: Blaze no longer lengthens Burning (always BURN_DURATION, 4 s)...
func burn_duration() -> float:
	return Tuning.BURN_DURATION


## ... it raises the burn damage per second: BURN_DPS (4) without the card, then 8, 12, 16 (Revision 31).
func burn_dps() -> float:
	return float(_v(&"blaze")) if level(&"blaze") > 0 else Tuning.BURN_DPS


## Revision 22: the damage a fire arrow deals when it sets an enemy's own body burning: 6, then 14, 16, 18 (Revision 31:
## plain straw 14, 22, 30).
func ignite_damage(straw := false) -> float:
	var lv := level(&"blaze")
	if lv == 0:
		return Tuning.IGNITE_DAMAGE
	return float(Tuning.CARDS[&"blaze"]["ignite_straw" if straw else "ignite"][lv - 1])


## Revision 24: frozen ordinary enemies shatter when they die (Brittle Lv 2+).
func shatters() -> bool:
	return level(&"brittle") >= Tuning.SHATTER_FROM_BRITTLE


## 0 = no Wildfire.
func wildfire_radius() -> float:
	return float(_v(&"wildfire")) if level(&"wildfire") > 0 else 0.0


## Revision 31: the main fire arrow's area damage around its first hit (0 = no Wildfire): 18 / 36 / 54, within
## wildfire_radius().
func wildfire_area() -> float:
	return float(_v(&"wildfire", "area")) if level(&"wildfire") > 0 else 0.0


func chill_duration() -> float:
	return float(_v(&"frost")) if level(&"frost") > 0 else Tuning.CHILL_DURATION


func freeze_duration() -> float:
	return float(_v(&"frost")) if level(&"frost") > 0 else Tuning.FREEZE_DURATION


## Revision 19.5: Frost Lv 3 lets an ice hit freeze an ordinary enemy that is already chilled.
func frost_freezes() -> bool:
	return level(&"frost") >= 3


## Conduction multiplier for iron, the slime and the bosses: 1.0 without High Voltage, then 1.0, 1.25, 1.5 (Revision 31;
## was 1.5 / 2.0 at Lv 2 / 3).
func conduction_factor() -> float:
	return float(_v(&"high_voltage")) if level(&"high_voltage") > 0 else 1.0


## High Voltage's shock on scarecrows: 0 without the card, then 6, 9, 12 (Revision 31; was 8, 12, 16).
func shock() -> float:
	return float(_v(&"high_voltage", "shock")) if level(&"high_voltage") > 0 else 0.0


func chain_jumps() -> int:
	return int(_v(&"chain_lightning")) if level(&"chain_lightning") > 0 else 0


func chain_range() -> float:
	return float(_v(&"chain_lightning", "range")) if level(&"chain_lightning") > 0 else 0.0


## 0 = no Storm.
func storm_period() -> float:
	if level(&"storm") == 0:
		return 0.0
	# Revision 21: the card value, or Tuning.STORM_FAST_PERIOD once High Voltage and Chain Lightning are both at 3
	# (Revision 28: 7 s and 5.5 s; were 6 s and 4 s).
	if level(&"high_voltage") >= 3 and level(&"chain_lightning") >= 3:
		return Tuning.STORM_FAST_PERIOD
	return float(_v(&"storm"))


func repair_rate() -> float:
	return float(_v(&"repairer")) if level(&"repairer") > 0 else 0.0


func gate_factor() -> float:
	return float(_v(&"thick_gate")) if level(&"thick_gate") > 0 else 1.0


## The fire-on-chilled reaction damage (Melt): Tuning.FIRE_ON_CHILL_DAMAGE without the card.
func melt_damage() -> float:
	return float(_v(&"melt")) if level(&"melt") > 0 else Tuning.FIRE_ON_CHILL_DAMAGE


## A10 run 8c Brittle (Revision 17.2): the extra share of damage a chilled enemy takes; 0.0 without the card.
func brittle_bonus() -> float:
	return float(_v(&"brittle")) if level(&"brittle") > 0 else 0.0


## A10 run 8c Frost Nova (Revision 17.2): 0 = no Frost Nova.
func frost_nova_radius() -> float:
	return float(_v(&"frost_nova")) if level(&"frost_nova") > 0 else 0.0


## Revision 31: the main ice arrow's area damage around its first hit (0 = no Frost Nova): 20 / 32 / 44, within
## Tuning.FROST_NOVA_AREA_RADIUS (3.25 m).
func frost_nova_area() -> float:
	return float(_v(&"frost_nova", "area")) if level(&"frost_nova") > 0 else 0.0


## 0 = no Overload.
func overload_damage() -> float:
	return float(_v(&"overload")) if level(&"overload") > 0 else 0.0


func overload_radius() -> float:
	return float(_v(&"overload", "range")) if level(&"overload") > 0 else 0.0
