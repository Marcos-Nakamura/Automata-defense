extends Node

const CENA_CONFIRMACAO:= preload("res://confirmacao.tscn")

signal alterado
signal editado
signal removido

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

func torresCom(chip: AutomatoAFD) -> int:
	var n:= 0
	for t in get_tree().get_nodes_in_group("torres"):
		if t.temChip(chip):
			n += 1
	return n

func remover(chip: AutomatoAFD) -> void:
	if not chips.has(chip):
		return
	for t in get_tree().get_nodes_in_group("torres"):
		t.tirarChip(chip)
	chips.erase(chip)
	removido.emit()


func pedirRemocao(chip: AutomatoAFD) -> Confirmacao:
	var n:= torresCom(chip)
	var texto:= 'Deseja apagar o chip: "%s"?' % chip.nome
	if n > 0:
		texto += "\nEle será removido de %d torre%s." % [n, "" if n == 1 else "s"]
	
	var estavaPausada:= get_tree().paused
	var popup: Confirmacao = CENA_CONFIRMACAO.instantiate()
	popup.mensagem = texto
	popup.respondido.connect(func(confirmou: bool):
		get_tree().paused = estavaPausada
		if confirmou:
			remover(chip))
	get_tree().root.add_child(popup)
	get_tree().paused = true
	return popup














	
