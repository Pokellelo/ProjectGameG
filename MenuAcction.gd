extends Control

onready var world = get_tree().current_scene


func _physics_process(_delta):
	visible = world.get_selected_character() != null
