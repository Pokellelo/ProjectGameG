extends Resource

class_name StatsGenebaz


export(String) var type = "Genebaz" # tambien es el nombre de la animacion
export(float) var attack = 1.0
export(float) var defense = 1.0
export(float) var charm = 1.0
export(Texture) var icon = null
export(float) var cooldown = 1.0

# Como se comporta la habilidad
export(int) var hit_frame = 0 # frame de la animacion en el que hace efecto
export(float) var reach = 0.0
export(bool) var is_projectile = false
export(float) var freeze_time = 0.0
export(int) var heal = 0
export(Texture) var effect = null
export(int) var effect_frames = 1
