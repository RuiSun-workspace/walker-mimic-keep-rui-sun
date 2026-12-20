extends RefCounted
## A10 run 4: the stand-in player of CHANGE-BRIEF.md §5 (Revision 4). Not a human; a printed fixture.
## Each physics tick, step() chooses a movement and an element from observable state only, and acts
## only through real input:
##   - movement: Input.action_press/action_release("move_left"/"move_right"), dead zone +-8 px, exactly
##     as tools/balance_sim.gd's "chase";
##   - element: real Space InputEventKey events (physical_keycode KEY_SPACE, pressed then released),
##     each delivered with Input.parse_input_event + Input.flush_buffered_events, as many presses as the
##     fire -> lightning -> ice cycle needs.
## It reads (§4 test contract): each enemy's position, enemy_type(), is_chilled(), is_frozen(),
## is_freeze_immune(), is_shield_standing(), is_shield_burning() and is_dead(); the archer's
## current_element. Beyond §4, Rui allowed two reads (Revision 4.5, Q9):
##   - archer.position.x (where the archer stands, to steer toward a chosen x);
##   - archer.nearest_target() (the public, side-effect-free query of whom the archer aims at, so the bot
##     does not copy the 120 degree cone rule). Below it is called N.
## A10 run 8d (Revision 19.1, plan Q17): the archer no longer aims at the nearest enemy; it shoots straight up
## unless a mark can be shot. N is now shot_for(): archer.aim_target() (the mark), else archer.column_target()
## (the public, side-effect-free query of whom a straight shot meets first), else the bot's own move target.
## A10 run 8d (Revision 19.14): every policy also marks its current move target with a real left click (see
## _mark()); the archer aims at the mark while it is on screen and in the cone, and shoots straight up otherwise.
## "On screen" = position.y >= 0.
##
## Movement policies:
##   chase     go under the enemy with the largest y (any type, on screen or not), as balance_sim.
##   e1_right  go under the on-screen slime with the largest y that is neither frozen nor freeze-immune;
##             else under the on-screen slime with the largest y; else chase (Revision 3.1).
##   e2_right  first a standing shield that is not burning, on screen, largest y (until it burns); then
##             the e1_right slime rule; then the on-screen iron with the largest y; else chase
##             (Revision 4.5, Q6: slimes before iron).
##   e2_wrong  go under the shield-type enemy (standing or fallen) nearest to the archer and stay with it
##             until it dies, then the next nearest; chase when none is left.
## Element policies (decided on N; no press while N is null):
##   fire      always fire (Space is never pressed).
##   e1_right  N a slime neither frozen nor immune -> ice; N any other slime -> lightning; else fire.
##   e2_right  N a standing shield -> fire; N iron -> lightning; N a slime -> as e1_right; else fire.
##   e2_wrong  N chilled -> fire, otherwise ice (Revision 4.5, Q5: alternation by status).
##   e2_right also, for the Endless bosses (A10 run 8c): Straw Giant -> fire; Iron Colossus -> ice, then
##             lightning while chilled; Slime Mother -> as a slime (ice until frozen or immune, then lightning).
##   ice_build (A10 run 8c, the balance tool only) N neither chilled nor frozen -> ice; otherwise iron or
##             slime -> lightning, anything else -> fire.

const DEAD_ZONE := 8.0

var game: Game
var tree: SceneTree
var move_policy: StringName
var element_policy: StringName
var space_presses := 0
var marks := 0                         # left clicks that marked a new move target (run 8d, Revision 19.14)
var _stay: Scarecrow = null            # e2_wrong's chosen shield


func _init(g: Game, t: SceneTree, move: StringName, element: StringName) -> void:
	game = g
	tree = t
	move_policy = move
	element_policy = element


func step() -> void:
	_move()
	_mark()
	_switch_element()


## A10 run 8d (CHANGE-BRIEF.md Revision 19.14): every policy marks its current move target with the game's own
## mouse mark, through a real left-click InputEventMouseButton at the target's position (converted to window
## coordinates with the root window's final transform), as a player does; it clicks again only when its move
## target changes (or the mark was cleared, e.g. by the marked enemy's death), and right-clicks to clear the mark
## when it has no move target. e2_wrong's move target is the shield it stays under.
func _mark() -> void:
	var target := _move_target()
	var archer := game.archer
	if target == null:
		if archer.marked_target != null:
			_click(Vector2(10, 10), MOUSE_BUTTON_RIGHT)
		return
	if archer.has_live_mark() and archer.marked_target == target:
		return
	_click(target.global_position, MOUSE_BUTTON_LEFT)
	marks += 1


func _click(p: Vector2, button: MouseButton) -> void:
	var at := tree.root.get_final_transform() * (tree.root.get_canvas_transform() * p)
	for pressed in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = button
		ev.pressed = pressed
		ev.position = at
		ev.global_position = at
		Input.parse_input_event(ev)
		Input.flush_buffered_events()


func release() -> void:
	Input.action_release("move_left")
	Input.action_release("move_right")


# ---- movement ----------------------------------------------------------------------------------

