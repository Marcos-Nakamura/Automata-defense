extends Node

signal respostasMudaram

var banco: BancoPalavras = null
var _cache:= {}                 # chip (AutomatoAFD) -> PackedByteArray


func _ready() -> void:
	InventarioChips.alterado.connect(_recalcular)
	InventarioChips.editado.connect(_recalcular)
	InventarioChips.removido.connect(_recalcular)


func configurar(b: BancoPalavras) -> void:
	banco = b
	_recalcular()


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
