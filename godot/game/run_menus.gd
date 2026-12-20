extends CanvasLayer
## A10 run 6 (CHANGE-BRIEF.md §2.7, §2.6, Revision 7): the pause menu, the end-of-run buttons and the
## level-up card screen of a run the title started. Main instances it only when menus_enabled
## (Revision 7.1), so main.tscn alone has none of this.
##
## Writes nothing of the run itself: it calls Main's public methods (reset(), take_card(), quit_to_title(),
## request_settings()) and HUD.set_paused(), the only writer of get_tree().paused.
##
## Input routing, so one key press does one thing:
## - every screen here grabs focus when it opens, and focus never leaves it (menu_util.chain);
## - a focused Button acts on Space/Enter (ui_accept) in the GUI pass, but in Godot 4.7.2 it does not
##   mark the event handled (measured, run 6: the same Enter press also restarted the run through Main's
##   "restart" before the end screen's Title button could press). So while one of these screens is open,
##   _unhandled_input below marks every ui_accept event handled. It runs after the GUI pass and before
##   HUD, the archer and Main (this node is Main's last child, and _unhandled_input goes in reverse tree
##   order). The archer also gets no input at all while the tree is paused (pause menu, card screen) or
##   after the run ended (World disabled);
## - hiding a screen drops focus, so during play nothing is focused and Space reaches the archer;
## - on a newly opened card screen every key is swallowed for CARD_INPUT_GUARD s (Revision 7.3).
## A10 run 8b (Revision 15.2): the cards first fly out of Mimi's mouth to their row for CARD_FLY_TIME s,
## growing from small with an ease-out; every key is swallowed during the fly-in too, and the 0.5 s guard
## starts only when it ends. The fly-in scales $Cards/Row (a plain Control child, so no container resets it)
## about Mimi's mouth, so each card moves from the mouth to its slot as it grows. Counted in _process, which
## runs while the tree is paused.

const MenuUtil := preload("res://front/menu_util.gd")

@onready var game: Game = get_parent() as Game
@onready var hud = game.get_node("HUD")             # untyped: hud.gd has no class_name
@onready var pause_box: Control = $Pause
@onready var resume_btn: Button = $Pause/Resume
@onready var restart_btn: Button = $Pause/Restart
@onready var settings_btn: Button = $Pause/Settings
@onready var quit_btn: Button = $Pause/QuitToTitle
@onready var end_box: Control = $End
@onready var retry_btn: Button = $End/Retry
@onready var title_btn: Button = $End/Title
@onready var cards_box: Control = $Cards
@onready var card_buttons: Array[Button] = [$Cards/Row/Card0, $Cards/Row/Card1, $Cards/Row/Card2]

## Seconds of the card-screen input guard still left (counted in _process, which runs while paused).
var card_guard_left := 0.0
## A10 run 8b: seconds of the cards' fly-in still left; the guard starts when it reaches 0.
var card_fly_left := 0.0
@onready var cards_row: Control = $Cards/Row
## Revision 23: the cards taken so far, beside the pause menu (Endless), and the run summary under the end buttons.
var owned_label: Label
var summary_label: Label
## Revision 24: the card list sits in a 575 x 423 scroll area (it can be long late in a run).
var owned_scroll: ScrollContainer
const KeepUI := preload("res://front/keep_ui.gd")
var shade: ColorRect
var paused_panel: Panel
var result_panel: Panel
var result_title: Label
var details_panel: Panel
var blessing_note: Label
const Offer := preload("res://art/regalia/offer.gd")
const CardFrame := preload("res://art/regalia/card_frame.gd")
var _stage: Offer


