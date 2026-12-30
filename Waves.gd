extends Node

# Oleadas: cada una trae mas melones, y cada 5 aparece un jefe

signal wave_started(wave, is_boss)
signal wave_cleared(wave)

export var REST_TIME = 4.0
export var SPAWN_TIME = 0.7
export var BOSS_EVERY = 5

# Desde que oleada aparece cada tipo, y que tan seguido
const KINDS = {
	"normal": {"from": 1, "weight": 6},
	"runner": {"from": 2, "weight": 3},
	"spitter": {"from": 3, "weight": 2},
	"tank": {"from": 4, "weight": 2},
}

var wave = 0
var queue = []
var wait = 2.5
var resting = true

onready var world = get_parent()


func _physics_process(delta):
	wait -= delta
	if resting:
		if wait <= 0:
			start_wave(wave + 1)
		return

	var alive = get_tree().get_nodes_in_group("enemies").size()
	if queue.size() > 0:
		if wait <= 0 and alive < max_alive():
			wait = SPAWN_TIME
			if world.spawnEnemy(world.spawn_min_distance, world.spawn_max_distance, queue[0]):
				queue.pop_front()
	elif alive == 0:
		resting = true
		wait = REST_TIME
		emit_signal("wave_cleared", wave)


func start_wave(number):
	wave = number
	resting = false
	wait = 0.0
	queue = []
	var is_boss = wave % BOSS_EVERY == 0
	if is_boss:
		queue.append("boss")
	for _i in range(4 + wave if is_boss else 4 + wave * 2):
		queue.append(random_kind())
	emit_signal("wave_started", wave, is_boss)


func max_alive():
	return int(min(5 + wave, 18))


func random_kind():
	var total = 0
	for kind in KINDS:
		if wave >= KINDS[kind].from:
			total += KINDS[kind].weight
	var pick = randi() % total
	for kind in KINDS:
		if wave >= KINDS[kind].from:
			pick -= KINDS[kind].weight
			if pick < 0:
				return kind


func enemies_left():
	return queue.size() + get_tree().get_nodes_in_group("enemies").size()
