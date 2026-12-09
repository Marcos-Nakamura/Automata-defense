extends RefCounted
class_name GeradorLinguagens

# Gera linguagens a partir de famílias com parâmetros sorteados,
# mede a dificuldade pelo AFD mínimo e descarta as que não servem para o jogo.

const COMPRIMENTO_MIN:= 5
const COMPRIMENTO_MAX:= 7
const MIN_PALAVRAS:= 60          # mínimo de palavras dentro e fora da linguagem
const TENTATIVAS:= 500

var alfabeto: Array[String] = []
# estados a desenhar: até 2 = nível 1, até 3 = 2, até 4 = 3, até 6 = 4, acima = 5
var limitesNivel: Array[int] = [2, 3, 4, 6]
var universo: Array[String] = []  # todas as palavras possíveis de 5 a 7 letras
var rng:= RandomNumberGenerator.new()
var limiteDescricao:= 0           # 0 = sem limite; senão, máximo de caracteres de descricaoCurta()


func _init(alf: Array[String], semente: int) -> void:
	alfabeto = alf.duplicate()
	rng.seed = semente
	_gerarUniverso()


func _gerarUniverso() -> void:
	universo.clear()
	var atuais: Array[String] = [""]
	for tam in range(1, COMPRIMENTO_MAX + 1):
		var proximas: Array[String] = []
		for p in atuais:
			for s in alfabeto:
				proximas.append(p + s)
		atuais = proximas
		if tam >= COMPRIMENTO_MIN:
			universo.append_array(atuais)


# ===================== FAMÍLIAS =====================
# Cada uma devolve [TabelaAFD, predicado]. O predicado completa "Palavras que ...".

func comecaCom(w: String) -> Array:
	var n:= w.length()
	# estados 0..n: quanto do prefixo já foi lido; n+1: poço
	var ehFinal:= func(i: int) -> bool: return i == n
	var prox:= func(i: int, s: String) -> int:
		if i == n:
			return n
		if i < n and s == w[i]:
			return i + 1
		return n + 1
	return [TabelaAFD.criar(alfabeto, n + 2, ehFinal, prox), "começam com %s" % w]


func terminaCom(w: String) -> Array:
	var n:= w.length()
	# estado i: o fim do que foi lido coincide com os i primeiros símbolos de w
	var ehFinal:= func(i: int) -> bool: return i == n
	var prox:= func(i: int, s: String) -> int: return _maiorBorda(w, w.left(i) + s)
	return [TabelaAFD.criar(alfabeto, n + 1, ehFinal, prox), "terminam com %s" % w]


func contem(w: String) -> Array:
	var n:= w.length()
	# igual ao terminaCom, mas quando w aparece o estado n vira absorvente
	var ehFinal:= func(i: int) -> bool: return i == n
	var prox:= func(i: int, s: String) -> int:
		if i == n:
			return n
		return _maiorBorda(w, w.left(i) + s)
	return [TabelaAFD.criar(alfabeto, n + 1, ehFinal, prox), "contêm %s" % w]


func contagemMod(x: String, m: int, r: int) -> Array:
	# estado i: quantos x foram lidos, módulo m
	var ehFinal:= func(i: int) -> bool: return i == r
	var prox:= func(i: int, s: String) -> int: return (i + 1) % m if s == x else i
	var texto:= ""
	if m == 2:
		texto = "têm número %s de %s" % ["par" if r == 0 else "ímpar", x]
	else:
		texto = "têm número de %s com resto %d na divisão por %d" % [x, r, m]
	return [TabelaAFD.criar(alfabeto, m, ehFinal, prox), texto]


func comprimentoPar(par: bool) -> Array:
	var alvo:= 0 if par else 1
	var ehFinal:= func(i: int) -> bool: return i == alvo
	var prox:= func(i: int, _s: String) -> int: return (i + 1) % 2
	return [TabelaAFD.criar(alfabeto, 2, ehFinal, prox), "têm comprimento %s" % ("par" if par else "ímpar")]


func kEsimoDoFim(k: int, x: String) -> Array:
	# estado = máscara dos k últimos símbolos (bit 1 = era x); bit k-1 = k-ésimo a partir do fim
	var mascara:= (1 << k) - 1
	var ehFinal:= func(i: int) -> bool: return (i >> (k - 1)) & 1 == 1
	var prox:= func(i: int, s: String) -> int: return ((i << 1) | (1 if s == x else 0)) & mascara
	return [TabelaAFD.criar(alfabeto, 1 << k, ehFinal, prox), "têm %s como %dº símbolo a partir do fim" % [x, k]]


func mesmasPontas() -> Array:
	# 0: nada lido; para cada símbolo j: 1+2j = começou com j e o último é j; 2+2j = começou com j, último diferente
	var ehFinal:= func(i: int) -> bool: return i > 0 and (i - 1) % 2 == 0
	var prox:= func(i: int, s: String) -> int:
		if i == 0:
			return 1 + 2 * alfabeto.find(s)
		var j:= (i - 1) / 2
		return 1 + 2 * j if s == alfabeto[j] else 2 + 2 * j
	return [TabelaAFD.criar(alfabeto, 1 + 2 * alfabeto.size(), ehFinal, prox), "começam e terminam com o mesmo símbolo"]


