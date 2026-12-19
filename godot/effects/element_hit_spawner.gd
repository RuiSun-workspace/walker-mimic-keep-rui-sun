extends Node
## Presentation only (A10 run 2, CHANGE-BRIEF.md Revision 2): on the parent enemy's `struck`, puts one
## NEW ice or lightning hit effect under World/Effects (group "effects"), never under the enemy, so a
## lethal hit cannot free it. Fire adds nothing here (its hit keeps the Assignment 6 burst exactly).
## A conducting lightning hit (iron, slime) gets the bigger branched variant. Reads the signal only.

const ICE_HIT := preload("res://effects/ice_hit.tscn")
const LIGHTNING_HIT := preload("res://effects/lightning_hit.tscn")


func _ready() -> void:
	(get_parent() as Scarecrow).struck.connect(_on_struck)
	# A10 run 8: a Chain Lightning jump or a Storm discharge shows the conducting lightning effect.
	(get_parent() as Scarecrow).chained.connect(func(at: Vector2) -> void: _on_struck(at, &"lightning", true))


func _on_struck(at: Vector2, element: StringName, conducted: bool) -> void:
	var scene: PackedScene
	match element:
		&"ice":
			scene = ICE_HIT
		&"lightning":
			scene = LIGHTNING_HIT
		_:
			return
	var effects := get_tree().get_first_node_in_group("effects") as Node2D
	if effects == null:          # an enemy outside main.tscn has nowhere to put an effect
		return
	var fx := scene.instantiate() as Node2D
	fx.set("conducted", conducted)
	effects.add_child(fx)
	fx.global_position = at
