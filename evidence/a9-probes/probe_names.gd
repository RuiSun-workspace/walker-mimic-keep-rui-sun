extends SceneTree
## A9 Step 1 review probe: settles the Godot 4.7.2 names the CLAUDE.md draft listed as unconfirmed.
##   godot --headless --path godot --script "$(pwd -W)/evidence/a9-probes/probe_names.gd"


func _initialize() -> void:
	print("Godot %s" % Engine.get_version_info()["string"])
	var z := Vector2.ZERO
	print("Vector2.ZERO.normalized() = %s" % str(z.normalized()))
	print("Vector2(3,4).limit_length(2) = %s" % str(Vector2(3, 4).limit_length(2.0)))
	print("Vector2(0,0) / 0.0 = %s" % str(Vector2(0, 0) / 0.0))
	print("is_finite(INF) = %s, is_finite(1.0) = %s" % [is_finite(INF), is_finite(1.0)])
	print("Vector2(NAN, 0).is_finite() = %s, Vector2(1, 2).is_finite() = %s" % [Vector2(NAN, 0).is_finite(), Vector2(1, 2).is_finite()])
	print("KEY_F3 = %d" % KEY_F3)
	for m in ClassDB.class_get_method_list("CanvasItem", true):
		if m["name"] in ["draw_circle", "draw_arc", "draw_line", "queue_redraw"]:
			var args: PackedStringArray = []
			for a in m["args"]:
				args.append(a["name"])
			print("CanvasItem.%s(%s) default_args=%d" % [m["name"], ", ".join(args), m["default_args"].size()])
	quit(0)
