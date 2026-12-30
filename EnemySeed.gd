extends Sprite

# Semilla que escupen los melones. Se puede esquivar con el dash

const Seed = preload("res://enemySeed.png")
const SPEED = 185
const HIT_SIZE = Vector2(18, 36) # mitad del cuerpo del jugador

var direction = Vector2.RIGHT
var damage = 1
var life = 3.0

onready var player = get_tree().get_nodes_in_group("Player")[0]


func _ready():
	texture = Seed
	scale = Vector2(2, 2)
	z_index = 1


func _physics_process(delta):
	position += direction * SPEED * delta
	life -= delta
	if life <= 0:
		queue_free()
		return

	var gap = (global_position - player.get_center()).abs()
	if gap.x < HIT_SIZE.x and gap.y < HIT_SIZE.y and player.can_be_hit():
		player.take_hit(damage, global_position)
		queue_free()
