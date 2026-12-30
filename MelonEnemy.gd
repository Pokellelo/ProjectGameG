extends KinematicBody2D

export var max_health = 30.0
export var WANDER_SPEED = 35
export var CHASE_SPEED = 110
export var SIGHT = 280
export var BITE_REACH = 46
export var BITE_DAMAGE = 1
export var BITE_COOLDOWN = 1.0

const BITE_FRAME = 2
const KNOCKBACK = 260
const KNOCKBACK_FRICTION = 900
const ICE_COLOR = Color(0.55, 0.85, 1.4)

var health = 0.0
var is_dead = false
var knockback = Vector2.ZERO
var frozen_time = 0.0
var hurt_time = 0.0
var bite_wait = 0.0
var has_bitten = false
var wander_direction = Vector2.ZERO
var wander_time = 0.0

onready var spriteAnim = $AnimatedSprite
onready var player = get_tree().get_nodes_in_group("Player")[0]


func _ready():
	health = max_health
	spriteAnim.play("idle")


func _physics_process(delta):
	if is_dead:
		return

	knockback = knockback.move_toward(Vector2.ZERO, KNOCKBACK_FRICTION * delta)
	bite_wait -= delta
	hurt_time -= delta
	frozen_time -= delta

	var velocity = Vector2.ZERO
	if frozen_time > 0:
		spriteAnim.stop()
	elif hurt_time > 0:
		spriteAnim.play("hurt")
	elif spriteAnim.animation == "bite" and spriteAnim.playing:
		_try_bite()
	else:
		velocity = _choose_velocity(delta)

	_update_color()
	move_and_slide(velocity + knockback)


# Persigue al jugador si lo ve, si no pasea
func _choose_velocity(delta):
	var distance = global_position.distance_to(player.global_position)
	if distance > SIGHT:
		return _wander(delta)

	if distance <= BITE_REACH:
		if bite_wait <= 0:
			has_bitten = false
			spriteAnim.play("bite")
		else:
			spriteAnim.play("idle")
		return Vector2.ZERO

	spriteAnim.play("walk")
	return global_position.direction_to(player.global_position) * CHASE_SPEED


func _wander(delta):
	wander_time -= delta
	if wander_time <= 0:
		wander_time = rand_range(1.0, 2.5)
		wander_direction = Vector2.ZERO
		if randf() < 0.6:
			wander_direction = Vector2.RIGHT.rotated(randf() * TAU)
	spriteAnim.play("walk" if wander_direction != Vector2.ZERO else "idle")
	return wander_direction * WANDER_SPEED


# La mordida hace daño en un solo frame, asi se puede esquivar
func _try_bite():
	if has_bitten or spriteAnim.frame < BITE_FRAME:
		return
	has_bitten = true
	bite_wait = BITE_COOLDOWN
	if global_position.distance_to(player.global_position) <= BITE_REACH + 10:
		player.take_hit(BITE_DAMAGE, global_position)


func _update_color():
	if hurt_time > 0.15:
		spriteAnim.modulate = Color(3, 3, 3)
	elif frozen_time > 0:
		spriteAnim.modulate = ICE_COLOR
	else:
		spriteAnim.modulate = Color.white


func get_center():
	return global_position + Vector2(0, -20)


func take_hit(damage, from, freeze_time = 0.0):
	if is_dead:
		return
	health -= damage
	hurt_time = 0.25
	frozen_time = max(frozen_time, freeze_time)
	knockback = from.direction_to(global_position) * KNOCKBACK
	update()
	if health <= 0:
		_die()


func _die():
	is_dead = true
	remove_from_group("enemies")
	collision_layer = 0
	collision_mask = 0
	spriteAnim.modulate = Color.white
	spriteAnim.play("die")


# Barra de vida, solo si esta lastimado
func _draw():
	if is_dead or health >= max_health:
		return
	draw_rect(Rect2(-18, -66, 36, 8), Color("222034"))
	draw_rect(Rect2(-16, -64, 32 * health / max_health, 4), Color("d9455f"))


func _on_AnimatedSprite_animation_finished():
	if spriteAnim.animation == "die":
		queue_free()
	elif spriteAnim.animation == "bite":
		spriteAnim.play("idle")
