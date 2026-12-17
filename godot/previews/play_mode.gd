extends Node
## A10 run 4 (temporary, until run 6's title screen): plays the real game/main.tscn in one mode.
## Calls only Main.start_mode(); Main does everything else (spawning, seeds, 90 s, pause, restart).
##   godot --path godot res://previews/play_encounter_1.tscn
##   godot --path godot res://previews/play_encounter_2.tscn
##   godot --path godot res://previews/play_endless.tscn

@export var mode: Game.Mode = Game.Mode.ENCOUNTER_1


func _ready() -> void:
	var game := $Main as Game
	game.start_mode(mode)
	print("play_mode: %s" % game.mode_name())
