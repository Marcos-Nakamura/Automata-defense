extends Node

# Dinheiro e vidas da fase (autoload).
# Só vale quando ativa: a fase liga no começo; o menu principal desliga
# (lá as torres e os inimigos são só demonstração e não mexem em nada).

signal dinheiroMudou(valor: int)
signal vidasMudaram(valor: int)
signal derrota

const DINHEIRO_INICIAL:= 400
const VIDAS_INICIAIS:= 30
const PREMIO_INIMIGO:= 3                       # inimigo destruído
const PREMIO_CIVIL:= 1                         # civil que chegou à saída
const DEVOLUCAO:= 0.75                         # parte do valor que volta ao vender

var ativa:= false
var dinheiro:= 0
var vidas:= 0
var vidasMaximas:= VIDAS_INICIAIS              # base da porcentagem do ícone de vida


func iniciar() -> void:
	ativa = true
	dinheiro = DINHEIRO_INICIAL
	vidas = VIDAS_INICIAIS
	vidasMaximas = VIDAS_INICIAIS
	dinheiroMudou.emit(dinheiro)
	vidasMudaram.emit(vidas)


func desligar() -> void:
	ativa = false


func podePagar(valor: int) -> bool:
	return not ativa or dinheiro >= valor


# true se pagou; false se não tinha dinheiro (nada muda)
func pagar(valor: int) -> bool:
	if not ativa:
		return true
	if dinheiro < valor:
		return false
	dinheiro -= valor
	dinheiroMudou.emit(dinheiro)
	return true


func receber(valor: int) -> void:
	if not ativa or valor <= 0:
		return
	dinheiro += valor
	dinheiroMudou.emit(dinheiro)


# quanto volta ao vender algo que custou "valor" (arredonda para baixo)
func devolucao(valor: int) -> int:
	return floori(valor * DEVOLUCAO)


func perderVida(quantas: int = 1) -> void:
	if not ativa or vidas <= 0:
		return
	vidas = maxi(vidas - quantas, 0)
	vidasMudaram.emit(vidas)
	if vidas == 0:
		derrota.emit()
