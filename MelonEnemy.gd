extends KinematicBody2D

const EnemySeed = preload("res://EnemySeed.gd")
const Effect = preload("res://Effect.gd")
const Puff = preload("res://hitSpark.png")

# row = fila de color en melonPalettes.png, weight = cuanto resiste los empujones
const KINDS = {
	"normal": {"row": 0, "health": 30, "speed": 105, "size": 1.0, "bite": 1, "xp": 1, "weight": 1.0},
	"runner": {"row": 1, "health": 14, "speed": 185, "size": 0.75, "bite": 1, "xp": 1, "weight": 0.8},
	"tank": {"row": 2, "health": 90, "speed": 62, "size": 1.5, "bite": 2, "xp": 3, "weight": 3.0},
	"spitter": {"row": 3, "health": 22, "speed": 85, "size": 0.95, "bite": 1, "xp": 2, "weight": 1.0},
	"boss": {"row": 4, "health": 420, "speed": 72, "size": 3.0, "bite": 2, "xp": 15, "weight": 12.0},
}

export var WANDER_SPEED = 35
export var SIGHT = 900
export var BITE_COOLDOWN = 1.0

const BITE_FRAME = 2
const KNOCKBACK = 260
const KNOCKBACK_FRICTION = 900
const ICE_COLOR = Color(0.55, 0.85, 1.4)
const SPIT_RANGE = 270
const SPIT_KEEP_AWAY = 170
const CHARGE_SPEED = 430
const HEALTH_PER_WAVE = 0.1
const LOST_TIME = 2.5 # fuera de la pantalla
const BLOCKED_TIME = 9.0 # a la vista pero sin poder llegar

var kind = "normal"
var data = KINDS["normal"]
var max_health = 30.0
var health = 30.0
var is_dead = false
var knockback = Vector2.ZERO
var frozen_time = 0.0
var hurt_time = 0.0
var bite_wait = 0.0
var has_bitten = false
var wander_direction = Vector2.ZERO
var wander_time = 0.0
var side_time = 0.0
var side_angle = 1.2
var lost_time = 0.0 # cuanto lleva sin acercarse al jugador
var best_distance = INF

# Solo el jefe
var special_wait = 3.0
var next_is_charge = false
var windup_time = 0.0
var charge_time = 0.0
var charge_direction = Vector2.ZERO

onready var spriteAnim = $AnimatedSprite
onready var player = get_tree().get_nodes_in_group("Player")[0]
onready var world = get_tree().get_nodes_in_group("World")[0]


# Llamar antes de agregarlo a la escena
func setup(new_kind, wave):
	kind = new_kind
	data = KINDS[kind]
	max_health = data.health * (1.0 + HEALTH_PER_WAVE * (wave - 1))
	health = max_health
	scale = Vector2.ONE * data.size


func _ready():
	spriteAnim.material.set_shader_param("row", data.row)
	spriteAnim.play("idle")


func _physics_process(delta):
	if is_dead:
		return

	knockback = knockback.move_toward(Vector2.ZERO, KNOCKBACK_FRICTION * delta)
	bite_wait -= delta
	hurt_time -= delta
	frozen_time -= delta
	_check_lost(delta)

	var velocity = Vector2.ZERO
	if frozen_time > 0:
		spriteAnim.stop()
	elif windup_time > 0 or charge_time > 0:
		velocity = _charge(delta)
	elif hurt_time > 0 and data.weight <= 1:
		spriteAnim.play("hurt")
	elif spriteAnim.animation == "bite" and spriteAnim.playing:
		_try_bite()
	else:
		velocity = _choose_velocity(delta)

	_update_color()
	move_and_slide(velocity + knockback)


# Si no logra acercarse (un lago en el medio, o el jugador se fue) esta perdido
func _check_lost(delta):
	var distance = _distance()
	if distance < best_distance - 8 or frozen_time > 0:
		best_distance = min(distance, best_distance)
		lost_time = 0.0
	else:
		lost_time += delta


func is_lost():
	var gap = (global_position - player.global_position).abs()
	if gap.x > 510 or gap.y > 330:
		return lost_time > LOST_TIME
	return lost_time > BLOCKED_TIME and _distance() > SPIT_RANGE + 10


# Se entierra y sale en otro lado
func reappear(pos):
	var puff = Effect.new()
	get_parent().add_child(puff)
	puff.setup(Puff, 4, get_center())
	global_position = pos
	lost_time = 0.0
	best_distance = INF