func _style_menus() -> void:
	shade = ColorRect.new()
	shade.size = Tuning.VIEW
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.color = Color("060e22bc")
	add_child(shade)
	move_child(shade,0)
	paused_panel = KeepUI.plate(shade,Rect2(0,106,366,508))
	KeepUI.caption(paused_panel,Rect2(0,37,366,60),"Paused",42,KeepUI.GOLD)
	KeepUI.caption(paused_panel,Rect2(0,105,366,32),"Esc / P   to resume",18,KeepUI.SOFT)
	details_panel = KeepUI.plate(shade,Rect2(511,72,637,576))
	blessing_note = KeepUI.caption(details_panel,Rect2(24,16,589,72),"",18,KeepUI.GOLD)
	blessing_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	KeepUI.caption(details_panel,Rect2(20,528,597,32),"Page Up / Page Down    Scroll cards",16,KeepUI.SOFT)
	owned_label.add_theme_constant_override("outline_size",0)
	owned_label.add_theme_font_size_override("font_size",17)
	owned_label.add_theme_constant_override("line_spacing",3)
	result_panel = KeepUI.plate(shade,Rect2(291,132,698,456))
	result_title = KeepUI.caption(result_panel,Rect2(16,46,666,66),"Run complete",38,KeepUI.GOLD)
	KeepUI.caption(result_panel,Rect2(0,386,698,34),"R   to play again",18,KeepUI.SOFT)
	KeepUI.place(summary_label,312,274,656,50)
	summary_label.add_theme_constant_override("outline_size",0)
	summary_label.add_theme_font_size_override("font_size",20)
	KeepUI.place(end_box,503,356,274,124)
	for b in [resume_btn,restart_btn,settings_btn,quit_btn,retry_btn,title_btn]:
		KeepUI.button(b,b == resume_btn or b == retry_btn)
		b.custom_minimum_size = Vector2(274,52)
	$Cards/Dim.color = Color("08162de8")
	_stage=Offer.new()
	cards_box.add_child(_stage)
	cards_box.move_child(_stage,1)
	KeepUI.place($Cards/CardTitle,240,32,800,62)
	$Cards/CardTitle.add_theme_constant_override("outline_size",0)
	$Cards/CardTitle.add_theme_color_override("font_color",KeepUI.GOLD)
	$Cards/CardTitle.add_theme_font_size_override("font_size",42)
	KeepUI.place(cards_row,70,118,1140,446)
	cards_row.add_theme_constant_override("separation",24)
	for b in card_buttons:
		KeepUI.button(b,false,true)
		b.custom_minimum_size = Vector2(364,446)
		var frame := CardFrame.new()
		frame.name = "Inlay"
		b.add_child(frame)
		b.move_child(frame,0)
		frame.size = b.custom_minimum_size
		b.focus_entered.connect(frame.queue_redraw)
		b.focus_exited.connect(frame.queue_redraw)
		for state in ["normal","hover","pressed","hover_pressed"]:
			var over: bool = state!="normal"
			var gold := Color("bd8649") if over else Color("597897")
			var skin := KeepUI.style(Color("29476a") if over else Color("1a304e"),gold,17,2)
			skin.border_width_bottom=5
			skin.shadow_color=Color("02091990")
			skin.shadow_size=10
			skin.shadow_offset=Vector2(0,7)
			b.add_theme_stylebox_override(state,skin)
		KeepUI.place(b.get_node("Icon"),150,34,64,64)
		var heading := b.get_node("Name") as Label
		KeepUI.place(heading,10,117,344,37)
		heading.add_theme_color_override("font_color",KeepUI.GOLD)
		heading.add_theme_font_size_override("font_size",24)
		var body := b.get_node("Text") as Label
		KeepUI.place(body,22,184,320,126)
		body.add_theme_font_size_override("font_size",18)
		body.add_theme_constant_override("line_spacing",1)
		var current := KeepUI.caption(b,Rect2(19,294,326,130),"Current level",16,KeepUI.SOFT)
		current.name = "Current"
		current.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		current.add_theme_constant_override("line_spacing",1)
		current.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		var s := KeepUI.style(Color("172946"),Color("385273"),12,1)
		s.content_margin_left = 9
		s.content_margin_right = 9
		current.add_theme_stylebox_override("normal",s)
	KeepUI.caption(cards_box,Rect2(98,626,442,40),"A / D   or   Left / Right     Choose",19,KeepUI.SOFT)
	KeepUI.caption(cards_box,Rect2(740,626,442,40),"Enter / Space     Take card",19,KeepUI.SOFT)


