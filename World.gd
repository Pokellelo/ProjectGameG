extends Node

const MelonEnemy = preload("res://MelonEnemy.tscn")

enum TILES {DIRT, GRASS, WATER, GRASS2}

const neightboorhood = [Vector2(1, 0), Vector2(1, 1), Vector2(0, 1), Vector2(-1, 0),
						Vector2(-1, -1), Vector2(0, -1), Vector2(1, -1), Vector2(-1, 1)]

# Mar alrededor de la isla, para que nunca se vea el borde del mapa
const SEA_MARGIN = 18
const SAFE_RADIUS = 5

# Decoraciones por tipo de suelo (columnas de decor.png)
const DECOR = {
	TILES.GRASS: [0, 1, 2, 3, 4, 5, 6, 6, 7, 7],
	TILES.GRASS2: [0, 1, 2],
	TILES.DIRT: [3, 4, 4],
}

#Los tiles son cuadrados
export(int) var generation_height
export(int) var generation_width
export(float) var decor_chance = 0.08

export(int) var max_enemies = 6
export(float) var spawn_time = 2.5
export(float) var spawn_min_distance = 580.0 # fuera de la pantalla
export(float) var spawn_max_distance = 850.0
export(float) var despawn_distance = 1300.0

var number_rnd = RandomNumberGenerator.new()
var indexSelected = 0 # 0 = ningun genebaz seleccionado
var spawn_wait = 0.0

onready var tileLoad = $WorldNavigation/TileMap
onready var decor = $Decor
onready var line = $YSort2/Line2D
onready var player = $YSort2/Player
onready var hearts = $CanvasLayer/Hearts
onready var start_position = player.global_position
onready var sel_charac = [null, $YSort2/YSort/Genebaz, $YSort2/YSort/Genebaz2, $YSort2/YSort/Genebaz3]


func _ready():
	number_rnd.randomize()
	randomize()
	generateWorld()

	player.connect("health_changed", hearts, "set_health")
	player.connect("died", self, "_on_Player_died")
	hearts.set_health(player.health, player.max_health)

	for _i in range(max_enemies):
		spawnEnemy(300.0, spawn_max_distance)


func _physics_process(delta):
	if Input.is_action_just_pressed("key_q"):
		rotateSelectedCharacter(1)
	if Input.is_action_just_pressed("key_e"):
		rotateSelectedCharacter(-1)

	# La seleccion tambien puede cambiar con un click
	for i in range(1, sel_charac.size()):
		if sel_charac[i].selection.selected:
			indexSelected = i

	updateLine()
	updateSpawns(delta)


func _unhandled_input(event):
	if not event is InputEventMouseButton:
		return
	if event.button_index != BUTTON_LEFT or not event.pressed:
		return

	var character = get_selected_character()
	if character:
		var target = get_viewport().canvas_transform.affine_inverse().xform(event.position)
		character.path = PoolVector2Array([target])


# Devuelve el genebaz seleccionado, o null si no hay ninguno
func get_selected_character():
	var character = sel_charac[indexSelected]
	if character and character.selection.selected:
		return character
	return null


# direction: 1 = siguiente, -1 = anterior
func rotateSelectedCharacter(direction):
	var previous = sel_charac[indexSelected]
	indexSelected = wrapi(indexSelected + direction, 0, sel_charac.size())
	if indexSelected > 0:
		sel_charac[indexSelected].selection.selected = true
	else:
		previous.selection.selected = false


# Linea hasta el destino, se borra al llegar
func updateLine():
	var character = get_selected_character()
	line.points = PoolVector2Array()
	if character and character.path.size() > 0:
		var target = character.path[character.path.size() - 1]
		if character.global_position.distance_to(target) > 12:
			line.points = PoolVector2Array([character.global_position, target])


# ---------------------------------------------------------------- Enemigos

