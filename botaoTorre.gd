extends TextureButton

class_name botaoTorre

@export var dadosTorre: dadosTorre

func _ready() -> void:
	if dadosTorre:
		texture_normal = dadosTorre.icone
	button_down.connect(_on_button_down)

func _on_button_down() -> void:
	if GerenteSelecaoTorre.torreSelecionada == dadosTorre:
		GerenteSelecaoTorre.clear()
	else:
		GerenteSelecaoTorre.select(dadosTorre)

#func _get_drag_data(at_position: Vector2) -> Variant:
	#if dadosTorre == null:
		#return null
	#
	#var preview := TextureRect.new()
	#preview.texture = dadosTorre.icone
	#preview.custom_minimum_size = Vector2(18, 18)
	#preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	#set_drag_preview(preview)
	#
	#GerenteSelecaoTorre.select(dadosTorre)
	#
	#return dadosTorre