func peloMenos(x: String, k: int) -> Array:
	# estado i: quantos x já foram lidos, parando em k
	var ehFinal:= func(i: int) -> bool: return i == k
	var prox:= func(i: int, s: String) -> int: return mini(i + 1, k) if s == x else i
	return [TabelaAFD.criar(alfabeto, k + 1, ehFinal, prox), "têm pelo menos %d %s" % [k, x]]


func exatamente(x: String, k: int) -> Array:
	# estado i: quantos x já foram lidos; k+1: passou do limite (poço)
	var ehFinal:= func(i: int) -> bool: return i == k
	var prox:= func(i: int, s: String) -> int: return mini(i + 1, k + 1) if s == x else i
	return [TabelaAFD.criar(alfabeto, k + 2, ehFinal, prox), "têm exatamente %d %s" % [k, x]]


func semRepeticao() -> Array:
	# 0: nada lido; 1+j: último símbolo foi o j; o último estado é o poço
	var poco:= 1 + alfabeto.size()
	var ehFinal:= func(i: int) -> bool: return i != poco
	var prox:= func(i: int, s: String) -> int:
		if i == poco:
			return poco
		var j:= alfabeto.find(s)
		return poco if i == 1 + j else 1 + j
	return [TabelaAFD.criar(alfabeto, poco + 1, ehFinal, prox), "não têm dois símbolos iguais seguidos"]


func subsequencia(w: String) -> Array:
	# estado i: quantas letras de w já apareceram, na ordem (não precisam estar juntas)
	var n:= w.length()
	var ehFinal:= func(i: int) -> bool: return i == n
	var prox:= func(i: int, s: String) -> int: return i + 1 if i < n and s == w[i] else i
	var letras:= ", ".join(w.split(""))
	return [TabelaAFD.criar(alfabeto, n + 1, ehFinal, prox), "contêm as letras %s nessa ordem, mesmo que separadas" % letras]


func kEsimoDoInicio(k: int, x: String) -> Array:
	# 0..k-1: quantos símbolos já foram lidos; k: o k-ésimo era x (aceita); k+1: não era (poço)
	var ehFinal:= func(i: int) -> bool: return i == k
	var prox:= func(i: int, s: String) -> int:
		if i >= k:
			return i
		if i == k - 1:
			return k if s == x else k + 1
		return i + 1
	return [TabelaAFD.criar(alfabeto, k + 2, ehFinal, prox), "têm %s como %dº símbolo, contando do início" % [x, k]]


func emOrdem(ordem: Array[String]) -> Array:
	# estado j: já estamos no bloco do símbolo ordem[j]; último estado: poço
	var poco:= ordem.size()
	var ehFinal:= func(i: int) -> bool: return i != poco
	var prox:= func(i: int, s: String) -> int:
		if i == poco:
			return poco
		var p:= ordem.find(s)
		return p if p >= i else poco
	var partes: Array[String] = []
	for i in range(ordem.size() - 1):
		partes.append("todos os %s antes de todos os %s" % [ordem[i], ordem[i + 1]])
	return [TabelaAFD.criar(alfabeto, poco + 1, ehFinal, prox), "têm " + ", e ".join(PackedStringArray(partes))]


func todoSeguidoDe(x: String, y: String) -> Array:
	# 0: tudo certo; 1: acabou de ler x e precisa de y; 2: poço
	var ehFinal:= func(i: int) -> bool: return i == 0
	var prox:= func(i: int, s: String) -> int:
		if i == 2:
			return 2
		if i == 1:
			return 0 if s == y else 2
		return 1 if s == x else 0
	return [TabelaAFD.criar(alfabeto, 3, ehFinal, prox), "têm todo %s seguido imediatamente de %s" % [x, y]]


# maior k tal que os k primeiros símbolos de w são o final de texto
static func _maiorBorda(w: String, texto: String) -> int:
	for k in range(mini(w.length(), texto.length()), -1, -1):
		if texto.ends_with(w.left(k)):
			return k
	return 0


# ===================== MEDIÇÃO =====================

func avaliar(t: TabelaAFD, predicado: String) -> Linguagem:
	var minimo:= t.minimizar()
	var l:= Linguagem.new()
	l.predicado = predicado
	l.tabela = minimo
	var vivos:= minimo.estadosVivos()
	l.estados = vivos.size()
	for e in vivos:
		for s in alfabeto:
			if vivos.has(minimo.delta[e][s]):
				l.transicoes += 1
	l.nivel = nivelDe(l.estados)
	l.letras = alfabeto.duplicate()
	l.universo = universo
	return l


func nivelDe(estados: int) -> int:
	for i in limitesNivel.size():
		if estados <= limitesNivel[i]:
			return i + 1
	return limitesNivel.size() + 1


