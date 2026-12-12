class_name AgentBehaviour
extends RefCounted
## What the Coordinator asks for one agent's new velocity. Subclasses override decide().

## The separation push of the last decision, by spawn index, for the debug view. Behaviours without
## separation leave it empty.
var last_push := {}


## The new velocity of agent `i` of `snap`, deciding from `snap` only.
func decide(_i: int, _snap: Snapshot, _delta: float) -> Vector2:
	return Vector2.ZERO
