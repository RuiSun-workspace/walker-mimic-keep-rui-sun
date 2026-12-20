extends Sprite2D
## Presentation only: shows the parent Scarecrow's Burning state through burning_tint.gdshader.
## Reads burn_time_left every frame and writes burn_mix to this Sprite's own ShaderMaterial
## (local to each scarecrow instance). Never writes game state; no TIME or frame count, so the
## fade follows the game timer, Engine.time_scale and pause (CHANGE-BRIEF Rules 1-6).

const SiegeMotion := preload("res://art/siege/siege_motion.gd")
var siege: SiegeMotion
const BURN_MIX_MAX := 0.65


func _ready() -> void:
	# Only straw and shield bodies display this Sprite. Bosses have their own presenters.
	var e := get_parent() as Scarecrow
	if e != null and not e.is_boss():
		e.attacking_gate.connect(_on_gate_tick)
	if visible and e != null:
		preload("res://art/field_art.gd").hay(self, true)


func _process(_delta: float) -> void:
	var s := get_parent() as Scarecrow
	# A10 run 8: divided by the run's burn duration (Tuning.BURN_DURATION without Blaze, Revision 14.4).
	var mix := BURN_MIX_MAX * clampf(s.burn_time_left / s.burn_duration(), 0.0, 1.0)
	(material as ShaderMaterial).set_shader_parameter("burn_mix", mix)

func _on_gate_tick(_amount: float) -> void:
	var e := get_parent() as Scarecrow
	if e == null or not e.at_wall or e.is_frozen() or e.is_dead():
		return
	if siege == null:
		siege = SiegeMotion.new()
		siege.setup(self,e)
	siege.tick(get_physics_process_delta_time())
