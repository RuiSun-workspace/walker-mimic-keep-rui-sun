class_name Volley
extends RefCounted
## Revision 26 (design: Codex under Rui's delegation; implementation: Claude): one release of the archer after
## Mimi's Blessing (Tuning, "Revision 26"). Archer._fire_dir() makes one per release, only when RunMods.blessing > 0,
## and hands the same object to every arrow of that release; arrows of other releases, even in flight at the same
## time, have their own. Everything but `claimed` is the state at release and never changes afterwards.
## `claimed` is written only by Arrow (the first arrow of this release to touch a live enemy sets it); no enemy
## carries a flag for it.

var blessing := 0                     # Mimi's Blessing level at release, 1..BLESSING_MAX
var ms_level := 0                     # Multishot level at release, 0..3
var wildfire_level := 0               # Wildfire level at release, 0..3
var element: StringName = &"fire"     # the release's element
var frost_nova_level := 0             # Revision 28: Frost Nova level at release, 0..3
var blaze_level := 0                  # Revision 29: Blaze level at release, 0..3
var claimed := false


func _init(p_blessing: int = 0, p_ms_level: int = 0, p_wildfire_level: int = 0, p_element: StringName = &"fire",
		p_frost_nova_level: int = 0, p_blaze_level: int = 0) -> void:
	blessing = p_blessing
	ms_level = p_ms_level
	wildfire_level = p_wildfire_level
	element = p_element
	frost_nova_level = p_frost_nova_level
	blaze_level = p_blaze_level


## The volley of a release made now, or null when there is no Blessing (every arrow then behaves as before).
static func from_mods(mods: RunMods, p_element: StringName) -> Volley:
	if mods.blessing <= 0:
		return null
	return Volley.new(mods.blessing, mods.level(&"multishot"), mods.level(&"wildfire"), p_element, mods.level(&"frost_nova"),
			mods.level(&"blaze"))


## The claimant's flat magic damage: BLESSING_MAGIC by blessing + BLESSING_MS_EXTRA by Multishot level (at release).
func magic() -> float:
	if blessing <= 0:
		return 0.0
	var b := Tuning.BLESSING_MAGIC[mini(blessing, Tuning.BLESSING_MAX) - 1]
	return b + Tuning.BLESSING_MS_EXTRA[clampi(ms_level, 0, Tuning.BLESSING_MS_EXTRA.size() - 1)]


## The pulse at the claimant's impact (0 = no pulse), added into one pulse:
##   fire with Wildfire: WILDFIRE_PULSE (Blessing 1) or WILDFIRE_PULSE_B2 (Blessing 2 and 3; Revision 28);
##   ice with Frost Nova: FROST_NOVA_PULSE (Revision 28);
##   blessing >= BLESSING_PULSE_ALL_FROM: BLESSING_PULSE_ALL, any element;
##   blessing >= BLESSING_PULSE_ALL_FROM with Blaze: BLAZE_PULSE by the Blaze level at release, any element (Revision 29).
func pulse_amount() -> float:
	if blessing <= 0:
		return 0.0
	var a := 0.0
	if element == &"fire" and wildfire_level > 0:
		var table: Array[float] = Tuning.WILDFIRE_PULSE_B2 if blessing >= 2 else Tuning.WILDFIRE_PULSE
		a += table[mini(wildfire_level, table.size()) - 1]
	if element == &"ice" and frost_nova_level > 0:
		a += Tuning.FROST_NOVA_PULSE[mini(frost_nova_level, Tuning.FROST_NOVA_PULSE.size()) - 1]
	if blessing >= Tuning.BLESSING_PULSE_ALL_FROM:
		a += Tuning.BLESSING_PULSE_ALL
		if blaze_level > 0:
			a += Tuning.BLAZE_PULSE[mini(blaze_level, Tuning.BLAZE_PULSE.size()) - 1]
	return a
