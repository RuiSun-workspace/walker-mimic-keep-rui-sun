extends Node
## A10 run 2 preview (temporary, until run 4's modes): the real game/main.tscn with all four enemy types.
## Sets only Main.spawn_table; Main still does all spawning with its own rng, and every other rule
## (90 s, pause, restart, Space, F3) is the game's. game/main.tscn alone is unchanged.
##   godot --path godot res://previews/enemy_playground.tscn
## Each spawn event draws one entry: straw twice as often as the others; "slime" is a pack of three.

const TABLE: Array[StringName] = [&"scarecrow", &"scarecrow", &"shield", &"iron", &"slime"]


func _ready() -> void:
	var game := $Main as Game
	game.spawn_table = TABLE.duplicate()
	print("enemy_playground: spawn_table = %s" % [game.spawn_table])
