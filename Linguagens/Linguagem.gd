extends RefCounted
class_name Linguagem

# Uma linguagem gerada, já minimizada e medida.

var predicado:= ""               # ex.: "terminam com ab"
var tabela: TabelaAFD            # AFD mínimo de referência
var estados:= 0                  # estados que o jogador precisa desenhar
var transicoes:= 0               # transições que o jogador precisa desenhar
var nivel:= 0                    # dificuldade, medida a partir de "estados"
var aceitas:= PackedByteArray()  # 1 por palavra do universo: 1 = pertence
var letras: Array[String] = []   # as letras que esta linguagem considera
var universo: Array[String] = [] # as palavras sobre essas letras (aceitas[i] se refere a universo[i])


func descricao() -> String:
	return "Palavras que %s." % predicado


# texto curto para o painel: "{a, c, f}: terminam com aa"
func descricaoCurta() -> String:
	return "{%s}: %s" % [", ".join(PackedStringArray(letras)), predicado]


func quantasAceitas() -> int:
	var n:= 0
	for x in aceitas:
		n += x
	return n
