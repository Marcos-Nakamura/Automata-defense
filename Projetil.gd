extends Node2D
class_name Projetil

@export var velocidade:= 160.0         # pixels por segundo

var alvo: Inimigo
var torre: Torre                       # quem atirou


func _ready() -> void:
	z_index = 102                      # acima dos inimigos (101)


func _process(delta: float) -> void:
	if not is_instance_valid(alvo):    # o alvo já saiu do mapa
		queue_free()
		return

	var falta:= alvo.global_position - global_position
	var passo:= velocidade * delta

	if falta.length() <= passo:
		if alvo.ehCivil and not alvo._chegou and is_instance_valid(torre):
			torre.atingiuCivil(alvo.palavra)
		alvo.destruir()
		queue_free()
	else:
		global_position += falta.normalized() * passo
