extends KinematicBody2D

const Effect = preload("res://Effect.gd")
const Fireball = preload("res://Fireball.tscn")

export var ACCEL = 1400
export var MAX_SPEED = 340.0
export var genebaz_pos = 1
export(Resource) var stats
export(int) var auto_skill = 0 # habilidad que prefiere usar sola
export(bool) var is_melee = false # se acerca a los enemigos para pegar

const FOLLOW_SPACING = 40
const FOLLOW_OFFSET = Vector2(-32, 4)
const FOLLOW_BRAKE = 3.5 # mas bajo = frena antes
const SOFT_PUSH = 400
const AIM_RANGE = 400
const GUARD_RADIUS = 260 # no se aleja del jugador mas que esto para pelear
const AUTO_WAIT = 1.1
const BASE_ATTACK = 10.0 # con 10 de ataque el daño es el de la habilidad
const SKILL_ANIM_SPEED = 1.6
const SKILL_KEYS = ["number_down", "number_up", "number_left", "number_right"]

var velocity = Vector2.ZERO
var path = PoolVector2Array()
var actionsArray = []
var max_stackSkills = 5
var skill_used = false
var recharges = [0.0, 0.0, 0.0, 0.0]
var auto_wait = 1.0

onready var marker = $SelectionMarker
onready var selection = $SelectionArea
onready var softCol = $SoftCollision
onready var spriteAnim = $AnimatedSprite
onready var skills = $Info
onready var timer = $Timer
onready var player = get_tree().get_nodes_in_group("Player")[0]
onready var world = get_tree().get_nodes_in_group("World")[0]


func _ready():
	# Cada genebaz usa su propia fila de colores
	spriteAnim.material.set_shader_param("row", genebaz_pos - 1)


func _physics_process(delta):
	auto_wait -= delta
	for i in range(recharges.size()):
		recharges[i] = max(0, recharges[i] - delta)

	if selection.selected:
		for i in range(SKILL_KEYS.size()):
			if Input.is_action_just_pressed(SKILL_KEYS[i]):
				queue_skill(i)

	# Mientras haya acciones en cola el genebaz ataca y no se mueve
	if actionsArray.size() > 0:
		if timer.is_stopped():
			_play_skill(actionsArray[0])
		return
	if auto_wait <= 0:
		_auto_attack()

	spriteAnim.flip_h = false
	spriteAnim.speed_scale = 1.0
	spriteAnim.play("Anim")
	# Con una orden va y se queda ahi. Sin orden sigue al jugador
	var prey = _melee_target()
	if selection.selected and path.size() > 0:
		move_along_path()
	elif prey:
		_move_to(prey.global_position, delta)
	else:
		recallToPlayer(delta)

	if softCol.is_collidin():
		velocity += softCol.get_push_vector() * delta * SOFT_PUSH
	velocity = move_and_slide(velocity)


# Va directo al final del camino, frenando a medida que se acerca
func move_along_path():
	velocity = ((path[path.size() - 1] - global_position) * 4.0).limit_length(MAX_SPEED * 1.4)


# Vuelve a su lugar en la fila junto al jugador, frenando al llegar
func recallToPlayer(delta):
	var pos = player.global_position + FOLLOW_OFFSET + Vector2(-FOLLOW_SPACING * genebaz_pos, 0)
	_move_to(pos, delta)


func _move_to(pos, delta):
	var target_velocity = ((pos - global_position) * FOLLOW_BRAKE).limit_length(MAX_SPEED)
	velocity = velocity.move_toward(target_velocity, ACCEL * delta)


# El enemigo mas cercano que un genebaz peleador puede ir a buscar
func _melee_target():
	if not is_melee:
		return null
	var enemy = _nearest_enemy(GUARD_RADIUS)
	if enemy and enemy.global_position.distance_to(player.global_position) <= GUARD_RADIUS:
		return enemy
	return null


