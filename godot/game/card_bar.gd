extends Control
## A10 run 8b (CHANGE-BRIEF.md Revision 15.2, 15.4): the experience bar across the bottom of the screen. It
## fills with the XP from the last card threshold to the next, and a small badge at its left shows how many
## cards have been taken. It replaces the HUD's "Next card in N" text. Shown only where cards are offered
## (Endless in a run the title started: game.cards_enabled()); hidden in the encounters, in main.tscn on its
## own and in the previews. While an offer is open the bar stays full until a card is taken.
## Reads game.card_xp, next_card_kills, offers_made, card_offer, cards_taken and cards_enabled(), and
## Tuning.card_threshold() (all read-only); writes only its own drawing, its badge's text and the two
## accessibility names. Text a player reads is in a Label (the badge); the bar itself is drawn.

const BG := Color(0.1, 0.11, 0.16, 0.75)
const FILL := Color(1.0, 0.78, 0.3)
const EDGE := Color("2b2b2b")
const BADGE_BG := Color(0.95, 0.66, 0.2)

@export var game_path: NodePath = ^"../.."

@onready var game: Game = get_node(game_path)
@onready var badge: Label = $Badge

## Kills toward the next card, and the kills that span needs (read-only for tests).
var progress_kills := 0
var progress_needed := 1
var _total := 0


func _ready() -> void:
	for card: Dictionary in Tuning.CARDS.values():
		_total += int(card["max"])
	badge.add_theme_font_size_override("font_size",16)
	badge.add_theme_color_override("font_color",Color("fff2ca"))
	badge.add_theme_constant_override("outline_size",1)
	process_mode = Node.PROCESS_MODE_ALWAYS      # the bar shows full while the card offer pauses the tree
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_update()


func _process(_delta: float) -> void:
	_update()


## The fill as a fraction 0..1 (read-only for tests).
func fill() -> float:
	return clampf(float(progress_kills) / float(maxi(progress_needed, 1)), 0.0, 1.0)


func _update() -> void:
	visible = game != null and game.cards_enabled()
	if not visible:
		return
	var n_off := game.offers_made
	# A10 run 8c (Revision 17.8): a boss kill's extra offer used no threshold, so the bar keeps its real progress.
	if not game.card_offer.is_empty() and not game.offer_is_bonus:
		# The offer just reached threshold(offers_made - 1); show that span full until a card is taken.
		var hi := Tuning.card_threshold(n_off - 1)
		var lo := Tuning.card_threshold(n_off - 2) if n_off >= 2 else 0
		progress_needed = hi - lo
		progress_kills = progress_needed
	else:
		var lo := Tuning.card_threshold(n_off - 1) if n_off >= 1 else 0
		progress_needed = game.next_card_kills - lo
		progress_kills = clampi(game.card_xp - lo, 0, progress_needed)    # Revision 22: card progress, not kills
	set("accessibility_name", "Next card: %d of %d XP" % [progress_kills, progress_needed])
	var taken := str(game.cards_taken.size())
	if badge.text != taken:
		badge.text = taken
	badge.set("accessibility_name", "Cards taken: %s" % taken)
	queue_redraw()


const TRIM := preload("res://art/regalia/trim.gd")


func _draw() -> void:
	draw_rect(Rect2(0,0,size.x,size.y),Color("101d31f7"))
	draw_line(Vector2.ZERO,Vector2(size.x,0),Color("b78448"),2)
	draw_line(Vector2(0,2),Vector2(size.x,2),Color("4b4d51"),1)
	var p := Vector2(28,14)
	draw_circle(p,16.4,TRIM.INK,true,-1,true)
	draw_circle(p,14.8,TRIM.GOLD,true,-1,true)
	draw_circle(p,12.7,Color("9e5328"),true,-1,true)
	draw_circle(p+Vector2(0,-.6),11.5,Color("5a382c"),true,-1,true)
	var start := 210.0 if game.cards_taken.size() >= _total else 168.0
	TRIM.gem(self,Vector2(start-14,14.5),5.5,TRIM.GOLD)
	TRIM.meter(self,Rect2(start,10,size.x-start-22,10),fill(),Color("ffbc43"))
	TRIM.gem(self,Vector2(size.x-12,15),4,TRIM.GOLD)
