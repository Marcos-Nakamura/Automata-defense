extends TextureButton
class_name BotaoLinguagens

@export var painel: PainelLinguagens


func _ready() -> void:
	pressed.connect(_aoApertar)
	if painel != null:
		painel.excecoes.append(self)    # clicar neste botão não conta como "clicar fora"


func _aoApertar() -> void:
	if painel != null:
		painel.alternar()
