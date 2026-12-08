extends NinePatchRect
class_name PainelLinguagens

signal fechado

const CENA_LINHA:= preload("res://linha_linguagem.tscn")

const BLOCO:= 18
const MARGEM_ESQUERDA:= 6
const MARGEM_CIMA:= 6
const MARGEM_DIREITA:= 10
const MARGEM_BAIXO:= 9

@export var colunas:= 6                        # largura do miolo, em blocos de 18
@export var fixo:= false                       # true: sempre aberto, sem X, não fecha com clique fora (editor)
@export var excecoes: Array[Control] = []      # clicar nestes não fecha o painel

@onready var linhas: Control = $Linhas
@onready var botaoFechar: TextureButton = $BotaoFechar


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS    # funciona também com o jogo pausado (editor)
	botaoFechar.pressed.connect(fechar)
	botaoFechar.visible = not fixo
	Reconhecimento.linguagemRevelada.connect(_aoRevelar)
	configurar([])
	if fixo:
		abrir()
	else:
		visible = false


# uma linguagem nova chegou: se o painel está aberto, ele se atualiza
func _aoRevelar(_indice: int) -> void:
	if visible:
		configurar(Reconhecimento.textos())


# um texto por linguagem; a posição na lista vira o número (L1, L2...)
func configurar(textos: Array[String]) -> void:
	for filho in linhas.get_children():
		linhas.remove_child(filho)
		filho.queue_free()

	for i in textos.size():
		var linha: LinhaLinguagem = CENA_LINHA.instantiate()
		linhas.add_child(linha)
		linha.position = Vector2(0, i * BLOCO)
		linha.configurar(i + 1, textos[i], colunas * BLOCO)

	var quantas:= maxi(textos.size(), 1)
	size = Vector2(
		MARGEM_ESQUERDA + colunas * BLOCO + MARGEM_DIREITA,
		MARGEM_CIMA + quantas * BLOCO + MARGEM_BAIXO)
	botaoFechar.position = Vector2(size.x - 8, -4)


# ao abrir, busca sozinho as linguagens reveladas; sem fase (teste isolado), mantém o que foi configurado
func abrir() -> void:
	if not Reconhecimento.linguagens.is_empty():
		configurar(Reconhecimento.textos())
	visible = true


func fechar() -> void:
	if fixo or not visible:
		return
	visible = false
	fechado.emit()


func alternar() -> void:
	if visible:
		fechar()
	else:
		abrir()


func _input(event: InputEvent) -> void:
	if fixo or not visible:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var p:= get_global_mouse_position()
		if get_global_rect().has_point(p):
			return
		for c in excecoes:
			if c != null and c.get_global_rect().has_point(p):
				return
		fechar()
