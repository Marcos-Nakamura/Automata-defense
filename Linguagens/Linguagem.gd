extends RefCounted
class_name Linguagem

# Uma linguagem gerada, já minimizada e medida.

var predicado:= ""               # ex.: "terminam com ab"
var tabela: TabelaAFD            # AFD mínimo de referência
var estados:= 0                  # estados que o jogador precisa desenhar
var transicoes:= 0               # transições que o jogador precisa desenhar
var nivel:= 0                    # dificuldade, medida a partir de "estados"
var aceitas:= PackedByteArray()  # 1 por palavra do universo do gerador: 1 = pertence


func descricao() -> String:
	return "Palavras que %s." % predicado


func quantasAceitas() -> int:
	var n:= 0
	for x in aceitas:
		n += x
	return n
