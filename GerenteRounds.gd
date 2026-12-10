extends Node
class_name GerenteRounds

# Conduz os rounds: solta as entidades, percebe o fim do round, paga os bônus,
# traz as linguagens novas e avisa quando a fase foi vencida.

signal mudou                                   # round começou ou terminou
signal faseVencida

@export var grid: gridJogo

var atual:= 0                                  # último round iniciado (0 = nenhum)
var emRound:= false
var _faltam:= 0                                # entidades ainda por soltar
var _espera:= 0.0

var fase: DadosFase:
	get:
		return grid.fase


func podeIniciar() -> bool:
	return not emRound and atual < fase.totalRounds


# número para o HUD: o round em andamento ou, entre rounds, o próximo
func numeroMostrado() -> int:
	return atual if emRound else mini(atual + 1, fase.totalRounds)


func iniciarRound() -> void:
	if not podeIniciar():
		return
	atual += 1
	emRound = true
	_faltam = fase.entidades(atual)
	_espera = 0.0
	mudou.emit()


func _process(delta: float) -> void:
	if not emRound:
		return
	if _faltam > 0:
		_espera -= delta
		if _espera <= 0.0:
			grid.soltarInimigo()
			_faltam -= 1
			_espera = fase.intervalo(atual)
	elif get_tree().get_nodes_in_group("inimigos").is_empty():
		_terminarRound()


func _terminarRound() -> void:
	emRound = false
	if Economia.vidas <= 0:                    # perdeu no último inimigo: não há vitória nem bônus
		return
	Economia.receber(fase.bonusFimDeRound(atual))
	mudou.emit()
	if atual >= fase.totalRounds:
		faseVencida.emit()
		return
	# a linguagem do próximo round aparece já, para dar tempo de montar o chip
	for i in fase.chegamEm(atual + 1):
		Reconhecimento.revelar()
		Economia.receber(fase.bonusLinguagem)
