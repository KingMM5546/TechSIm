extends Node

# Cuts from the creator's original Felt & wood mechanical Foley study.
const SOUNDS := {
	"drawer":preload("res://audio/drawer.wav"),
	"select":preload("res://audio/select.wav"),
	"seated":preload("res://audio/seated.wav"),
	"paid":preload("res://audio/paid.wav"),
	"error":preload("res://audio/error.wav")
}
var players := {}
var muted := false:
	set(value):
		muted = value
		if muted:
			for player in players.values():
				player.stop()

func _ready():
	for cue in SOUNDS:
		var stream:AudioStreamWAV = SOUNDS[cue]
		var voice := AudioStreamPlayer.new()
		voice.stream = stream
		voice.volume_db = -6 if cue == "paid" or cue == "seated" else -10
		if cue == "error":
			voice.pitch_scale = 0.64
		add_child(voice)
		players[cue] = voice

func play(cue:String):
	if not muted and players.has(cue):
		players[cue].play()
