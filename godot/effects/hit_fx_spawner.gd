extends Node
## Presentation only (A10 run 7, Revision 10.2, 10.3, 10.6): puts one new hit effect under World/HitFx
## (group "hitfx"), never under the enemy and never under World/Effects, so the Assignment 6 tests, which
## count World/Effects, see exactly what they saw before. Reads the parent enemy's signals only:
##   reacted (fire on a chilled enemy, the +15 reaction) -> STEAM; the struck(fire) that follows it in
##                                                         the same hit() adds nothing more
##   struck(fire) on straw or a shield                   -> nothing here (Revision 11.1: the A6 straw burst
##                                                         and the burning look are the fire hit)
##   struck(fire) on iron or the slime                   -> FIZZLE (they never burn)
## Ice and lightning keep their run-2 effects in World/Effects (ElementHitSpawner).

const FIZZLE_HIT := preload("res://effects/fizzle_hit.tscn")
const STEAM_HIT := preload("res://effects/steam_hit.tscn")
const HIT_FX := preload("res://effects/hit_fx.gd")

var _reaction_this_hit := false


func _ready() -> void:
	var e := get_parent() as Scarecrow
	e.reacted.connect(_on_reacted)
	e.struck.connect(_on_struck)
	e.overloaded.connect(_on_overloaded)
	e.frost_novaed.connect(_on_frost_novaed)


## A10 run 8c: a Frost Nova (Revision 17.2, 17.8): a pale ring the size of its radius.
func _on_frost_novaed(at: Vector2, radius: float) -> void:
	var box := get_tree().get_first_node_in_group("hitfx") as Node2D
	if box == null:
		return
	var fx := HIT_FX.new() as Node2D
	fx.set("kind", 3)                  # HitFx Kind.FROST_NOVA
	fx.set("life", Tuning.FROST_NOVA_FX_TIME)
	fx.set("radius", radius)
	box.add_child(fx)
	fx.global_position = at


## A10 run 8: an Overload burst (Revision 14.5): a small orange burst the size of its radius.
func _on_overloaded(at: Vector2, radius: float) -> void:
	var box := get_tree().get_first_node_in_group("hitfx") as Node2D
	if box == null:
		return
	var fx := HIT_FX.new() as Node2D
	fx.set("kind", 2)                  # HitFx Kind.OVERLOAD
	fx.set("life", 0.55)                # Revision 19.11: the fireball look (was 0.4)
	fx.set("radius", radius)
	box.add_child(fx)
	fx.global_position = at


func _on_reacted(at: Vector2) -> void:
	_reaction_this_hit = true
	_place(STEAM_HIT, at)


func _on_struck(at: Vector2, element: StringName, _conducted: bool) -> void:
	if element != &"fire":
		return
	if _reaction_this_hit:              # reacted is emitted earlier in the same hit(): the steam is shown
		_reaction_this_hit = false
		return
	if not (get_parent() as Scarecrow).raises_straw_chips():
		_place(FIZZLE_HIT, at)


func _place(scene: PackedScene, at: Vector2) -> void:
	var box := get_tree().get_first_node_in_group("hitfx") as Node2D
	if box == null:                     # an enemy outside main.tscn has nowhere to put an effect
		return
	var fx := scene.instantiate() as Node2D
	box.add_child(fx)
	fx.global_position = at