func _enemies() -> Array[Scarecrow]:
	var out: Array[Scarecrow] = []
	for e in tree.get_nodes_in_group("enemies"):
		var s := e as Scarecrow
		if s and is_instance_valid(s) and not s.is_dead() and not s.is_queued_for_deletion():
			out.append(s)
	return out


static func _lowest(list: Array[Scarecrow]) -> Scarecrow:
	var best: Scarecrow = null
	for s in list:
		if best == null or s.position.y > best.position.y:
			best = s
	return best


func _chase_target(all: Array[Scarecrow]) -> Scarecrow:
	return _lowest(all)


func _slime_target(all: Array[Scarecrow]) -> Scarecrow:
	var runners: Array[Scarecrow] = []
	var slimes: Array[Scarecrow] = []
	for s in all:
		if s.enemy_type() == &"slime" and s.position.y >= 0.0:
			slimes.append(s)
			if not s.is_frozen() and not s.is_freeze_immune():
				runners.append(s)
	return _lowest(runners) if not runners.is_empty() else _lowest(slimes)


func _move_target() -> Scarecrow:
	var all := _enemies()
	match move_policy:
		&"e1_right":
			var t := _slime_target(all)
			return t if t else _chase_target(all)
		&"e2_right":
			var unlit: Array[Scarecrow] = []
			var irons: Array[Scarecrow] = []
			for s in all:
				if s.position.y < 0.0:
					continue
				if s.enemy_type() == &"shield" and s.is_shield_standing() and not s.is_shield_burning():
					unlit.append(s)
				elif s.enemy_type() == &"iron":
					irons.append(s)
			if not unlit.is_empty():
				return _lowest(unlit)
			var slime := _slime_target(all)
			if slime:
				return slime
			if not irons.is_empty():
				return _lowest(irons)
			return _chase_target(all)
		&"e2_wrong":
			if not (_stay and is_instance_valid(_stay) and all.has(_stay)):
				_stay = null
				var best_d := INF
				for s in all:
					if s.enemy_type() != &"shield":
						continue
					var d := s.position.distance_to(game.archer.position)
					if d < best_d:
						best_d = d
						_stay = s
			return _stay if _stay else _chase_target(all)
	return _chase_target(all)


func _move() -> void:
	release()
	var target := _move_target()
	if target == null:
		return
	var dx := target.position.x - game.archer.position.x
	if dx > DEAD_ZONE:
		Input.action_press("move_right")
	elif dx < -DEAD_ZONE:
		Input.action_press("move_left")


# ---- element -----------------------------------------------------------------------------------

func _slime_element(n: Scarecrow) -> StringName:
	return &"ice" if not n.is_frozen() and not n.is_freeze_immune() else &"lightning"


func _wanted(n: Scarecrow) -> StringName:
	match element_policy:
		&"e1_right":
			return _slime_element(n) if n.enemy_type() == &"slime" else &"fire"
		&"e2_right":
			match n.enemy_type():
				&"shield":
					return &"fire"             # standing: light it; fallen: an ordinary scarecrow
				&"iron":
					return &"lightning"
				&"slime":
					return _slime_element(n)
				# A10 run 8c bosses (Revision 17.8; no boss in the encounters, so the encounter bots are unchanged):
				&"iron_colossus":
					return &"lightning" if n.is_chilled() else &"ice"
				&"slime_mother":
					return _slime_element(n)
			return &"fire"
		&"e2_wrong":
			return &"fire" if n.is_chilled() else &"ice"
		&"ice_build":
			# A10 run 8c (Revision 17.8, for tools/balance_endless.gd): ice on any N neither chilled nor frozen;
			# otherwise fire on straw and shields, lightning on iron and slimes.
			# Revision 18 (Claude): a standing shield gets fire (ice would put its fire out), as in e2_right.
			if n.enemy_type() == &"shield" and n.is_shield_standing():
				return &"fire"
			if not n.is_chilled() and not n.is_frozen():
				return &"ice"
			match n.enemy_type():
				&"iron", &"slime", &"iron_colossus", &"slime_mother":
					return &"lightning"
			return &"fire"
	return &"fire"


## A10 run 8d (CHANGE-BRIEF.md Revision 19.1, plan Q17): the enemy the next arrow is for. The mark the archer
## aims at (aim_target()) if there is one; otherwise the enemy a straight shot from the archer's x meets first
## (archer.column_target()); otherwise the enemy the bot is walking under (its move target). Null with no enemy.
func shot_for() -> Scarecrow:
	var n := game.archer.aim_target()
	if n == null:
		n = game.archer.column_target()
	if n == null:
		n = _move_target()
	return n


func _switch_element() -> void:
	if element_policy == &"fire":
		return
	# Revision 18 (Claude): the element is chosen for the enemy the archer will shoot. Run 8d: see shot_for().
	var n := shot_for()
	if n == null:
		return
	var want := _wanted(n)
	var have: StringName = game.archer.current_element
	var steps := posmod(Tuning.ELEMENTS.find(want) - Tuning.ELEMENTS.find(have), Tuning.ELEMENTS.size())
	for i in steps:
		_space(true)
		_space(false)
		space_presses += 1


func _space(pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_SPACE
	ev.physical_keycode = KEY_SPACE
	ev.pressed = pressed
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
