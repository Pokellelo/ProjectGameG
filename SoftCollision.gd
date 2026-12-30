extends Area2D


func is_collidin():
	return get_overlapping_areas().size() > 0


func get_push_vector():
	var areas = get_overlapping_areas()
	if areas.empty():
		return Vector2.ZERO
	return areas[0].global_position.direction_to(global_position)