func _refresh_panels() -> void:
	shade.visible = pause_box.visible or end_box.visible
	paused_panel.visible = pause_box.visible
	result_panel.visible = end_box.visible
	details_panel.visible = owned_scroll.visible
	if pause_box.visible:
		paused_panel.position.x = 114 if owned_scroll.visible else 457
		KeepUI.place(pause_box,paused_panel.position.x+46,295,274,266)
	if owned_scroll.visible:
		owned_scroll.scroll_vertical = 0
		# Revision 31: Mimi's Blessing is removed; the note states the boss card and the 2-XP enemies.
		blessing_note.text = "Each boss kill grants an extra card.\nWooden shields and iron each grant 2 XP."
		blessing_note.accessibility_name = blessing_note.text
	if end_box.visible:
		result_title.text = hud.banner.text.get_slice("\n",0)
		result_title.accessibility_name = result_title.text



func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	MenuUtil.name_it(pause_box, "Pause menu")
	MenuUtil.name_it(resume_btn, "Resume")
	MenuUtil.name_it(restart_btn, "Restart the run")
	MenuUtil.name_it(settings_btn, "Settings")
	MenuUtil.name_it(quit_btn, "Quit to title")
	MenuUtil.name_it(end_box, "End of run menu")
	MenuUtil.name_it(retry_btn, "Retry")
	MenuUtil.name_it(title_btn, "Back to the title")
	MenuUtil.name_it(cards_box, "Level-up cards")
	MenuUtil.name_it($Cards/Dim, "Card screen backdrop")
	MenuUtil.name_it($Cards/CardTitle, "Choose a card")
	MenuUtil.chain([resume_btn, restart_btn, settings_btn, quit_btn], true)
	MenuUtil.chain([retry_btn, title_btn], true)
	resume_btn.pressed.connect(func() -> void: hud.set_paused(false))
	restart_btn.pressed.connect(func() -> void:
		game.reset()                                  # never reaches _end(): records nothing (§7)
		hud.set_paused(false))
	settings_btn.pressed.connect(func() -> void: game.request_settings(settings_btn))
	quit_btn.pressed.connect(func() -> void:
		game.quit_to_title()                          # freezes the run first: records nothing (§7)
		hud.set_paused(false))
	retry_btn.pressed.connect(func() -> void: game.reset())
	title_btn.pressed.connect(func() -> void: game.quit_to_title())
	for i in card_buttons.size():
		card_buttons[i].pressed.connect(_on_card_pressed.bind(i))
	owned_scroll = ScrollContainer.new()
	owned_scroll.name = "OwnedCardsScroll"
	owned_scroll.position = Vector2(544, 170)
	owned_scroll.size = Vector2(575, 423)
	owned_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	owned_scroll.visible = false
	add_child(owned_scroll)
	owned_label = _info_label("OwnedCards", Vector2.ZERO, Vector2(550, 0))
	remove_child(owned_label)
	owned_scroll.add_child(owned_label)
	owned_label.custom_minimum_size = Vector2(550, 0)
	owned_label.visible = true
	summary_label = _info_label("RunSummary", Vector2(340, 500), Vector2(600, 30))
	summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_menus()
	KeepUI.install(self)
	game.state_changed.connect(func(_s: Game.State) -> void: _refresh())
	game.card_offered.connect(_on_card_offered)
	hud.paused_changed.connect(func(_p: bool) -> void: _refresh())
	_refresh()


