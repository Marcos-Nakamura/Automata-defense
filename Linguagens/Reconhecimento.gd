extends Node

signal respostasMudaram
signal linguagemRevelada(indice: int)

var banco = null                      # BancoFase da fase atual; null = fase sem linguagens
var linguagens: Array[Linguagem] = [] # todas as linguagens da fase (geradas antes)
var reveladas:= 0                     # quantas o jogador já conhece (as primeiras da lista)
var letras: Array[String] = []        # o alfabeto da fase
var _cache:= {}                       # chip (AutomatoAFD) -> PackedByteArray


func _ready() -> void:
	InventarioChips.alterado.connect(_recalcular)
	InventarioChips.editado.connect(_recalcular)
	InventarioChips.removido.connect(_recalcular)


# iniciais: quantas linguagens já começam reveladas (-1 = todas)
func configurar(b, l: Array[Linguagem] = [], alfabeto: Array[String] = [], iniciais:= -1) -> void:
	banco = b
	linguagens = l
	letras = alfabeto.duplicate()
	reveladas = l.size() if iniciais < 0 else clampi(iniciais, 0, l.size())
	_recalcular()


# revela a próxima linguagem; o painel e o resto do jogo ouvem o sinal
func revelar() -> void:
	if reveladas >= linguagens.size():
		return
	reveladas += 1
	linguagemRevelada.emit(reveladas - 1)


# o texto das linguagens já reveladas, na ordem (L1, L2...)
func textos() -> Array[String]:
	var t: Array[String] = []
	for k in reveladas:
		t.append(linguagens[k].descricaoCurta())
	return t


func _recalcular() -> void:
	_cache.clear()
	if banco == null:
		return
	for c in InventarioChips.chips:
		_cache[c] = banco.vetorDoChip(c)
	respostasMudaram.emit()


func vetorDe(chip: AutomatoAFD) -> PackedByteArray:
	if not _cache.has(chip):
		_cache[chip] = banco.vetorDoChip(chip)
	return _cache[chip]
