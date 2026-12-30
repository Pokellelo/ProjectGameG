extends Sprite

# Semilla (experiencia) o corazon que suelta un melon. Vuela hacia el jugador si esta cerca

const SeedTexture = preload("res://pickupSeed.png")
const HeartTexture = preload("res://heartFull.png")
const MAGNET_RANGE = 90.0
const GRAB_RANGE = 22.0

var is_heart = false
var value = 1
var speed = 0.0
var attracted = false

onready var player = get_tree().get_nodes_in_group("Player")[0]
onready var world = get_tree().get_nodes_in_group("World")[0]


func setup(heart, amount, pos):
	is_heart = heart
	value = amount
	texture = HeartTexture if heart else SeedTexture
	scale = Vector2(2, 2) * (1.0 if amount < 5 else 1.6)
	position = pos
	add_to_group("pickups")


func _physics_process(delta):
	var target = player.global_position + Vector2(0, -30)
	var distance = global_position.distance_to(target)
	if is_heart and player.health >= player.max_health:
		attracted = false
		speed = 0.0
		return
	if distance <= MAGNET_RANGE * world.team.magnet():
		attracted = true
	if attracted:
		speed += 1100 * delta
		global_position = global_position.move_toward(target, speed * delta)
	if distance <= GRAB_RANGE:
		_grab()


func _grab():
	if is_heart:
		player.heal(value)
		world.sfx.play("Heal")
	else:
		world.sfx.play("Pickup")
		world.team.add_xp(value)
	queue_free()
