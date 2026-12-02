extends RefCounted
class_name BancoPalavras

# As palavras que inimigos e civis podem carregar numa fase.
# Cada palavra tem um id (a posição dela em "palavras"); o inimigo carrega o id.

var palavras: Array[String] = []
var mascara:= PackedByteArray()      # por palavra: bit k ligado = a linguagem k aceita; 0 = civil
var porLinguagem: Array = []         # porLinguagem[k] = ids das palavras sorteadas para a linguagem k
var civis: Array[int] = []           # ids das palavras de civis
var rng:= RandomNumberGenerator.new()

var _idDoUniverso:= {}               # posição no universo do gerador -> id no banco


# quantidade: quantas palavras sortear para cada linguagem e para os civis
func _init(gerador: GeradorLinguagens, linguagens: Array[Linguagem], quantidade: int, semente: int) -> void:
	rng.seed = semente
	var universo:= gerador.universo

	# 1) separa o universo: quem cada linguagem aceita, e quem ninguém aceita
	var candidatos: Array = []
	for k in linguagens.size():
		candidatos.append([])
	var candidatosCivis: Array[int] = []
	for i in universo.size():
		var algum:= false
		for k in linguagens.size():
			if linguagens[k].aceitas[i] == 1:
				candidatos[k].append(i)
				algum = true
		if not algum:
			candidatosCivis.append(i)

	# 2) sorteia até "quantidade" de cada grupo
	for k in linguagens.size():
		var ids: Array[int] = []
		for i in _sortearAte(candidatos[k], quantidade):
			ids.append(_registrar(i, universo, linguagens))
		porLinguagem.append(ids)
	for i in _sortearAte(candidatosCivis, quantidade):
		civis.append(_registrar(i, universo, linguagens))


# põe a palavra no banco (uma vez só, mesmo se sorteada para duas linguagens)
func _registrar(i: int, universo: Array[String], linguagens: Array[Linguagem]) -> int:
	if _idDoUniverso.has(i):
		return _idDoUniverso[i]
	var bits:= 0
	for k in linguagens.size():
		if linguagens[k].aceitas[i] == 1:
			bits |= 1 << k
	palavras.append(universo[i])
	mascara.append(bits)
	_idDoUniverso[i] = palavras.size() - 1
	return palavras.size() - 1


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
# Os inimigos se dividem igualmente entre as linguagens.
func sortearEntidade(propCivis: float) -> int:
	if not civis.is_empty() and rng.randf() < propCivis:
		return civis[rng.randi() % civis.size()]
	var lista: Array = porLinguagem[rng.randi() % porLinguagem.size()]
	return lista[rng.randi() % lista.size()]


# Respostas prontas de um chip: 1 = aceita a palavra daquele id.
# Calculado só em momentos controlados (início de fase, chip salvo), nunca durante a onda.
func vetorDoChip(chip: AutomatoAFD) -> PackedByteArray:
	var v:= PackedByteArray()
	v.resize(palavras.size())
	for id in palavras.size():
		v[id] = 1 if chip.aceita(palavras[id]) else 0
	return v
