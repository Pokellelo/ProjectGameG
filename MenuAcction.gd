extends Control

# Botones de habilidades del genebaz seleccionado

onready var world = get_tree().get_nodes_in_group("World")[0]
onready var buttons = [$Button, $Button2, $Button3, $Button4]
var waits = []


func _ready():
	for i in range(buttons.size()):
		_add_label(buttons[i], Vector2(0, 31), str(i + 1))
		waits.append(_add_label(buttons[i], Vector2(0, 12), ""))


func _add_label(button, pos, text):
	var label = Label.new()
	label.text = text
	label.align = Label.ALIGN_CENTER
	label.rect_position = pos
	label.rect_size = Vector2(44, 14)
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_color_override("font_color_shadow", Color("222034"))
	button.add_child(label)
	return label


func _physics_process(_delta):
	var character = world.get_selected_character()
	visible = character != null
	if not character:
		return
	for i in range(buttons.size()):
		var left = character.recharge_left(i)
		waits[i].text = str(ceil(left)) if left > 0 else ""
		buttons[i].self_modulate = Color(0.4, 0.4, 0.45) if left > 0 else Color.white
