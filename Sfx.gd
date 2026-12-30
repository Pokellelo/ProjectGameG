extends Node

# Reproductor de sonidos: Sfx.play("Hit"). M silencia el juego

const VOICES = 10
const SOUNDS = {
	"Shoot": preload("res://sndShoot.wav"), "Hit": preload("res://sndHit.wav"),
	"Blast": preload("res://sndBlast.wav"), "Frost": preload("res://sndFrost.wav"),
	"Heal": preload("res://sndHeal.wav"), "Hurt": preload("res://sndHurt.wav"),
	"Block": preload("res://sndBlock.wav"), "Pickup": preload("res://sndPickup.wav"),
	"Level": preload("res://sndLevel.wav"), "Dash": preload("res://sndDash.wav"),
	"Die": preload("res://sndDie.wav"), "Wave": preload("res://sndWave.wav"),
	"Over": preload("res://sndOver.wav"),
}

var voices = []
var next_voice = 0


func _ready():
	pause_mode = PAUSE_MODE_PROCESS
	for _i in range(VOICES):
		var voice = AudioStreamPlayer.new()
		voice.volume_db = -14
		add_child(voice)
		voices.append(voice)


func play(sound):
	var voice = voices[next_voice]
	next_voice = (next_voice + 1) % VOICES
	voice.stream = SOUNDS[sound]
	voice.pitch_scale = rand_range(0.93, 1.07)
	voice.play()


func _unhandled_key_input(event):
	if event.pressed and not event.echo and event.scancode == KEY_M:
		AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))
