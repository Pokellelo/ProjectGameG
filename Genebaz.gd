extends KinematicBody2D

const Effect = preload("res://Effect.gd")
const Fireball = preload("res://Fireball.tscn")

export var ACCEL = 400
export var MAX_SPEED = 250.0
export var genebaz_pos = 1

const FOLLOW_SPACING = 40
const FOLLOW_OFFSET = Vector2(-32, 4)
const FOLLOW_BRAKE = 2.0 # mas bajo = frena antes
const SOFT_PUSH = 400
const AIM_RANGE = 400
const SKILL_KEYS = ["number_down", "number_up", "number_left", "number_right"]

var velocity = Vector2.ZERO
var path = PoolVector2Array()
var actionsArray = []
var max_stackSkills = 5
var skill_used = false

onready var marker = $SelectionMarker
onready var selection = $SelectionArea
onready var softCol = $SoftCollision
onready var spriteAnim = $AnimatedSprite
onready var skills = $Info
onready var timer = $Timer
onready var player = get_tree().get_nodes_in_group("Player")[0]


func _ready():
	# Cada genebaz usa su propia fila de colores
	spriteAnim.material.set_shader_param("row", genebaz_pos - 1)


func _physics_process(delta):
	if selection.selected:
		for i in range(SKILL_KEYS.size()):
			if Input.is_action_just_pressed(SKILL_KEYS[i]):
				queue_skill(i)

	# Mientras haya acciones en cola el genebaz ataca y no se mueve
	if actionsArray.size() > 0:
		if timer.is_stopped():
			_play_skill(actionsArray[0])
		return

	spriteAnim.flip_h = false
	spriteAnim.play("Anim")
	if selection.selected:
		move_along_path()
	else:
		recallToPlayer(delta)

	if softCol.is_collidin():
		velocity += softCol.get_push_vector() * delta * SOFT_PUSH
	velocity = move_and_slide(velocity)


# Va directo al final del camino, frenando a medida que se acerca
func move_along_path():
	if path.size() > 0:
		velocity = path[path.size() - 1] - global_position
	else:
		velocity = Vector2.ZERO


# Vuelve a su lugar en la fila junto al jugador, frenando al llegar
func recallToPlayer(delta):
	var pos = player.global_position + FOLLOW_OFFSET + Vector2(-FOLLOW_SPACING * genebaz_pos, 0)
	var target_velocity = ((pos - global_position) * FOLLOW_BRAKE).limit_length(MAX_SPEED)
	velocity = velocity.move_toward(target_velocity, ACCEL * delta)


func _play_skill(skill):
	if spriteAnim.animation != skill.type:
		skill_used = false
		var target = _nearest_enemy(AIM_RANGE)
		spriteAnim.flip_h = target != null and target.global_position.x < global_position.x
		spriteAnim.play(skill.type)
	elif not skill_used and spriteAnim.frame >= skill.hit_frame:
		skill_used = true
		_use_skill(skill)


func _use_skill(skill):
	if skill.heal > 0:
		player.heal(skill.heal)
		_spawn_effect(skill, player.global_position + Vector2(0, -48))
	elif skill.is_projectile:
		_shoot(skill)
	else:
		for enemy in get_tree().get_nodes_in_group("enemies"):
			if global_position.distance_to(enemy.global_position) <= skill.reach:
				enemy.take_hit(skill.attack, global_position, skill.freeze_time)
		_spawn_effect(skill, global_position)


func _shoot(skill):
	var fireball = Fireball.instance()
	fireball.damage = skill.attack
	fireball.distance_left = skill.reach
	fireball.target = _nearest_enemy(skill.reach)
	fireball.direction = Vector2.LEFT if spriteAnim.flip_h else Vector2.RIGHT
	player.get_parent().add_child(fireball)
	fireball.global_position = global_position


func _spawn_effect(skill, pos):
	var effect = Effect.new()
	player.get_parent().add_child(effect)
	effect.setup(skill.effect, skill.effect_frames, pos)


func _nearest_enemy(max_distance):
	var nearest = null
	for enemy in get_tree().get_nodes_in_group("enemies"):
		var distance = global_position.distance_to(enemy.global_position)
		if distance <= max_distance:
			max_distance = distance
			nearest = enemy
	return nearest


func queue_skill(index):
	if selection.selected and actionsArray.size() < max_stackSkills:
		actionsArray.append(skills.skills[index])


func _on_SelectionArea_selection_toggle(is_selected):
	marker.visible = is_selected
	if not is_selected:
		path = PoolVector2Array()


func _on_Button_pressed():
	queue_skill(0)


func _on_Button2_pressed():
	queue_skill(1)


func _on_AnimatedSprite_animation_finished():
	if spriteAnim.animation == "Anim":
		return
	# Al terminar un ataque espera su cooldown antes del siguiente
	if spriteAnim.animation != "Wait":
		timer.start(actionsArray[0].cooldown)
	spriteAnim.play("Wait")


func _on_Timer_timeout():
	timer.stop()
	actionsArray.remove(0)
