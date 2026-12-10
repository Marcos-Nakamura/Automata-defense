extends CanvasLayer
class_name TelaDerrota

# Aparece quando as vidas acabam: congela a fase e só volta ao menu com um clique.

const CENA_MENU:= "res://menu_principal.tscn"
const ESPERA:= 0.5                              # segundos antes de aceitar o clique

var _liberada:= false

@onready var fundo: ColorRect = $Fundo


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	fundo.gui_input.connect(_aoClicar)
	Economia.derrota.connect(mostrar)


func mostrar() -> void:
	visible = true
	GerenteSelecaoTorre.clear()
	Tempo.pausar("derrota")
	# o timer roda mesmo pausado (2º argumento) e ignora o 2×/3× (4º argumento)
	await get_tree().create_timer(ESPERA, true, false, true).timeout
	_liberada = true


func _aoClicar(event: InputEvent) -> void:
	if _liberada and event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT:
		_liberada = false
		get_tree().change_scene_to_file(CENA_MENU)