func _distance():
	return global_position.distance_to(player.global_position)


func bite_reach():
	return 28 + 20 * data.size


func _choose_velocity(delta):
	var distance = _distance()
	if distance > SIGHT:
		return _wander(delta)
	if kind == "boss" and _boss_special(delta, distance):
		return Vector2.ZERO

	var reach = SPIT_RANGE if kind == "spitter" else bite_reach()
	if distance <= reach and bite_wait <= 0:
		has_bitten = false
		spriteAnim.play("bite")
		return Vector2.ZERO
	if kind == "spitter" and distance < SPIT_KEEP_AWAY:
		return _walk(-1, delta)
	if distance <= reach:
		spriteAnim.play("idle")
		return Vector2.ZERO
	return _walk(1, delta)


# Camina hacia el jugador (1) o se aleja (-1), rodeando el agua si se traba
func _walk(sense, delta):
	spriteAnim.play("walk")
	var direction = global_position.direction_to(player.global_position) * sense
	side_time -= delta
	if side_time <= 0 and is_on_wall():
		side_time = rand_range(0.6, 1.4)
		side_angle = 1.5 if randf() < 0.5 else -1.5
	if side_time > 0:
		direction = direction.rotated(side_angle)
	return direction * data.speed * world.groundSpeed(global_position)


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
	if kind == "spitter":
		bite_wait = BITE_COOLDOWN * 2.2
		_spit(get_center().direction_to(player.get_center()))
	else:
		bite_wait = BITE_COOLDOWN
		if _distance() <= bite_reach() + 10:
			player.take_hit(data.bite, global_position)


func _spit(direction):
	var spat = EnemySeed.new()
	spat.direction = direction
	spat.position = get_center() + direction * 14 * data.size
	get_parent().add_child(spat)


# ---- jefe: alterna una rueda de semillas y una embestida avisada

func _boss_special(delta, distance):
	special_wait -= delta
	if special_wait > 0 or distance > 520:
		return false
	special_wait = 3.6
	if next_is_charge:
		windup_time = 0.8
	else:
		for i in range(14):
			_spit(Vector2.RIGHT.rotated(TAU * i / 14.0 + randf() * 0.1))
		world.sfx.play("Shoot")
	next_is_charge = not next_is_charge
	return true


func _charge(delta):
	if windup_time > 0:
		windup_time -= delta
		spriteAnim.play("idle")
		if windup_time <= 0:
			charge_time = 0.9
			charge_direction = global_position.direction_to(player.global_position)
			world.shake(5)
		return Vector2.ZERO
	charge_time -= delta
	spriteAnim.play("walk")
	if _distance() <= bite_reach() - 14:
		player.take_hit(data.bite, global_position)
	return charge_direction * CHARGE_SPEED


func _update_color():
	if hurt_time > 0.15:
		spriteAnim.modulate = Color(3, 3, 3)
	elif frozen_time > 0:
		spriteAnim.modulate = ICE_COLOR
	elif windup_time > 0 and int(windup_time * 12) % 2 == 0:
		spriteAnim.modulate = Color(2, 1.6, 0.8)
	else:
		spriteAnim.modulate = Color.white


func get_center():
	return global_position + Vector2(0, -20) * data.size


func take_hit(damage, from, freeze_time = 0.0):
	if is_dead:
		return
	health -= damage
	hurt_time = 0.25
	if kind == "boss":
		freeze_time *= 0.35
	frozen_time = max(frozen_time, freeze_time)
	knockback = from.direction_to(global_position) * KNOCKBACK / data.weight
	world.showText(round(damage), Color("ffffff"), get_center() + Vector2(0, -26) * data.size)
	update()
	if health <= 0:
		_die()
	else:
		world.sfx.play("Hit")


func _die():
	is_dead = true
	remove_from_group("enemies")
	collision_layer = 0
	collision_mask = 0
	spriteAnim.modulate = Color.white
	spriteAnim.play("die")
	world.onEnemyDied(self)


# Barra de vida, solo si esta lastimado (la del jefe esta en el HUD)
func _draw():
	if is_dead or health >= max_health or kind == "boss":
		return
	draw_rect(Rect2(-18, -66, 36, 8), Color("222034"))
	draw_rect(Rect2(-16, -64, 32 * health / max_health, 4), Color("d9455f"))


func _on_AnimatedSprite_animation_finished():
	if spriteAnim.animation == "die":
		queue_free()
	elif spriteAnim.animation == "bite":
		spriteAnim.play("idle")
