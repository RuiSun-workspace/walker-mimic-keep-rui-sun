class_name AudioOutput
extends RefCounted
## A10 audio cleanup (after Revision 26; Codex's review of f79da8f): the one output policy of the audio layer
## (Main/Sfx, App/Audio). A headless run has no physical audio device, so by default nothing calls
## AudioStreamPlayer.play() there; every event is still routed, every stream still loaded, and `played` still records
## each id, so the game and every test see the same simulation. A run with a display plays as usual.
## The audio integration test (test_sfx) opts into real playback on the dummy mixer with force_real_playback(true)
## before it builds any scene. Static state only (no autoload); nothing else writes it.

static var _forced := false
static var _forced_value := false


## Whether the audio layer starts players now.
static func plays() -> bool:
	if _forced:
		return _forced_value
	return DisplayServer.get_name() != "headless"


## Explicit opt-in (or opt-out) for the rest of this process.
static func force_real_playback(on: bool = true) -> void:
	_forced = true
	_forced_value = on
