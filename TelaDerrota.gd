extends CanvasLayer
class_name TelaDerrota

# Tela de fim de fase (derrota ou vitória): congela a fase e só volta ao menu com um clique.

const CENA_MENU:= "res://menu_principal.tscn"
const ESPERA:= 0.5                              # segundos antes de aceitar o clique
const COR_DERROTA:= Color(0.9, 0.1, 0.1)
const COR_VITORIA:= Color(0.3, 0.9, 0.3)

@export var gerente: GerenteRounds

var _liberada:= false

@onready var fundo: ColorRect = $Fundo
@onready var texto: Label = $Texto


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	fundo.gui_input.connect(_aoClicar)
	Economia.derrota.connect(mostrar.bind("DERROTA", COR_DERROTA))
	if gerente != null:
		gerente.faseVencida.connect(mostrar.bind("VITÓRIA", COR_VITORIA))


func mostrar(mensagem: String, cor: Color) -> void:
	texto.text = mensagem
	texto.add_theme_color_override("font_color", cor)
	visible = true
	GerenteSelecaoTorre.clear()
	Tempo.pausar("fim")
	# o timer roda mesmo pausado (2º argumento) e ignora o 2×/3× (4º argumento)
	await get_tree().create_timer(ESPERA, true, false, true).timeout
	_liberada = true


func _aoClicar(event: InputEvent) -> void:
	if _liberada and event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		_liberada = false
		get_tree().change_scene_to_file(CENA_MENU)
