extends RefCounted
class_name GeradorFase

# Gera as linguagens de uma fase. Cada linguagem considera só algumas letras
# do alfabeto inteiro; palavras com outras letras ela rejeita.

const MIN_LETRAS:= 3
const MAX_LETRAS:= 4
const MAX_CARACTERES:= 100        # descrição inteira, contando as letras
const MIN_EXCLUSIVAS:= 60         # palavras que só uma aceita, entre cada par de linguagens
const TENTATIVAS_LETRAS:= 40      # conjuntos de letras testados por linguagem
const TENTATIVAS_POR_LETRAS:= 10  # linguagens sorteadas em cada conjunto

var alfabeto: Array[String] = []
var sobreposicao:= 0.4            # chance de cada letra repetir uma já usada por outra linguagem
var rng:= RandomNumberGenerator.new()


func _init(alf: Array[String], semente: int, sobrepor:= 0.4) -> void:
	alfabeto = alf.duplicate()
	sobreposicao = sobrepor
	rng.seed = semente


# uma linguagem para cada faixa de nível (x = mínimo, y = máximo); lista vazia se não conseguiu
func gerar(faixas: Array[Vector2i]) -> Array[Linguagem]:
	var linguagens: Array[Linguagem] = []
	for k in faixas.size():
		var l:= _gerarUma(linguagens, faixas[k].x, faixas[k].y)
		if l == null:
			push_warning("GeradorFase: não achei a linguagem %d de %d." % [k + 1, faixas.size()])
			return []
		linguagens.append(l)
	return linguagens


func _gerarUma(existentes: Array[Linguagem], nivelMin: int, nivelMax: int) -> Linguagem:
	for tentativa in TENTATIVAS_LETRAS:
		var letras:= _sortearLetras(existentes)
		var gerador:= GeradorLinguagens.new(letras, rng.randi())
		gerador.limiteDescricao = MAX_CARACTERES
		for t in TENTATIVAS_POR_LETRAS:
			var l:= gerador.gerar(nivelMin, nivelMax)
			if l == null:
				break
			if _compativel(l, existentes):
				return l
	return null


func _sortearLetras(existentes: Array[Linguagem]) -> Array[String]:
	var quantas:= mini(rng.randi_range(MIN_LETRAS, MAX_LETRAS), alfabeto.size())

	var usadas: Array[String] = []
	for l in existentes:
		for s in l.letras:
			if not usadas.has(s):
				usadas.append(s)

	var letras: Array[String] = []
	while letras.size() < quantas:
		var s: String
		if not usadas.is_empty() and rng.randf() < sobreposicao:
			s = usadas[rng.randi() % usadas.size()]
		else:
			s = alfabeto[rng.randi() % alfabeto.size()]
		if not letras.has(s):
			letras.append(s)
	letras.sort()
	return letras


# cada linguagem nova precisa ter palavras que só ela aceita, e as outras também
func _compativel(nova: Linguagem, existentes: Array[Linguagem]) -> bool:
	for e in existentes:
		if _exclusivas(nova, e) < MIN_EXCLUSIVAS or _exclusivas(e, nova) < MIN_EXCLUSIVAS:
			return false
	return true


# quantas palavras "a" aceita e "b" não (para assim que chegar ao mínimo)
func _exclusivas(a: Linguagem, b: Linguagem) -> int:
	var n:= 0
	for i in a.universo.size():
		if a.aceitas[i] == 1 and not b.tabela.aceita(a.universo[i]):
			n += 1
			if n >= MIN_EXCLUSIVAS:
				break
	return n
