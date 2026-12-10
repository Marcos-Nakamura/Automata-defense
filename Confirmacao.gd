extends CanvasLayer
class_name Confirmacao

signal respondido(confirmou: bool)

@onready var fundo: ColorRect = $Fundo
@onready var painel: NinePatchRect = $Painel
@onready var texto: Label = $Painel/Texto
@onready var botaoApagar: TextureButton = $Painel/BotaoApagar
@onready var botaoCancelar: TextureButton = $Painel/BotaoCancelar

var mensagem: String = ""
var texturaConfirmar: Texture2D = null      # troca o botão "Apagar" por outro
var _respondeu:= false

const BLOCO:= 18
const ALTURA_BOTAO:= 16
const FOLGA:= 4

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ajustarTamanho()
	if texturaConfirmar != null:
		botaoApagar.texture_normal = texturaConfirmar
	
	var tela:= get_viewport().get_visible_rect().size
	
	painel.position = ((tela - painel.size) / 2).floor()
	
	botaoApagar.pressed.connect(_responder.bind(true))
	botaoCancelar.pressed.connect(_responder.bind(false))
	fundo.gui_input.connect(_onFundoInput)
	botaoCancelar.grab_focus()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_responder(false)

func _onFundoInput(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_responder(false)

func _responder(confirmou: bool) -> void:
	if _respondeu:
		return
	_respondeu = true
	respondido.emit(confirmou)
	queue_free()

func _ajustarTamanho() -> void:
	var fonte:= texto.get_theme_font("font")
	var tamanhoFonte:= texto.get_theme_font_size("font_size")
	var alturaLetra:= ceili(fonte.get_height(tamanhoFonte))

	# espaçamento que faz cada linha medir exatamente um bloco
	texto.add_theme_constant_override("line_spacing", BLOCO - alturaLetra)
	texto.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	texto.text = mensagem
	var linhas:= texto.get_line_count()

	# borda + linhas de texto + linha dos botões + borda
	painel.size.y = (linhas + 3) * BLOCO

	# primeira linha de texto no bloco 1, centralizada nele
	texto.position.y = BLOCO + floori((BLOCO - alturaLetra) / 2.0)
	texto.size.y = linhas * BLOCO

	# botões no bloco logo abaixo do texto, centralizados nele
	var yBotoes:= (linhas + 1) * BLOCO + (BLOCO - ALTURA_BOTAO) / 2
	botaoApagar.position.y = yBotoes
	botaoCancelar.position.y = yBotoes
