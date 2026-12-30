extends Panel

onready var world = get_tree().get_nodes_in_group("World")[0]
onready var Sprites = [$Sprite, $Sprite2, $Sprite3, $Sprite4, $Sprite5]


func _physics_process(_delta):
	var character = world.get_selected_character()
	if not character:
		return

	for i in range(Sprites.size()):
		var has_action = i < character.actionsArray.size()
		Sprites[i].visible = has_action
		if has_action:
			Sprites[i].texture = character.actionsArray[i].icon
