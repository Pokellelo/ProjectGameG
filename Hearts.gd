extends Control

onready var full = $Full
onready var empty = $Empty


func set_health(health, max_health):
	var heart_width = full.texture.get_width()
	full.visible = health > 0
	full.rect_size.x = heart_width * health
	empty.rect_size.x = heart_width * max_health
