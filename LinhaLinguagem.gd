extends Control
class_name LinhaLinguagem

const X_TEXTO:= 16               # logo depois do marcador (15 px + 1 de folga)

@onready var numero: Label = $Marcador/Numero
@onready var texto: Label = $Texto


# largura: largura total da linha, em pixels (colunas × 18)
func configurar(indice: int, descricao: String, largura: int) -> void:
	numero.text = "L%d" % indice
	texto.size.x = largura - X_TEXTO
	texto.text = descricao