func updateSpawns(delta):
	var enemies = get_tree().get_nodes_in_group("enemies")
	for enemy in enemies:
		if enemy.global_position.distance_to(player.global_position) > despawn_distance:
			enemy.queue_free()

	spawn_wait -= delta
	if spawn_wait <= 0:
		spawn_wait = spawn_time
		if enemies.size() < max_enemies:
			spawnEnemy(spawn_min_distance, spawn_max_distance)


# Aparece en un punto al azar alrededor del jugador, nunca en el agua
func spawnEnemy(min_distance, max_distance):
	for _try in range(30):
		var offset = Vector2(number_rnd.randf_range(min_distance, max_distance), 0)
		var pos = player.global_position + offset.rotated(number_rnd.randf() * TAU)
		if canSpawnAt(pos):
			var enemy = MelonEnemy.instance()
			enemy.position = pos
			$YSort2.add_child(enemy)
			return


func canSpawnAt(pos):
	var cell = tileLoad.world_to_map(pos)
	if cell.x < 0 or cell.y < 0 or cell.x >= generation_width or cell.y >= generation_height:
		return false
	return tileLoad.get_cellv(cell) != TILES.WATER


func _on_Player_died():
	for enemy in get_tree().get_nodes_in_group("enemies"):
		enemy.queue_free()
	player.respawn(start_position)


# ---------------------------------------------------------------- Mundo

# Biomas por regiones: agua, tierra y pasto alto repartidos sobre una isla de pasto
func generateWorld():
	var height = createNoise(20)
	var ground = createNoise(14)
	var start_cell = tileLoad.world_to_map(start_position)

	for x in range(-SEA_MARGIN, generation_width + SEA_MARGIN):
		for y in range(-SEA_MARGIN, generation_height + SEA_MARGIN):
			tileLoad.set_cell(x, y, chooseTile(x, y, height, ground, start_cell))

	# Limpia los restos sueltos y las puntas finas
	for _i in range(2):
		smoothTiles(TILES.GRASS, 3)

	#El bitmask solo debe actualizarse al final de la creación del mundo
	var margin = Vector2(SEA_MARGIN, SEA_MARGIN)
	tileLoad.update_bitmask_region(-margin, Vector2(generation_width, generation_height) + margin)
	placeDecor()


func createNoise(period):
	var noise = OpenSimplexNoise.new()
	noise.seed = number_rnd.randi()
	noise.octaves = 3
	noise.period = period
	return noise


func chooseTile(x, y, height, ground, start_cell):
	var h = height.get_noise_2d(x, y)
	var to_edge = min(min(x, y), min(generation_width - 1 - x, generation_height - 1 - y))
	if to_edge < 3 + h * 5 or to_edge < 1:
		return TILES.WATER
	if Vector2(x, y).distance_to(start_cell) < SAFE_RADIUS:
		return TILES.GRASS
	if h < -0.27:
		return TILES.WATER

	var g = ground.get_noise_2d(x, y)
	if g > 0.2:
		return TILES.GRASS2
	if g < -0.24:
		return TILES.DIRT
	return TILES.GRASS


func placeDecor():
	for x in range(generation_width):
		for y in range(generation_height):
			var tile = tileLoad.get_cell(x, y)
			if DECOR.has(tile) and number_rnd.randf() < decor_chance:
				var options = DECOR[tile]
				var column = options[number_rnd.randi() % options.size()]
				decor.set_cell(x, y, 0, false, false, false, Vector2(column, 0))


func smoothTiles(default, adiacentes):
	for x in range(generation_width):
		for y in range(generation_height):
			checkCell(x, y, default, adiacentes)


# Cambia la celda a "default" si tiene menos de "adiacentes" vecinos iguales
func checkCell(x, y, default, adiacentes):
	var cell = tileLoad.get_cell(x, y)
	var countNei = 0
	for neigh in neightboorhood:
		if tileLoad.get_cell(x + neigh.x, y + neigh.y) == cell:
			countNei += 1

	if countNei < adiacentes:
		tileLoad.set_cell(x, y, default)
