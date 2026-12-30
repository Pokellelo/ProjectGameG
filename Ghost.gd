extends Sprite

# Silueta que deja el jugador al esquivar

const LIFE = 0.25

var time = 0.0


func setup(animated_sprite):
	texture = animated_sprite.frames.get_frame(animated_sprite.animation, animated_sprite.frame)
	flip_h = animated_sprite.flip_h
	centered = false
	global_transform = animated_sprite.global_transform
	z_index = -1


func _process(delta):
	time += delta
	modulate = Color(0.5, 0.8, 1.5, 0.6 * (1 - time / LIFE))
	if time >= LIFE:
		queue_free()
