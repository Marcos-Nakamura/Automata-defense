extends HBoxContainer
class_name ControleTempo

# Botões do HUD: pause e velocidades 1×, 2×, 3×.
# Funciona com o jogo pausado (precisa, senão não daria para despausar).

const CINZA:= Color(0.55, 0.55, 0.55)          # botão que não está ativo

@onready var botaoPause: TextureButton = $Pause
@onready var botoesVelocidade: Array[TextureButton] = [$Velocidade1, $Velocidade2, $Velocidade3]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	botaoPause.pressed.connect(Tempo.alternarPausaDoJogador)
	for i in botoesVelocidade.size():
		botoesVelocidade[i].pressed.connect(Tempo.definirVelocidade.bind(Tempo.VELOCIDADES[i]))
	Tempo.pausaMudou.connect(_atualizar.unbind(1))
	Tempo.velocidadeMudou.connect(_atualizar.unbind(1))
	_atualizar()


# barra de espaço pausa; _unhandled_input para não pausar enquanto se digita num campo de texto
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		Tempo.alternarPausaDoJogador()
		get_viewport().set_input_as_handled()


# o botão ativo fica com a cor normal; os outros, acinzentados
func _atualizar() -> void:
	botaoPause.modulate = Color.WHITE if Tempo.pausadoPeloJogador() else CINZA
	for i in botoesVelocidade.size():
		botoesVelocidade[i].modulate = Color.WHITE if Tempo.velocidade == Tempo.VELOCIDADES[i] else CINZA
