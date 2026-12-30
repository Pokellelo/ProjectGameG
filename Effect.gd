extends Sprite

# Animacion corta que se borra sola al terminar

const FPS = 14.0

var time = 0.0


func setup(sheet, frames, pos):
	texture = sheet
	hframes = frames
	global_position = pos
	scale = Vector2(2, 2)
	z_index = 1


func _process(delta):
	time += delta
	var next_frame = int(time * FPS)
	if next_frame >= hframes:
		queue_free()
	else:
		frame = next_frame
