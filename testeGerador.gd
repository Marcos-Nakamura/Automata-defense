extends Node

@export var semente:= 42
@export var nivelMin:= 1
@export var nivelMax:= 5
@export var quantas:= 12


func _ready() -> void:
	var alf: Array[String] = ["a", "b", "c"]
	var g:= GeradorLinguagens.new(alf, semente)
	print("universo: %d palavras de %d a %d letras" % [g.universo.size(), g.COMPRIMENTO_MIN, g.COMPRIMENTO_MAX])

	print("--- conferência da medição ---")
	_conferir(g, g.terminaCom("ab"), 3)
	_conferir(g, g.comecaCom("ab"), 3)
	_conferir(g, g.contem("ab"), 3)
	_conferir(g, g.contagemMod("a", 2, 0), 2)
	_conferir(g, g.kEsimoDoFim(2, "b"), 4)

	print("--- linguagens sorteadas ---")
	for i in quantas:
		var l:= g.gerar(nivelMin, nivelMax)
		if l == null:
			print("  (nenhuma)")
			continue
		print("  nível %d | %d estados, %2d transições | %4d palavras | %s"
			% [l.nivel, l.estados, l.transicoes, l.quantasAceitas(), l.descricao()])
		_conferirMotor(g, l)

	print("--- par para a fase ---")
	for l in g.gerarPar(nivelMin, nivelMax):
		print("  nível %d | %s" % [l.nivel, l.descricao()])


func _conferir(g: GeradorLinguagens, familia: Array, esperado: int) -> void:
	var l:= g.avaliar(familia[0], familia[1])
	var marca:= "ok    " if l.estados == esperado else "FALHOU"
	print("  %s %s: %d estados (esperado %d)" % [marca, l.descricao(), l.estados, esperado])


# o AFD de referência, convertido para o formato dos chips, precisa dar o mesmo resultado
func _conferirMotor(g: GeradorLinguagens, l: Linguagem) -> void:
	var a:= l.tabela.paraAutomato("referência")
	for i in g.universo.size():
		if a.aceita(g.universo[i]) != (l.aceitas[i] == 1):
			print("    FALHOU: motor dos chips discorda em '%s'" % g.universo[i])
			return
