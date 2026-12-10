extends HBoxContainer
class_name ControleTempo

# Botões do HUD: start/pause e velocidades 1×, 2×, 3×.
# Entre rounds o primeiro botão é o start; durante o round, o pause.
# Funciona com o jogo pausado (precisa, senão não daria para despausar).

const CINZA:= Color(0.55, 0.55, 0.55)          # botão que não está ativo

@export var gerente: GerenteRounds
@export var texturaStart: Texture2D

var _texturaPause: Texture2D

@onready var botaoPause: TextureButton = $Pause
@onready var botoesVelocidade: Array[TextureButton] = [$Velocidade1, $Velocidade2, $Velocidade3]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_texturaPause = botaoPause.texture_normal
	botaoPause.pressed.connect(_aoApertarPrincipal)
	for i in botoesVelocidade.size():
		botoesVelocidade[i].pressed.connect(Tempo.definirVelocidade.bind(Tempo.VELOCIDADES[i]))
	Tempo.pausaMudou.connect(_atualizar.unbind(1))
	Tempo.velocidadeMudou.connect(_atualizar.unbind(1))
	gerente.mudou.connect(_atualizar)
	_atualizar()


# barra de espaço = botão principal.
# Usa _input para valer mesmo depois de clicar num botão (que ficaria com o foco e "roubaria" o espaço).
func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE):
		return
	if get_viewport().gui_get_focus_owner() is LineEdit:   # digitando o nome de um chip
		return
	if not Tempo.podeInteragir():                          # editor, menu ou tela de fim abertos
		return
	_aoApertarPrincipal()
	get_viewport().set_input_as_handled()


func _aoApertarPrincipal() -> void:
	if gerente.emRound:
		Tempo.alternarPausaDoJogador()
	else:
		Tempo.retomar(Tempo.JOGADOR)
		gerente.iniciarRound()


func _atualizar() -> void:
	if gerente.emRound:
		botaoPause.texture_normal = _texturaPause
		botaoPause.modulate = Color.WHITE if Tempo.pausadoPeloJogador() else CINZA
	else:
		botaoPause.texture_normal = texturaStart
		botaoPause.modulate = Color.WHITE if gerente.podeIniciar() else CINZA
	for i in botoesVelocidade.size():
		botoesVelocidade[i].modulate = Color.WHITE if Tempo.velocidade == Tempo.VELOCIDADES[i] else CINZA