# Classifica o universo inteiro de uma vez, na mesma ordem em que ele foi montado:
# cada palavra reaproveita o estado do prefixo, então anda só um símbolo por palavra.
# -1 = estado morto (faltou transição; a palavra é rejeitada).
func _classificar(t: TabelaAFD) -> PackedByteArray:
	var r:= PackedByteArray()
	r.resize(universo.size())
	var estados:= PackedInt32Array([t.inicial])
	var i:= 0
	for tam in range(1, COMPRIMENTO_MAX + 1):
		var proximos:= PackedInt32Array()
		proximos.resize(estados.size() * alfabeto.size())
		var k:= 0
		for e in estados:
			for s in alfabeto:
				proximos[k] = t.delta[e].get(s, -1) if e >= 0 else -1
				k += 1
		estados = proximos
		if tam >= COMPRIMENTO_MIN:
			for e in estados:
				r[i] = 1 if e >= 0 and t.finais[e] else 0
				i += 1
	return r


# ===================== SORTEIO =====================

func gerar(nivelMin: int, nivelMax: int) -> Linguagem:
	for tentativa in TENTATIVAS:
		var l:= _sortear(nivelMin, nivelMax)
		if l == null:
			continue
		var n:= l.quantasAceitas()
		if n < MIN_PALAVRAS or universo.size() - n < MIN_PALAVRAS:
			continue
		return l
	push_warning("GeradorLinguagens: nenhuma linguagem entre os níveis %d e %d." % [nivelMin, nivelMax])
	return null


func _sortear(nivelMin: int, nivelMax: int) -> Linguagem:
	var tipo:= rng.randi_range(0, 8)
	if tipo <= 3:
		var base:= _baseAleatoria()
		return _filtrar(avaliar(base[0], base[1]), nivelMin, nivelMax)
	if tipo == 4:
		var negada:= _baseAleatoria()
		return _filtrar(avaliar(negada[0].complemento(), "não " + negada[1]), nivelMin, nivelMax)

	var a:= _baseAleatoria()
	var b:= _baseAleatoria()
	var modoE:= tipo <= 6
	var l:= _filtrar(avaliar(a[0].produto(b[0], modoE), "%s %s %s" % [a[1], "e" if modoE else "ou", b[1]]), nivelMin, nivelMax)
	if l == null:
		return null
	# combinação redundante: igual a uma das partes (ex.: "começam com a e começam com ab")
	if l.aceitas == _classificar(a[0]) or l.aceitas == _classificar(b[0]):
		return null
	return l


# descarta pelo nível e pelo tamanho do texto ANTES da parte cara (classificar o universo)
func _filtrar(l: Linguagem, nivelMin: int, nivelMax: int) -> Linguagem:
	if l.nivel < nivelMin or l.nivel > nivelMax:
		return null
	if limiteDescricao > 0 and l.descricaoCurta().length() > limiteDescricao:
		return null
	l.aceitas = _classificar(l.tabela)
	return l


func _baseAleatoria() -> Array:
	match rng.randi_range(0, 13):
		0:
			return comecaCom(_palavraAleatoria(rng.randi_range(1, 3)))
		1:
			return terminaCom(_palavraAleatoria(rng.randi_range(1, 3)))
		2:
			return contem(_palavraAleatoria(rng.randi_range(1, 3)))
		3:
			var m:= rng.randi_range(2, 3)
			return contagemMod(_simboloAleatorio(), m, rng.randi_range(0, m - 1))
		4:
			return comprimentoPar(rng.randi() % 2 == 0)
		5:
			return kEsimoDoFim(rng.randi_range(2, 3), _simboloAleatorio())
		6:
			return mesmasPontas()
		7:
			return peloMenos(_simboloAleatorio(), rng.randi_range(2, 3))
		8:
			return exatamente(_simboloAleatorio(), rng.randi_range(1, 3))
		9:
			return semRepeticao()
		10:
			return subsequencia(_palavraAleatoria(rng.randi_range(2, 3)))
		11:
			return kEsimoDoInicio(rng.randi_range(2, 4), _simboloAleatorio())
		12:
			return emOrdem(_embaralhar(alfabeto))
		_:
			var x:= _simboloAleatorio()
			var y:= _simboloAleatorio()
			while y == x:
				y = _simboloAleatorio()
			return todoSeguidoDe(x, y)


func _simboloAleatorio() -> String:
	return alfabeto[rng.randi() % alfabeto.size()]


func _palavraAleatoria(tamanho: int) -> String:
	var w:= ""
	for i in tamanho:
		w += _simboloAleatorio()
	return w


# embaralha usando o rng da semente (o shuffle() do Godot ignora a semente)
func _embaralhar(lista: Array[String]) -> Array[String]:
	var r: Array[String] = lista.duplicate()
	for i in range(r.size() - 1, 0, -1):
		var j:= rng.randi_range(0, i)
		var tmp: String = r[i]
		r[i] = r[j]
		r[j] = tmp
	return r
