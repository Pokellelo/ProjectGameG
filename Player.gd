extends KinematicBody2D

signal health_changed(health, max_health)
signal died

const Ghost = preload("res://Ghost.gd")

export var ACCEL = 2600
export var MAX_SPEED = 270
export var FRICTION = 2200
export var DASH_SPEED = 780
export var DASH_TIME = 0.17
export var DASH_RECHARGE = 1.3
export var max_health = 5

const INVULNERABLE_TIME = 1.0
const KNOCKBACK = 320

var velocity = Vector2.ZERO
var health = 0
var invulnerable_time = 0.0
var facing = "down"
var look = Vector2.DOWN
var dash_time = 0.0
var dash_wait = 0.0

onready var spriteAnim = $AnimatedSprite
onready var world = get_tree().get_nodes_in_group("World")[0]


func _ready():
	health = max_health


func _physics_process(delta):
	dash_wait -= delta
	if dash_time > 0:
		_dash(delta)
	else:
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
		look = input_vector
		var speed = MAX_SPEED * world.team.move_speed() * world.groundSpeed(global_position)
		velocity = velocity.move_toward(input_vector * speed, ACCEL * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, FRICTION * delta)

	_animate(input_vector)
	velocity = move_and_slide(velocity)

	if Input.is_action_just_pressed("dash") and dash_wait <= 0:
		dash_time = DASH_TIME
		dash_wait = dash_recharge_time()
		world.sfx.play("Dash")


# Impulso corto en el que nada lo puede golpear
func _dash(delta):
	dash_time -= delta
	velocity = look * DASH_SPEED
	velocity = move_and_slide(velocity)
	var ghost = Ghost.new()
	get_parent().add_child(ghost)
	ghost.setup(spriteAnim)
	if dash_time <= 0:
		velocity = velocity.limit_length(MAX_SPEED)


func dash_recharge_time():
	return DASH_RECHARGE * world.team.dash_recharge()


func _animate(input_vector):
	if input_vector.x != 0:
		facing = "side"
		spriteAnim.flip_h = input_vector.x < 0
	elif input_vector.y != 0:
		facing = "down" if input_vector.y > 0 else "up"
		spriteAnim.flip_h = false
	spriteAnim.play(("walk_" if input_vector != Vector2.ZERO else "idle_") + facing)


func get_center():
	return global_position + Vector2(0, -30)


func can_be_hit():
	return invulnerable_time <= 0 and dash_time <= 0 and health > 0


func take_hit(damage, from):
	if not can_be_hit():
		return
	velocity = from.direction_to(global_position) * KNOCKBACK

	# Las mascotas cercanas pueden parar el golpe
	if randf() < world.team.guard_chance():
		invulnerable_time = INVULNERABLE_TIME * 0.5
		world.sfx.play("Block")
		world.showText("Block!", Color("9fdcf0"), global_position + Vector2(0, -100))
		return

	invulnerable_time = INVULNERABLE_TIME
	world.sfx.play("Hurt")
	world.shake(7)
	set_health(health - damage)
	if health <= 0:
		emit_signal("died")


func heal(amount):
	world.showText("+%d" % amount, Color("99e550"), global_position + Vector2(0, -100))
	set_health(health + amount)


func set_health(value):
	health = int(clamp(value, 0, max_health))
	emit_signal("health_changed", health, max_health)