## Which screen is open follows the run: paused and playing with no offer = pause menu; run over = end
## buttons; an offer = card screen. Each opens with its first button focused.
func _refresh() -> void:
	var playing := game.state == Game.State.PLAYING
	var offer := not game.card_offer.is_empty()
	_show(pause_box, playing and get_tree().paused and not offer, resume_btn)
	_show(end_box, not playing, retry_btn)
	_show(cards_box, playing and offer, card_buttons[0])
	owned_scroll.visible = pause_box.visible and game.cards_enabled()
	if owned_scroll.visible:
		owned_label.text = owned_text(game)
		MenuUtil.name_it(owned_label, owned_label.text)
	summary_label.visible = end_box.visible
	if summary_label.visible:
		summary_label.text = summary_text(game)
		MenuUtil.name_it(summary_label, summary_label.text)
	_refresh_panels()


func _info_label(n: String, at: Vector2, sz: Vector2) -> Label:
	var l := Label.new()
	l.name = n
	l.position = at
	l.size = sz
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_color", Color(1, 1, 1))
	l.add_theme_color_override("font_outline_color", Color("2b2b2b"))
	l.add_theme_constant_override("outline_size", 5)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.visible = false
	add_child(l)
	return l


## Revision 23: "Cards taken" and one line per card with its level and current effect.
static func owned_text(g: Game) -> String:
	var lines: Array[String] = ["Cards taken (%d)" % g.cards_taken.size()]
	for id: StringName in Tuning.CARDS:
		var lv := g.card_level(id)
		if lv > 0:
			lines.append("%s Lv %d: %s" % [Tuning.CARDS[id]["name"], lv, card_text(id, lv)])
	if lines.size() == 1:
		lines.append("none yet")
	return "\n".join(lines)


## Revision 23: the run's numbers for the end screen.
static func summary_text(g: Game) -> String:
	var m := int(g.elapsed) / 60
	var sec := int(g.elapsed) % 60
	var parts: Array[String] = ["Survived %d:%02d" % [m, sec], "Kills %d" % g.kills]
	if g.cards_enabled():
		parts.append("Cards %d" % g.cards_taken.size())
		parts.append("Bosses killed %d" % g.bosses_killed)
	return "     ".join(parts)


func _show(box: Control, want: bool, first: Control) -> void:
	if want and not box.visible:
		box.show()
		MenuUtil.focus_later(first)
	elif not want and box.visible:
		MenuUtil.close(box)


## The screen that is open now: &"pause", &"end", &"cards" or &"" (tests and the audit read this).
func screen() -> StringName:
	if cards_box.visible:
		return &"cards"
	if pause_box.visible:
		return &"pause"
	if end_box.visible:
		return &"end"
	return &""


# ---- card screen -------------------------------------------------------------------------------------

func _on_card_offered() -> void:
	var shown: Array = []
	for i in card_buttons.size():
		var b := card_buttons[i]
		b.visible = i < game.card_offer.size()
		if not b.visible:
			continue
		var id: StringName = game.card_offer[i]
		var lv := game.card_level(id) + 1                # A10 run 8: the level this card would become
		var title := card_title(id, lv)
		(b.get_node("Inlay") as CardFrame).dress(id,lv)
		var line := card_text(id, lv)
		(b.get_node("Icon") as Control).set("card_id", id)
		(b.get_node("Name") as Label).text = title
		# Revision 23: an upgrade also shows what the card does now (the accessible names keep the new line only).
		var body := b.get_node("Text") as Label
		body.text = line
		var current := b.get_node("Current") as Label
		current.text = "NEW CARD" if lv == 1 else "Now   /   Lv %d\n%s" % [lv - 1,card_text(id, lv - 1)]
		current.accessibility_name = current.text
		current.position.y = 355 if lv == 1 else 294
		current.size.y = 54 if lv == 1 else 131
		MenuUtil.name_it(b, "%s, level %d: %s" % [Tuning.CARDS[id]["name"], lv, line])
		MenuUtil.name_it(b.get_node("Icon") as Control, "%s icon" % Tuning.CARDS[id]["name"])
		MenuUtil.name_it(b.get_node("Name") as Label, "%s, level %d" % [Tuning.CARDS[id]["name"], lv])
		MenuUtil.name_it(b.get_node("Text") as Label, line)
		shown.append(b)
	MenuUtil.chain(shown, false)
	# A10 run 8b (Revision 15.2): the fly-in first; the guard starts when it ends (_process).
	card_guard_left = 0.0
	card_fly_left = Tuning.CARD_FLY_TIME
	_stage.mouth = _mouth()
	_stage.flight = 0.0
	cards_row.pivot_offset = _mouth() - cards_row.position
	cards_row.scale = Vector2.ONE * Tuning.CARD_FLY_START_SCALE
	hud.set_paused(true)                              # emits paused_changed -> _refresh opens the cards


