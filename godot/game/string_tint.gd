extends Node
## A10 run 7 (CHANGE-BRIEF.md §2.7, Revision 10.4): the bow string takes the colour of the current arrow
## element. The one writer of Archer/Rig/BowPivot/String.self_modulate. The AnimationTree keys only that
## sprite's position and scale (never a modulate), and archer.gd never touches it. Reads
## Archer.current_element only.

const STRENGTH := 0.8                     # how far the string moves from white towards the element colour

var _string: CanvasItem
var _archer: Archer


func _ready() -> void:
	_archer = get_parent() as Archer
	_string = _archer.get_node("Rig/BowPivot/String") as CanvasItem
	_apply()


func _process(_delta: float) -> void:
	_apply()


## The colour the string shows for element `e`.
static func tint_for(e: StringName) -> Color:
	return Color.WHITE.lerp(Tuning.ELEMENT_COLORS[e], STRENGTH)


func _apply() -> void:
	_string.self_modulate = tint_for(_archer.current_element)
