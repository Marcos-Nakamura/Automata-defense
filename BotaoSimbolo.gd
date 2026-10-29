extends TextureButton
class_name BotaoSimbolo

signal simboloAlternado(simbolo: String, ligado: bool)

var simbolo: String = ""

@onready var _letra: Label = $Letra

func _ready() -> void:
	toggle_mode = true
	toggled.connect(func(ligado): simboloAlternado.emit(simbolo, ligado))

func configurar(s: String) -> void:
	simbolo = s
	_letra.text = s
	
func definir(ligado:bool, habilitado: bool) -> void:
	set_pressed_no_signal(ligado)
	disabled = not habilitado
	modulate = Color.WHITE if habilitado else Color(1, 1, 1, 0.35)
	
