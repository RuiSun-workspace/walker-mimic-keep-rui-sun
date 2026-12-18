extends Node2D
## Presentation only (A10 run 2, CHANGE-BRIEF.md §2.4, §10.5 #2). Script on the ShieldEmbers instance of
## the unchanged burning_embers.tscn inside shield_scarecrow.tscn: the wooden shield's own flames.
## Emits at full rate exactly while the parent's is_shield_burning() is true, so the flame effect, the
## burning state and the burn progress stop on the same frame when ice puts the shield out or the shield
## falls. Reads the enemy only; writes only its own emitters (never `amount`). The body's Burning keeps
## the Assignment 6 BurningEmbers and its driver, untouched.

const EMBER_RATIO := 0.35

var _enemy: Scarecrow
var _emitters: Array[GPUParticles2D] = []


func _ready() -> void:
	_enemy = get_parent() as Scarecrow
	_emitters = [$Embers as GPUParticles2D, $Smoke as GPUParticles2D]
	_apply()


func _process(_delta: float) -> void:
	_apply()


## True while the shield's flames are emitting (read by tests).
func is_emitting() -> bool:
	return _emitters[0].emitting


func _apply() -> void:
	var on := _enemy != null and is_instance_valid(_enemy) and _enemy.is_shield_burning()
	for e in _emitters:
		if e.emitting != on:
			e.emitting = on
		# Revision 12: the shield's own look (enemy_body.gd char and rim flames) carries the burning, so
		# the straw-style embers run at a third of their rate here; the smoke stays full.
		e.amount_ratio = (EMBER_RATIO if e == _emitters[0] else 1.0) if on else 0.0
