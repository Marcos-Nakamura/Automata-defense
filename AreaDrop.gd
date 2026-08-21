extends Control
class_name AreaDrop

@export var grid_jogo: gridJogo

func _ready() -> void:
	print("AreaDrop rodando, mouse_filter=", mouse_filter)
	mouse_filter = Control.MOUSE_FILTER_PASS


func _can_drop_data(at_position: Vector2, data: Variant) -> bool:
	print("_can_drop_data chamado, data: ", data, " | é dadosTorre? ", data is dadosTorre)
	return data is dadosTorre

func _drop_data(at_position: Vector2, data: Variant) -> void:
	print("_drop_data chamado!")
	if data is dadosTorre:
		grid_jogo.tentaColocar(grid_jogo.get_global_mouse_position(), data)
	GerenteSelecaoTorre.clear()
