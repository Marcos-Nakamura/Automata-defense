extends TextureRect
class_name Lixeira

@export var texturaIdle: Texture2D
@export var texturaEmCima: Texture2D
@export var texturaSelecionada: Texture2D

func _ready() -> void:
	texture = texturaIdle
	Arrasto.lixeira = self

func mouseEmCima() -> bool:
	return get_global_rect().has_point(get_global_mouse_position())









	
