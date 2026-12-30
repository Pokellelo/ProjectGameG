extends Node2D

# Numero o palabra que sube y desaparece

const LIFE = 0.6

var time = 0.0
var label = Label.new()


func setup(text, color, pos):
	label.text = str(text)
	label.align = Label.ALIGN_CENTER
	label.rect_size = Vector2(80, 14)
	label.rect_position = Vector2(-40, -14)
	label.add_color_override("font_color", color)
	label.add_color_override("font_color_shadow", Color("222034"))
	add_child(label)
	global_position = pos + Vector2(rand_range(-8, 8), 0)
	z_index = 3


func _process(delta):
	time += delta
	position.y -= 40 * delta
	modulate.a = clamp((LIFE - time) * 4, 0, 1)
	if time >= LIFE:
		queue_free()
