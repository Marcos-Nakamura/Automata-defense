extends Node2D
class_name Inimigo

@export var texturaInimigo: Texture2D
@export var texturaCivil: Texture2D
@export var velocidade:= 30.0          # pixels por segundo

var ehCivil:= false
var palavra:= ""                       # preenchida no passo 3
var grid                               # sem tipo: recebido de quem criar o inimigo
var celulaAtual: Vector2i
var celulaAlvo: Vector2i
var _chegou:= false
var alvejado:= false
var idPalavra:= -1                     # posição da palavra no BancoPalavras; -1 = sem palavra

@onready var sprite: Sprite2D = $Sprite2D
@onready var rotulo: Label = $Palavra

func _ready() -> void:
	add_to_group("inimigos")
	z_index = 101                      # acima da linha da rota (100)
	rotulo.text = palavra

	var tex:= texturaCivil if ehCivil else texturaInimigo
	if tex == null:
		push_error("Inimigo: preencha Textura Inimigo e Textura Civil no Inspector.")
		return
	sprite.texture = tex
	sprite.centered = false
	sprite.offset = -(tex.get_size() / 2.0).floor()


func comecarEm(celula: Vector2i) -> void:
	celulaAtual = celula
	celulaAlvo = celula
	global_position = grid.celulaPglobal(celula)
	_escolherProxima()


func _escolherProxima() -> void:
	if grid.proximaCelula.has(celulaAtual):
		celulaAlvo = grid.proximaCelula[celulaAtual]
	else:
		celulaAlvo = celulaAtual           # sem caminho: fica parado e tenta de novo


func _process(delta: float) -> void:
	if grid == null or _chegou:
		return

	var alvo: Vector2 = grid.celulaPglobal(celulaAlvo)
	var falta:= alvo - global_position
	var passo:= velocidade * delta

	if falta.length() <= passo:
		global_position = alvo
		celulaAtual = celulaAlvo
		if celulaAtual == grid.portaSaidaCentro:
			_chegarNaSaida()
			return
		_escolherProxima()
	else:
		global_position += falta.normalized() * passo


func _chegarNaSaida() -> void:
	_chegou = true
	if ehCivil:
		Economia.receber(Economia.PREMIO_CIVIL)      # civil salvo
	else:
		Economia.perderVida()                         # inimigo escapou
	queue_free()

func destruir() -> void:
	if _chegou:
		return
	_chegou = true
	if not ehCivil:
		Economia.receber(Economia.PREMIO_INIMIGO)    # civil atingido não rende nada (passo 5)
	queue_free()
