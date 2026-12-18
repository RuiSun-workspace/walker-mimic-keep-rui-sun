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

var _reaction_this_hit := false


func _ready() -> void:
	var e := get_parent() as Scarecrow
	e.reacted.connect(_on_reacted)
	e.struck.connect(_on_struck)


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
