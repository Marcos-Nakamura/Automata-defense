extends TextureButton
class_name botaoRemocao

func _ready() -> void:
	
	button_down.connect(_on_button_down)

func _on_button_down() -> void:
	if GerenteSelecaoTorre.modoRemocao:
		GerenteSelecaoTorre.clear()
	else:
		GerenteSelecaoTorre.ativarModoRemocao()
