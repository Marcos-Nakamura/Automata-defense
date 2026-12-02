extends RefCounted
class_name TabelaAFD

# AFD completo usado pelo gerador de linguagens.
# Mais leve que o AutomatoAFD dos chips: sem nomes, sem posições, só a tabela.

var alfabeto: Array[String] = []
var inicial:= 0
var finais: Array[bool] = []
var delta: Array[Dictionary] = []          # delta[estado][simbolo] = destino


func tamanho() -> int:
	return finais.size()


func novoEstado(ehFinal: bool) -> int:
	finais.append(ehFinal)
	delta.append({})
	return finais.size() - 1


func aceita(palavra: String) -> bool:
	var e:= inicial
	for s in palavra:
		if not delta[e].has(s):
			return false
		e = delta[e][s]
	return finais[e]


# Monta um AFD completo com n estados (o estado 0 é o inicial).
# ehFinal(i) -> bool diz se o estado i é final; prox(i, s) -> int dá a transição.
static func criar(alf: Array[String], n: int, ehFinal: Callable, prox: Callable) -> TabelaAFD:
	var t:= TabelaAFD.new()
	t.alfabeto = alf.duplicate()
	for i in n:
		t.novoEstado(ehFinal.call(i))
	for i in n:
		for s in alf:
			t.delta[i][s] = prox.call(i, s)
	return t


# Aceita exatamente as palavras que este recusa. Exige AFD completo.
func complemento() -> TabelaAFD:
	var t:= TabelaAFD.new()
	t.alfabeto = alfabeto.duplicate()
	t.inicial = inicial
	for i in tamanho():
		t.novoEstado(not finais[i])
		t.delta[i] = delta[i].duplicate()
	return t


# Construção do produto: roda os dois AFDs ao mesmo tempo.
# modoE = true -> interseção (E); false -> união (OU).
func produto(outra: TabelaAFD, modoE: bool) -> TabelaAFD:
	var t:= TabelaAFD.new()
	t.alfabeto = alfabeto.duplicate()
	var indice:= {}                                    # Vector2i(meu, dela) -> estado novo
	var comeco:= Vector2i(inicial, outra.inicial)
	indice[comeco] = t.novoEstado(_combinar(finais[inicial], outra.finais[outra.inicial], modoE))
	var fila: Array[Vector2i] = [comeco]

	while not fila.is_empty():
		var par: Vector2i = fila.pop_front()
		for s in alfabeto:
			var prox:= Vector2i(delta[par.x][s], outra.delta[par.y][s])
			if not indice.has(prox):
				indice[prox] = t.novoEstado(_combinar(finais[prox.x], outra.finais[prox.y], modoE))
				fila.append(prox)
			t.delta[indice[par]][s] = indice[prox]
	return t


static func _combinar(a: bool, b: bool, modoE: bool) -> bool:
	return (a and b) if modoE else (a or b)


# Algoritmo de Moore: devolve o menor AFD completo que reconhece a mesma linguagem.
func minimizar() -> TabelaAFD:
	# 1) descarta estados que não são alcançáveis a partir do inicial
	var alcancaveis: Array[int] = [inicial]
	var visto:= {inicial: true}
	var i:= 0
	while i < alcancaveis.size():
		var e:= alcancaveis[i]
		i += 1
		for s in alfabeto:
			var d: int = delta[e][s]
			if not visto.has(d):
				visto[d] = true
				alcancaveis.append(d)

	# 2) começa separando finais de não finais e vai refinando:
	#    dois estados ficam juntos só se, para todo símbolo, levam ao mesmo bloco
	var bloco:= {}
	for e in alcancaveis:
		bloco[e] = 1 if finais[e] else 0
	var nBlocos:= -1
	while true:
		var assinaturas:= {}
		var novo:= {}
		for e in alcancaveis:
			var chave:= [bloco[e]]
			for s in alfabeto:
				chave.append(bloco[delta[e][s]])
			var k:= str(chave)
			if not assinaturas.has(k):
				assinaturas[k] = assinaturas.size()
			novo[e] = assinaturas[k]
		bloco = novo
		if assinaturas.size() == nBlocos:
			break
		nBlocos = assinaturas.size()

	# 3) um estado por bloco
	var t:= TabelaAFD.new()
	t.alfabeto = alfabeto.duplicate()
	for b in nBlocos:
		t.novoEstado(false)
	for e in alcancaveis:
		var b: int = bloco[e]
		t.finais[b] = finais[e]
		for s in alfabeto:
			t.delta[b][s] = bloco[delta[e][s]]
	t.inicial = bloco[inicial]
	return t


# Estados de onde ainda é possível chegar a um final.
# Os outros são o "poço": no jogo, transição ausente já é rejeição, então ninguém desenha o poço.
func estadosVivos() -> Array[int]:
	var reverso:= {}                                   # destino -> origens
	for e in tamanho():
		for s in alfabeto:
			var d: int = delta[e][s]
			if not reverso.has(d):
				reverso[d] = []
			reverso[d].append(e)

	var vivos:= {}
	var pilha: Array[int] = []
	for e in tamanho():
		if finais[e]:
			vivos[e] = true
			pilha.append(e)
	while not pilha.is_empty():
		var e: int = pilha.pop_back()
		for o in reverso.get(e, []):
			if not vivos.has(o):
				vivos[o] = true
				pilha.append(o)

	var lista: Array[int] = []
	for e in vivos:
		lista.append(e)
	lista.sort()
	return lista


# Converte para o formato dos chips, só com os estados vivos.
# Serve de "resposta certa" (modo professor) e para conferir o motor.
func paraAutomato(nome: String) -> AutomatoAFD:
	var vivos:= estadosVivos()
	if not vivos.has(inicial):
		vivos.append(inicial)

	var a:= AutomatoAFD.new()
	a.nome = nome
	for s in alfabeto:
		a.alfabeto.append(s)
	a.estadoInicial = inicial
	for e in vivos:
		var est:= EstadoAFD.new()
		est.id = e
		est.nome = "q%d" % e
		est.ehFinal = finais[e]
		a.estados.append(est)
		for s in alfabeto:
			var d: int = delta[e][s]
			if vivos.has(d):
				var tr:= TransicaoAFD.new()
				tr.origem = e
				tr.simbolo = s
				tr.destino = d
				a.transicoes.append(tr)
	return a
