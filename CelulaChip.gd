extends Control
class_name CelulaChip

const LETRAS_VISIVEIS:= 4 

signal editarPedido(chip: AutomatoAFD)

var chip: AutomatoAFD

@onready var botao: TextureButton =  $Botao
@onready var nome:  Label = $Nome

func _ready() -> void:
	botao.gui_input.connect(_onBotaoInput)

func configurar(c: AutomatoAFD) -> void:
	chip = c
	nome.text =  c.nome.left(LETRAS_VISIVEIS)
	botao.tooltip_text = c.nome
	botao.disabled = false
	botao.modulate = Color.WHITE
	botao.tooltip_text = "%s: %d bits" % [c.nome, c.custo()]

func vazia() -> void:
	chip = null
	nome.text = ""
	botao.tooltip_text = ""
	botao.disabled = true
	botao.modulate = Color(1, 1, 1, 0)

func _onBotaoInput(event: InputEvent) -> void:
	if chip == null:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and event.double_click:
		editarPedido.emit(chip)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Arrasto.preparar(chip)


	
