extends Area2D

signal selection_toggle(selection)

export var exclusive = true
export var selection_accion = "left_mouse"

var selected = false setget set_selected


func _ready():
	add_to_group("selectable")


func set_selected(selection):
	if selection:
		_make_exclusive()
		add_to_group("selected")
	elif is_in_group("selected"):
		remove_from_group("selected")

	selected = selection
	emit_signal("selection_toggle", selected)


func _make_exclusive():
	if exclusive:
		get_tree().call_group("selected", "set_selected", false)


func _input_event(_viewport, event, _shape_idx):
	if event.is_action_pressed(selection_accion) and _is_closest_to_mouse():
		set_selected(not selected)

# Si varios genebaz se superponen, el click es solo para el mas cercano
func _is_closest_to_mouse():
	var mouse = get_global_mouse_position()
	var distance = global_position.distance_squared_to(mouse)
	for area in get_tree().get_nodes_in_group("selectable"):
		if area != self and area.global_position.distance_squared_to(mouse) < distance:
			return false
	return true
