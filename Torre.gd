extends Node2D
class_name Torre

signal chipsAlterados

var dados: dadosTorre
var celula: Vector2i
var chips: Array[AutomatoAFD] = []

func configurar(d: dadosTorre, c: Vector2i) ->void:
	dados =  d
	celula = c
	add_to_group("torres")
	_ajustarSlots()

func _ajustarSlots() -> void:
	while chips.size() < capacidade():
		chips.append(null)

func capacidade () -> int:
	if dados == null:
		return 0
	return dados.capacidadeChips

func temChip(chip: AutomatoAFD) -> bool:
	return chip != null and chips.has(chip)

func slotLivre() -> int:
	for i in range(chips.size()):
		if chips[i] == null:
			return i
	return -1

func estaCheia() -> bool:
	return slotLivre() == -1

func podeReceber(chip: AutomatoAFD) -> bool:
	return chip != null and not temChip(chip) and not estaCheia()


func colocarNoSlot(chip: AutomatoAFD, slot:int) -> bool:
	if chip == null or slot < 0  or slot >= chips.size():
		return false
	if chips[slot] != null or temChip(chip):
		return false
	chips[slot] = chip
	chipsAlterados.emit()
	return true

func colocar(chip: AutomatoAFD) -> bool:
	return colocarNoSlot(chip,slotLivre())

func tirarDoSlot(slot: int) -> AutomatoAFD:
	if slot < 0 or slot >= chips.size():
		return null
	
	var c:= chips[slot]
	
	if c == null:
		return null
	
	chips[slot] = null
	chipsAlterados.emit()
	return c

func tirarChip(chip: AutomatoAFD) -> bool:
	var i:= chips.find(chip)
	if i == -1:
		return false
	tirarDoSlot(i)
	return true


func aceita(palavra: String) -> bool:
	for c in chips:
		if c != null and c.aceita(palavra):
			return true
	return false
















	
