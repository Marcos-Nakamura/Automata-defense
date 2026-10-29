extends Node

signal alterado
signal editado

var chips: Array[AutomatoAFD] = []

func adicionar(chip: AutomatoAFD) -> void:
	chips.append(chip)
	alterado.emit()

func notificarEdicao() -> void:
	editado.emit()


func nomeExiste(nome: String, ignorar: AutomatoAFD = null) -> bool:
	for c in chips:
		if c == ignorar:
			continue
		if c.nome.to_lower() == nome.to_lower():
			return true
	return false

func nomeAutomatico() -> String:
	var n:= 1
	while nomeExiste("chip %d" % n):
		n+= 1
	return "chip %d" % n
