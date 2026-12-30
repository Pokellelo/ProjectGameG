extends KinematicBody2D

signal health_changed(health, max_health)
signal died

export var ACCEL = 600
export var MAX_SPEED = 500
export var FRICTION = 500
export var max_health = 5

const INVULNERABLE_TIME = 1.0
const KNOCKBACK = 220

var velocity = Vector2.ZERO
var health = 0
var invulnerable_time = 0.0
var facing = "down"

onready var spriteAnim = $AnimatedSprite


func _ready():
	health = max_health


func _physics_process(delta):
	move_state(delta)

	# Parpadea mientras no puede recibir daño
	invulnerable_time -= delta
	spriteAnim.visible = invulnerable_time <= 0 or int(invulnerable_time * 12) % 2 == 0


func move_state(delta):
	var input_vector = Vector2.ZERO
	input_vector.x = Input.get_action_strength("key_right") - Input.get_action_strength("key_left")
	input_vector.y = Input.get_action_strength("key_down") - Input.get_action_strength("key_up")
	input_vector = input_vector.normalized()

	if input_vector != Vector2.ZERO:
		velocity = velocity.move_toward(input_vector * MAX_SPEED, ACCEL * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, FRICTION * delta)

	_animate(input_vector)
	velocity = move_and_slide(velocity)


func _animate(input_vector):
	if input_vector.x != 0:
		facing = "side"
		spriteAnim.flip_h = input_vector.x < 0
	elif input_vector.y != 0:
		facing = "down" if input_vector.y > 0 else "up"
		spriteAnim.flip_h = false
	spriteAnim.play(("walk_" if input_vector != Vector2.ZERO else "idle_") + facing)


func take_hit(damage, from):
	if invulnerable_time > 0:
		return
	invulnerable_time = INVULNERABLE_TIME
	velocity = from.direction_to(global_position) * KNOCKBACK
	set_health(health - damage)
	if health <= 0:
		emit_signal("died")


func heal(amount):
	set_health(health + amount)


func set_health(value):
	health = int(clamp(value, 0, max_health))
	emit_signal("health_changed", health, max_health)


func respawn(pos):
	global_position = pos
	velocity = Vector2.ZERO
	invulnerable_time = INVULNERABLE_TIME * 2
	set_health(max_health)
