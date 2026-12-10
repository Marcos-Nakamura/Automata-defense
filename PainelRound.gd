extends Label
class_name PainelRound

# HUD: contador "Round x/40".

@export var gerente: GerenteRounds


func _ready() -> void:
	gerente.mudou.connect(_atualizar)
	_atualizar()


func _atualizar() -> void:
	text = "Round %d/%d" % [gerente.numeroMostrado(), gerente.fase.totalRounds]
