extends Area2D

const Effect = preload("res://Effect.gd")
const HitSpark = preload("res://hitSpark.png")
const SPEED = 420
const FPS = 12.0

var damage = 0.0
var distance_left = 0.0
var direction = Vector2.RIGHT
var target = null
var time = 0.0

onready var sprite = $Sprite


func _physics_process(delta):
	if is_instance_valid(target) and target.is_in_group("enemies"):
		# Dobla cada vez mas fuerte, asi hace una curva pero nunca orbita
		var wanted = global_position.direction_to(target.get_center())
		direction = direction.linear_interpolate(wanted, min(1, (5 + time * 25) * delta)).normalized()
	rotation = direction.angle()
	position += direction * SPEED * delta

	time += delta
	sprite.frame = int(time * FPS) % sprite.hframes

	distance_left -= SPEED * delta
	if distance_left <= 0:
		queue_free()


func _on_Fireball_body_entered(body):
	if is_queued_for_deletion() or not body.is_in_group("enemies"):
		return
	body.take_hit(damage, global_position)
	var spark = Effect.new()
	get_parent().add_child(spark)
	spark.setup(HitSpark, 4, global_position)
	queue_free()
