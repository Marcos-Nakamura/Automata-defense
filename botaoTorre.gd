extends TextureButton

class_name botaoTorre

@export var dados: dadosTorre

func _ready() -> void:
	if dados:
		texture_normal = dados.icone
	button_down.connect(_on_button_down)

func _on_button_down() -> void:
	if GerenteSelecaoTorre.torreSelecionada == dados:
		GerenteSelecaoTorre.clear()
	else:
		GerenteSelecaoTorre.select(dados)