# Ataca sin ordenes: su habilidad preferida si vale la pena, si no una bola de fuego
func _auto_attack():
	var skill = skills.skills[auto_skill]
	if auto_skill > 0 and recharges[auto_skill] <= 0 and _count_enemies(skill_reach(skill) * 0.85) >= skill.auto_enemies:
		_add_action(auto_skill)
	elif not is_melee and _nearest_enemy(skills.skills[0].reach * 0.85):
		_add_action(0)


func _count_enemies(max_distance):
	var total = 0
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if global_position.distance_to(enemy.global_position) <= max_distance:
			total += 1
	return total


func skill_reach(skill):
	if skill.type == "GenebazDOS":
		return skill.reach * (1.0 + 0.2 * world.team.count("blast"))
	if skill.type == "GenebazTRES":
		return skill.reach * (1.0 + 0.15 * world.team.count("frost"))
	return skill.reach


func skill_damage(skill):
	var damage = skill.attack * stats.attack / BASE_ATTACK * world.team.damage()
	if skill.type == "GenebazDOS":
		damage *= 1.0 + 0.25 * world.team.count("blast")
	return damage


func recharge_left(index):
	return recharges[index]


func _play_skill(skill):
	if spriteAnim.animation != skill.type:
		skill_used = false
		var target = _nearest_enemy(AIM_RANGE)
		spriteAnim.flip_h = target != null and target.global_position.x < global_position.x
		spriteAnim.speed_scale = SKILL_ANIM_SPEED / world.team.haste()
		spriteAnim.play(skill.type)
	elif not skill_used and spriteAnim.frame >= skill.hit_frame:
		skill_used = true
		_use_skill(skill)


func _use_skill(skill):
	if skill.heal > 0:
		player.heal(skill.heal)
		_spawn_effect(skill, player.global_position + Vector2(0, -48))
		world.sfx.play("Heal")
	elif skill.is_projectile:
		_shoot(skill)
	else:
		for enemy in get_tree().get_nodes_in_group("enemies"):
			var gap = global_position.distance_to(enemy.global_position) - 20 * (enemy.data.size - 1)
			if gap <= skill_reach(skill):
				var freeze = skill.freeze_time + (world.team.count("frost") if skill.freeze_time > 0 else 0)
				enemy.take_hit(skill_damage(skill), global_position, freeze)
		_spawn_effect(skill, global_position, skill_reach(skill) / skill.reach)
		world.sfx.play("Frost" if skill.freeze_time > 0 else "Blast")


func _shoot(skill):
	var target = _nearest_enemy(skill.reach)
	var aim = Vector2.LEFT if spriteAnim.flip_h else Vector2.RIGHT
	if target:
		aim = global_position.direction_to(target.get_center())
	var amount = 1 + world.team.count("twin")
	for i in range(amount):
		var fireball = Fireball.instance()
		fireball.damage = skill_damage(skill)
		fireball.distance_left = skill.reach * 1.2
		fireball.target = target
		fireball.direction = aim.rotated((i - (amount - 1) / 2.0) * 0.7)
		player.get_parent().add_child(fireball)
		fireball.global_position = global_position
	world.sfx.play("Shoot")


func _spawn_effect(skill, pos, size = 1.0):
	var effect = Effect.new()
	player.get_parent().add_child(effect)
	effect.setup(skill.effect, skill.effect_frames, pos)
	effect.scale *= size


func _nearest_enemy(max_distance):
	var nearest = null
	for enemy in get_tree().get_nodes_in_group("enemies"):
		var distance = global_position.distance_to(enemy.global_position)
		if distance <= max_distance:
			max_distance = distance
			nearest = enemy
	return nearest


func queue_skill(index):
	if selection.selected and actionsArray.size() < max_stackSkills and recharges[index] <= 0:
		_add_action(index)


func _add_action(index):
	actionsArray.append(skills.skills[index])
	recharges[index] = skills.skills[index].recharge * world.team.haste()
	auto_wait = AUTO_WAIT * world.team.haste()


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
		timer.start(actionsArray[0].cooldown * world.team.haste())
	spriteAnim.play("Wait")


func _on_Timer_timeout():
	timer.stop()
	actionsArray.remove(0)
