extends Node

# Progreso de la partida: experiencia, nivel y mejoras elegidas

signal xp_changed(xp, needed, level)
signal level_up

const GUARD_RANGE = 170.0
const UPGRADES = {
	"power": {"title": "Sharp claws", "text": "Pets deal 20% more damage", "icon": preload("res://UpPower.png"), "max": 8},
	"haste": {"title": "Quick paws", "text": "Pets act and recharge 13% faster", "icon": preload("res://UpHaste.png"), "max": 5},
	"twin": {"title": "Twin fire", "text": "One more fireball per shot", "icon": preload("res://UpTwin.png"), "max": 3},
	"blast": {"title": "Big blast", "text": "Blast: +20% area, +25% damage", "icon": preload("res://IconAttack1.png"), "max": 4},
	"frost": {"title": "Deep freeze", "text": "Frost: +15% area, freezes 1s longer", "icon": preload("res://IconAttack3.png"), "max": 4},
	"heart": {"title": "Big heart", "text": "+1 max heart, heals 2", "icon": preload("res://UpHeart.png"), "max": 5},
	"boots": {"title": "Light boots", "text": "You move 8% faster", "icon": preload("res://UpBoots.png"), "max": 4},
	"dash": {"title": "Second wind", "text": "Dash recharges 20% faster", "icon": preload("res://UpDash.png"), "max": 4},
	"magnet": {"title": "Magnet", "text": "Pick up seeds from 50% further", "icon": preload("res://UpMagnet.png"), "max": 3},
	"guard": {"title": "Bodyguards", "text": "+2 defense: nearby pets block more hits", "icon": preload("res://UpGuard.png"), "max": 4},
	"charm": {"title": "Lucky charm", "text": "+2 charm: melons drop more hearts", "icon": preload("res://UpCharm.png"), "max": 4},
}

var xp = 0
var level = 1
var pending = 0 # subidas de nivel sin elegir mejora
var levels = {}

onready var player = get_tree().get_nodes_in_group("Player")[0]


func count(id):
	return levels.get(id, 0)


func needed_xp():
	return 2 + level * 3


func add_xp(amount):
	xp += amount
	var leveled = false
	while xp >= needed_xp():
		xp -= needed_xp()
		level += 1
		pending += 1
		leveled = true
	emit_signal("xp_changed", xp, needed_xp(), level)
	if leveled:
		emit_signal("level_up")


# Tres mejoras distintas al azar que todavia no llegaron al maximo
func pick_options():
	var options = []
	for id in UPGRADES:
		if count(id) < UPGRADES[id].max:
			options.append(id)
	options.shuffle()
	return options.slice(0, 2)


func choose(id):
	levels[id] = count(id) + 1
	pending -= 1
	if id == "heart":
		player.max_health += 1
		player.heal(2)


# ---- valores que usan las mascotas y el jugador

func damage():
	return 1.0 + 0.2 * count("power")


func haste():
	return pow(0.87, count("haste"))


func move_speed():
	return 1.0 + 0.08 * count("boots")


func dash_recharge():
	return pow(0.8, count("dash"))


func magnet():
	return 1.0 + 0.5 * count("magnet")


# Solo protegen las mascotas que estan cerca del jugador
func guard_chance():
	var defense = 0.0
	for pet in get_tree().get_nodes_in_group("pets"):
		if pet.global_position.distance_to(player.global_position) <= GUARD_RANGE:
			defense += pet.stats.defense + 2 * count("guard")
	return min(0.6, defense * 0.02)


func heart_chance():
	var charm = 0.0
	for pet in get_tree().get_nodes_in_group("pets"):
		charm += pet.stats.charm + 2 * count("charm")
	return charm * 0.005
