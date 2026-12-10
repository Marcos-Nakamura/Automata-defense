extends HBoxContainer
class_name PainelRecursos

# HUD: bits (dinheiro) e vidas. Só mostra; quem muda os valores é a Economia.
# O ícone de vida muda de rosto conforme a porcentagem de vidas que sobrou.

@export var rostosVida: Array[Texture2D] = []  # do melhor para o pior (sem o "morto")
@export var rostoMorto: Texture2D              # vidas = 0

@onready var textoDinheiro: Label = $Dinheiro/Valor
@onready var textoVidas: Label = $Vidas/Valor
@onready var iconeVida: TextureRect = $Vidas/Icone


func _ready() -> void:
	Economia.dinheiroMudou.connect(_aoMudarDinheiro)
	Economia.vidasMudaram.connect(_aoMudarVidas)
	_aoMudarDinheiro(Economia.dinheiro)
	_aoMudarVidas(Economia.vidas)


func _aoMudarDinheiro(valor: int) -> void:
	textoDinheiro.text = str(valor)


func _aoMudarVidas(valor: int) -> void:
	textoVidas.text = str(valor)
	iconeVida.texture = rostoDaVida(valor, Economia.vidasMaximas)


# Divide as vidas em faixas iguais, uma por rosto. Com 4 rostos e 30 vidas:
# 23–30 → bem, 16–22 → meio bem, 8–15 → meio mal, 1–7 → mal, 0 → morto.
func rostoDaVida(valor: int, maximo: int) -> Texture2D:
	if valor <= 0:
		return rostoMorto
	if rostosVida.is_empty() or maximo <= 0:
		return iconeVida.texture
	var n:= rostosVida.size()
	var faixa:= ceili(float(valor) / maximo * n)      # n = vida cheia ... 1 = quase morto
	return rostosVida[clampi(n - faixa, 0, n - 1)]
