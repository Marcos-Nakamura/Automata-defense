extends Node

# Controle central do tempo do jogo (autoload).
# Pausa: cada parte do jogo pede pausa com um motivo ("editor", "menuTorre", "jogador"...);
# o jogo só volta a andar quando nenhum motivo estiver ativo.
# Velocidade: 1×, 2× ou 3×, pelo Engine.time_scale (tudo que usa delta acelera junto).

signal pausaMudou(pausado: bool)
signal velocidadeMudou(velocidade: float)

const VELOCIDADES: Array[float] = [1.0, 2.0, 3.0]
const JOGADOR:= "jogador"

var velocidade:= 1.0
var _motivos: Dictionary = {}                  # motivo -> true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func pausar(motivo: String) -> void:
	_motivos[motivo] = true
	_aplicar()


func retomar(motivo: String) -> void:
	_motivos.erase(motivo)
	_aplicar()


func alternarPausaDoJogador() -> void:
	if pausadoPeloJogador():
		retomar(JOGADOR)
	else:
		pausar(JOGADOR)


func pausadoPeloJogador() -> bool:
	return _motivos.has(JOGADOR)


# o jogador pode mexer no mapa e nos menus da fase? Sim se nada pausou o jogo
# ou se só o próprio jogador pausou; não se um editor, menu ou confirmação estiver aberto.
func podeInteragir() -> bool:
	return _motivos.is_empty() or (_motivos.size() == 1 and pausadoPeloJogador())


func definirVelocidade(v: float) -> void:
	velocidade = v
	Engine.time_scale = v
	velocidadeMudou.emit(v)


# começo de cena (menu ou fase): nada pausado e velocidade normal
func limpar() -> void:
	_motivos.clear()
	definirVelocidade(1.0)
	_aplicar()


func _aplicar() -> void:
	var pausado:= not _motivos.is_empty()
	if get_tree().paused != pausado:
		get_tree().paused = pausado
		pausaMudou.emit(pausado)
