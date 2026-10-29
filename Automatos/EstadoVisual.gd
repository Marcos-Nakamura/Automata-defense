extends Control

class_name EstadoVisual

@export var texturaNormal: Texture2D
@export var texturaFinal: Texture2D

signal clicado(visual: EstadoVisual)
signal movido

var arrastavel:= true
var dados: EstadoAFD
var _arrastando:= false


@onready var _textura: TextureRect = $Textura
@onready var _rotulo: Label = $Nome

func configurar(estado: EstadoAFD) -> void:
	dados = estado
	_rotulo.text = estado.nome
	atualizarAparencia()
	atualizarPosicao()

func atualizarAparencia() -> void:
	_textura.texture = texturaFinal if dados.ehFinal else texturaNormal

func atualizarPosicao() -> void:
	position = dados.posicaoEditor - size/2
	limitarNaArea()

func destacar(ligado:bool) -> void:
	modulate = Color(1.0, 1.0, 0.55) if ligado else Color.WHITE

func limitarNaArea() -> void:
	var limite := get_parent_area_size() - size
	position.x = clampf(position.x, 0.0, limite.x)
	position.y = clampf(position.y, 0.0, limite.y)
	dados.posicaoEditor = position + size/2
	movido.emit()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			clicado.emit(self)
		_arrastando = event.pressed and arrastavel
		accept_event()
	elif event is InputEventMouseMotion and _arrastando:
		position += event.relative
		limitarNaArea()
		accept_event()
		