## Where the cards leave Mimi's mouth (Keep's mouth_position(); Keep and this layer share screen pixels).
func _mouth() -> Vector2:
	var keep := game.get_node_or_null("Keep")
	if keep != null and keep.has_method(&"mouth_position"):
		return keep.mouth_position()
	return Vector2(640, 690)


## A10 run 8b: true while card input is ignored (the fly-in, then the guard). Read-only.
func card_input_blocked() -> bool:
	return card_fly_left > 0.0 or card_guard_left > 0.0


## A10 run 8: the card's on-screen name with the level it would become ("Pierce  Lv 2").
static func card_title(id: StringName, lv: int) -> String:
	return "%s  Lv %d" % [Tuning.CARDS[id]["name"], lv]


## What that level does (Tuning.CARDS text for level lv).
static func card_text(id: StringName, lv: int) -> String:
	return Tuning.CARDS[id]["text"][lv - 1]


func _process(delta: float) -> void:
	if card_fly_left > 0.0:
		card_fly_left = maxf(card_fly_left - delta, 0.0)
		var u := 1.0 - card_fly_left / Tuning.CARD_FLY_TIME
		_stage.flight=u
		var ease_out := 1.0 - pow(1.0 - u, 3.0)
		var s := Tuning.CARD_FLY_START_SCALE + (1.0 - Tuning.CARD_FLY_START_SCALE) * ease_out
		cards_row.scale = Vector2.ONE if card_fly_left == 0.0 else Vector2(s, s)
		if card_fly_left == 0.0:
			card_guard_left = Tuning.CARD_INPUT_GUARD     # Revision 15.2: the guard starts after the fly-in
		return
	if card_guard_left > 0.0:
		card_guard_left = maxf(card_guard_left - delta, 0.0)


func _input(event: InputEvent) -> void:
	if not cards_box.visible:
		return
	if card_input_blocked():
		if event is InputEventKey:
			get_viewport().set_input_as_handled()    # Revision 7.3: nothing reaches a card yet
		return
	# A/D as well as ←/→ move along the card row (§2.6); handled here, once, for both key sets.
	var step := 0
	if event.is_action_pressed("move_left") or event.is_action_pressed("ui_left"):
		step = -1
	elif event.is_action_pressed("move_right") or event.is_action_pressed("ui_right"):
		step = 1
	if step != 0:
		var shown := card_buttons.filter(func(b: Button) -> bool: return b.visible)
		var i := shown.find(get_viewport().gui_get_focus_owner())
		(shown[(maxi(i, 0) + step + shown.size()) % shown.size()] as Button).grab_focus()
		get_viewport().set_input_as_handled()


## After the focused button has acted: Space/Enter stop here while a screen of this node is open, so they
## never also switch the element or restart the run (§2.1, §10.5 #1). R still restarts on the end screen.
func _unhandled_input(event: InputEvent) -> void:
	if owned_scroll.visible and event is InputEventKey and event.pressed:
		if event.keycode == KEY_PAGEUP or event.keycode == KEY_PAGEDOWN:
			owned_scroll.scroll_vertical += 360 if event.keycode == KEY_PAGEDOWN else -360
			get_viewport().set_input_as_handled()
			return
	if screen() != &"" and event.is_action("ui_accept"):
		get_viewport().set_input_as_handled()


func _on_card_pressed(i: int) -> void:
	if card_input_blocked() or i >= game.card_offer.size():
		return
	game.take_card(game.card_offer[i])
	hud.set_paused(false)                             # emits paused_changed -> _refresh closes the cards
