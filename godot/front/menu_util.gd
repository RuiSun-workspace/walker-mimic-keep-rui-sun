extends RefCounted
## A10 run 6 (CHANGE-BRIEF.md §2.7): helpers shared by every menu screen (title, enemy card, settings, and
## game/run_menus.gd). Preloaded, no class_name. Keyboard only: focus moves only between the controls of
## one screen, in a fixed order that wraps, so ↑/↓ (or ←/→ on the card row) can never reach a control of
## another screen.


## Links `controls` in order. vertical: ↓/↑ (and Tab) go to the next/previous, ←/→ stay put (a slider
## handles ←/→ itself before its neighbours are looked at). Horizontal: →/← go next/previous, ↑/↓ stay.
static func chain(controls: Array, vertical: bool) -> void:
	var n := controls.size()
	for i in n:
		var c: Control = controls[i]
		var nxt: NodePath = c.get_path_to(controls[(i + 1) % n])
		var prv: NodePath = c.get_path_to(controls[(i - 1 + n) % n])
		var me: NodePath = c.get_path_to(c)
		if vertical:
			c.focus_neighbor_bottom = nxt
			c.focus_neighbor_top = prv
			c.focus_neighbor_left = me
			c.focus_neighbor_right = me
		else:
			c.focus_neighbor_right = nxt
			c.focus_neighbor_left = prv
			c.focus_neighbor_top = me
			c.focus_neighbor_bottom = me
		c.focus_next = nxt
		c.focus_previous = prv


## Grabs focus a frame later (as §2.7 asks: grab_focus.call_deferred()), but only if the control is still
## shown by then, so a screen opened and closed in one frame never leaves focus on a hidden control.
static func focus_later(c: Control) -> void:
	(func() -> void:
		if is_instance_valid(c) and c.is_inside_tree() and c.is_visible_in_tree():
			c.grab_focus()).call_deferred()


## Hides a screen root and drops focus if it was inside it (hiding already releases it; this makes sure).
static func close(root: Control) -> void:
	var owner_now := root.get_viewport().gui_get_focus_owner() if root.is_inside_tree() else null
	root.hide()
	if owner_now != null and (owner_now == root or root.is_ancestor_of(owner_now)):
		root.get_viewport().gui_release_focus()


## Sets an accessible name (Control.accessibility_name, present in 4.7.2: test_element_input prints it).
static func name_it(c: Control, text: String) -> void:
	c.set("accessibility_name", text)
