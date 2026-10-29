extends TextureButton
class_name BotaoAutomato

signal editorFechado

@export var cenaEditor: PackedScene

var _editor: EditorAutomato = null

func _ready() -> void:
	pressed.connect(abrir)

func abrir(chip: AutomatoAFD = null) -> void:
	if _editor != null:
		return
	
	GerenteSelecaoTorre.clear()
	
	_editor = cenaEditor.instantiate()
	_editor.chipOriginal = chip
	_editor.fechado.connect(_aoFechar)
	get_tree().root.add_child(_editor)
	get_tree().paused = true
	
func _aoFechar() -> void:
	_editor = null
	get_tree().paused = false
	editorFechado.emit()
