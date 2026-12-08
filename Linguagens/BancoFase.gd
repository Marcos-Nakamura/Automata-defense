extends RefCounted
class_name BancoFase

# As palavras que inimigos e civis podem carregar numa fase.
# Cada palavra tem um id (a posição dela em "palavras"); o inimigo carrega o id.

const COMPRIMENTO_MIN:= 5
const COMPRIMENTO_MAX:= 7
const MAX_LINGUAGENS:= 8          # a máscara guarda uma linguagem por bit de um byte

var palavras: Array[String] = []
var mascara:= PackedByteArray()      # por palavra: bit k ligado = a linguagem k aceita; 0 = civil
var porLinguagem: Array = []         # porLinguagem[k] = ids das palavras sorteadas para a linguagem k
var civis: Array[int] = []           # ids das palavras de civis
var rng:= RandomNumberGenerator.new()

var _linguagens: Array[Linguagem] = []
var _idDaPalavra:= {}                # palavra -> id


# quantidade: quantas palavras sortear para cada linguagem e para os civis
# propDificeis: fração dos civis feitos só com letras que alguma linguagem usa
func _init(linguagens: Array[Linguagem], alfabeto: Array[String], quantidade: int, semente: int, propDificeis:= 0.5) -> void:
	rng.seed = semente
	_linguagens = linguagens
	if linguagens.size() > MAX_LINGUAGENS:
		push_error("BancoFase: no máximo %d linguagens." % MAX_LINGUAGENS)

	# 1) inimigos: até "quantidade" palavras aceitas por cada linguagem
	for l in linguagens:
		var candidatas: Array[String] = []
		for i in l.universo.size():
			if l.aceitas[i] == 1:
				candidatas.append(l.universo[i])
		var ids: Array[int] = []
		for p in _sortearAte(candidatas, quantidade):
			ids.append(_registrar(p))
		porLinguagem.append(ids)

	# 2) civis: palavras do alfabeto inteiro que nenhuma linguagem aceita
	var usadas: Array[String] = []
	for l in linguagens:
		for s in l.letras:
			if not usadas.has(s):
				usadas.append(s)

	var tentativas:= 0
	while civis.size() < quantidade and tentativas < quantidade * 30:
		tentativas += 1
		var dificil:= rng.randf() < propDificeis
		var p:= _palavraAleatoria(usadas if dificil else alfabeto)
		if _idDaPalavra.has(p) or _mascaraDe(p) != 0:
			continue
		civis.append(_registrar(p))


func _mascaraDe(p: String) -> int:
	var bits:= 0
	for k in _linguagens.size():
		if _linguagens[k].tabela.aceita(p):
			bits |= 1 << k
	return bits


# põe a palavra no banco (uma vez só, mesmo se sorteada para duas linguagens)
func _registrar(p: String) -> int:
	if _idDaPalavra.has(p):
		return _idDaPalavra[p]
	palavras.append(p)
	mascara.append(_mascaraDe(p))
	_idDaPalavra[p] = palavras.size() - 1
	return palavras.size() - 1


func _palavraAleatoria(letras: Array[String]) -> String:
	var tamanho:= rng.randi_range(COMPRIMENTO_MIN, COMPRIMENTO_MAX)
	var p:= ""
	for i in tamanho:
		p += letras[rng.randi() % letras.size()]
	return p


# até n itens sorteados da lista, sem repetir (Fisher-Yates parcial com o rng da semente)
func _sortearAte(lista: Array, n: int) -> Array:
	var copia:= lista.duplicate()
	var total:= mini(n, copia.size())
	for i in total:
		var j:= rng.randi_range(i, copia.size() - 1)
		var tmp = copia[i]
		copia[i] = copia[j]
		copia[j] = tmp
	return copia.slice(0, total)


func ehCivil(id: int) -> bool:
	return mascara[id] == 0


# Sorteia a palavra da próxima entidade. propCivis: fração de civis (0 a 1).
# quantas: só as "quantas" primeiras linguagens (as reveladas) geram inimigos; -1 = todas.
# Os inimigos se dividem igualmente entre essas linguagens.
func sortearEntidade(propCivis: float, quantas:= -1) -> int:
	if not civis.is_empty() and rng.randf() < propCivis:
		return civis[rng.randi() % civis.size()]
	var n:= porLinguagem.size() if quantas < 0 else clampi(quantas, 1, porLinguagem.size())
	var lista: Array = porLinguagem[rng.randi() % n]
	return lista[rng.randi() % lista.size()]


# Respostas prontas de um chip: 1 = aceita a palavra daquele id.
# Calculado só em momentos controlados (início de fase, chip salvo), nunca durante a onda.
func vetorDoChip(chip: AutomatoAFD) -> PackedByteArray:
	var v:= PackedByteArray()
	v.resize(palavras.size())
	for id in palavras.size():
		v[id] = 1 if chip.aceita(palavras[id]) else 0
	return v
