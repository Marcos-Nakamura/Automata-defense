extends Node

@export var semente:= 42
@export var nivelMin:= 1
@export var nivelMax:= 5
@export var quantidade:= 250       # palavras por linguagem e de civis
@export var propCivis:= 0.3


func _ready() -> void:
	var alf: Array[String] = ["a", "b", "c"]
	var g:= GeradorLinguagens.new(alf, semente)
	var par:= g.gerarPar(nivelMin, nivelMax)
	if par.size() < 2:
		print("o gerador não achou um par")
		return
	for k in par.size():
		print("L%d: %s" % [k + 1, par[k].descricao()])

	var banco:= BancoPalavras.new(g, par, quantidade, semente)
	print("--- banco ---")
	for k in par.size():
		print("  L%d: %d palavras" % [k + 1, banco.porLinguagem[k].size()])
	print("  civis: %d palavras" % banco.civis.size())
	print("  total no banco: %d" % banco.palavras.size())

	print("--- 10 entidades sorteadas ---")
	for n in 10:
		var id:= banco.sortearEntidade(propCivis)
		print("  %-8s %s" % [banco.palavras[id], _rotulo(banco, id)])

	print("--- proporção em 1000 sorteios ---")
	var nCivis:= 0
	for n in 1000:
		if banco.ehCivil(banco.sortearEntidade(propCivis)):
			nCivis += 1
	print("  civis: %d de 1000 (pedido: %d)" % [nCivis, int(propCivis * 1000)])

	print("--- conferência com o motor dos chips ---")
	for k in par.size():
		var chip:= par[k].tabela.paraAutomato("L%d" % (k + 1))
		var inicio:= Time.get_ticks_usec()
		var v:= banco.vetorDoChip(chip)
		var ms:= (Time.get_ticks_usec() - inicio) / 1000.0
		var erros:= 0
		for id in banco.porLinguagem[k]:
			if v[id] != 1:
				erros += 1
		for id in banco.civis:
			if v[id] != 0:
				erros += 1
		print("  %s chip L%d: %d erros, vetor calculado em %.1f ms"
			% ["ok    " if erros == 0 else "FALHOU", k + 1, erros, ms])


func _rotulo(banco: BancoPalavras, id: int) -> String:
	if banco.ehCivil(id):
		return "civil"
	var nomes: Array[String] = []
	for k in banco.porLinguagem.size():
		if banco.mascara[id] & (1 << k):
			nomes.append("L%d" % (k + 1))
	return "inimigo (" + " e ".join(PackedStringArray(nomes)) + ")"
