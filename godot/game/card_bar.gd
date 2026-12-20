extends Control
## A10 run 8b (CHANGE-BRIEF.md Revision 15.2, 15.4): the experience bar across the bottom of the screen. It
## fills with the kills from the last card threshold to the next, and a small badge at its left shows how many
## cards have been taken. It replaces the HUD's "Next card in N" text. Shown only where cards are offered
## (Endless in a run the title started: game.cards_enabled()); hidden in the encounters, in main.tscn on its
## own and in the previews. While an offer is open the bar stays full until a card is taken.
## Reads game.kills, next_card_kills, offers_made, card_offer, cards_taken and cards_enabled(), and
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


func _ready() -> void:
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
	set("accessibility_name", "Next card: %d of %d kills" % [progress_kills, progress_needed])
	var taken := str(game.cards_taken.size())
	if badge.text != taken:
		badge.text = taken
	badge.set("accessibility_name", "Cards taken: %s" % taken)
	queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, BG, true)
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * fill(), size.y)), FILL, true)
	draw_rect(r, EDGE, false, 2.0)
	var c := badge.position + badge.size * 0.5
	draw_circle(c, 15.0, BADGE_BG, true)
	draw_circle(c, 15.0, EDGE, false, 2.0, true)
