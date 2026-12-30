extends Control

# Oleada, experiencia, avisos, eleccion de mejoras, pausa y fin de partida

const HINT_TIME = 14.0

var options = []
var banner_time = 0.0
var hint_time = HINT_TIME
var boss = null
var is_over = false

onready var world = get_tree().get_nodes_in_group("World")[0]
onready var cards = [$LevelUp/Card1, $LevelUp/Card2, $LevelUp/Card3]


func _ready():
	for i in range(cards.size()):
		cards[i].connect("pressed", self, "_choose", [i])
	$GameOver/Again.connect("pressed", self, "_restart")


func setup():
	world.team.connect("xp_changed", self, "_on_xp_changed")
	world.team.connect("level_up", self, "_show_level_up")
	world.waves.connect("wave_started", self, "_on_wave_started")
	world.waves.connect("wave_cleared", self, "_on_wave_cleared")
	_on_xp_changed(0, world.team.needed_xp(), 1)


func _process(delta):
	banner_time -= delta
	$Banner.modulate.a = clamp(banner_time * 2, 0, 1)
	if not get_tree().paused:
		hint_time -= delta
	$Hint.modulate.a = clamp(hint_time, 0, 1)

	var waves = world.waves
	$Wave.text = "Wave %d" % max(1, waves.wave)
	$Left.text = "" if waves.resting else "%d melons left" % waves.enemies_left()
	$Kills.text = "%d kills" % world.kills

	var player = world.player
	var charged = 1.0 - clamp(player.dash_wait / player.dash_recharge_time(), 0, 1)
	$Dash.value = charged
	$Dash.modulate = Color.white if charged >= 1 else Color(1, 1, 1, 0.55)

	var has_boss = is_instance_valid(boss) and not boss.is_dead
	$Boss.visible = has_boss
	if has_boss:
		$Boss.value = boss.health / boss.max_health


func _input(event):
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if is_over:
		if event.scancode in [KEY_ENTER, KEY_KP_ENTER, KEY_R]:
			_restart()
	elif $LevelUp.visible:
		var index = [KEY_1, KEY_2, KEY_3].find(event.scancode)
		if index < 0:
			index = [KEY_KP_1, KEY_KP_2, KEY_KP_3].find(event.scancode)
		if index >= 0:
			_choose(index)
	elif event.scancode == KEY_ESCAPE:
		get_tree().paused = not get_tree().paused
		$Paused.visible = get_tree().paused
	else:
		return
	get_tree().set_input_as_handled()


func show_banner(text, seconds = 2.2):
	$Banner.text = text
	banner_time = seconds


func _on_xp_changed(xp, needed, level):
	$Xp.value = float(xp) / needed
	$Level.text = "Lv %d" % level


func _on_wave_started(wave, is_boss):
	show_banner("BOSS MELON!" if is_boss else "Wave %d" % wave)
	world.sfx.play("Wave")


func _on_wave_cleared(_wave):
	show_banner("Wave clear!")


# ---- mejoras

func _show_level_up():
	if $LevelUp.visible or is_over:
		return
	options = world.team.pick_options()
	if options.size() == 0:
		world.team.pending = 0
		return
	for i in range(cards.size()):
		cards[i].visible = i < options.size()
		if cards[i].visible:
			var upgrade = world.team.UPGRADES[options[i]]
			cards[i].get_node("Icon").texture = upgrade.icon
			cards[i].get_node("Title").text = upgrade.title
			cards[i].get_node("Text").text = upgrade.text
			cards[i].get_node("Key").text = "[ %d ]    %d/%d" % [i + 1, world.team.count(options[i]), upgrade.max]
	$LevelUp.visible = true
	get_tree().paused = true
	world.sfx.play("Level")


func _choose(index):
	if not $LevelUp.visible or index >= options.size():
		return
	world.team.choose(options[index])
	$LevelUp.visible = false
	if world.team.pending > 0:
		_show_level_up()
		return
	# Espera un poco para que la misma tecla no use una habilidad
	yield(get_tree().create_timer(0.08), "timeout")
	if not is_over and not $LevelUp.visible:
		get_tree().paused = false


# ---- fin de partida

func show_game_over(wave, kills, best_wave, best_kills, is_record):
	is_over = true
	$LevelUp.visible = false
	$GameOver.visible = true
	$GameOver/Result.text = "You reached wave %d with %d kills" % [wave, kills]
	$GameOver/Best.text = "New record!" if is_record else "Best: wave %d, %d kills" % [best_wave, best_kills]


func _restart():
	get_tree().paused = false
	get_tree().reload_current_scene()
