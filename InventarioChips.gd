extends Node

const CENA_CONFIRMACAO:= preload("res://confirmacao.tscn")
const TEXTURA_CONFIRMAR:= preload("res://Sprites/Assets Chips/Confirmar.png")

signal alterado
signal editado
signal removido

var chips: Array[AutomatoAFD] = []

func adicionar(chip: AutomatoAFD) -> void:
	chips.append(chip)
	alterado.emit()

# cada partida começa sem chips
func limpar() -> void:
	chips.clear()
	removido.emit()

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

# torres com o chip, da mais antiga para a mais nova
func torresDe(chip: AutomatoAFD) -> Array:
	return get_tree().get_nodes_in_group("torres").filter(
			func(t): return not t.is_queued_for_deletion() and t.temChip(chip))

func torresCom(chip: AutomatoAFD) -> int:
	return torresDe(chip).size()

func remover(chip: AutomatoAFD) -> void:
	if not chips.has(chip):
		return
	for t in torresDe(chip):
		t.tirarChip(chip)                  # a torre devolve 75% do que pagou
	chips.erase(chip)
	removido.emit()


# o que acontece se o chip passar a custar "novoCusto":
# as torres mais antigas pagam primeiro; as que não couberem no dinheiro perdem o chip
func planoDeEdicao(chip: AutomatoAFD, novoCusto: int) -> Dictionary:
	var pagam: Array = []
	var perdem: Array = []
	var total:= 0
	for t in torresDe(chip):
		var diferenca: int = novoCusto - t.valorPagoPor(chip)
		if diferenca > 0 and not Economia.podePagar(total + diferenca):
			perdem.append(t)
			continue
		pagam.append(t)
		total += maxi(diferenca, 0)
	return {"pagam": pagam, "perdem": perdem, "total": total}


func aplicarEdicao(chip: AutomatoAFD, novo: AutomatoAFD) -> void:
	var novoCusto:= novo.custo()
	var plano:= planoDeEdicao(chip, novoCusto)
	for t in plano.pagam:
		t.ajustarPagamento(chip, novoCusto)
	for t in plano.perdem:
		t.tirarChip(chip)
	chip.receberDe(novo)
	notificarEdicao()


# salva a edição. Se não houver nada a cobrar, salva na hora e devolve null;
# senão devolve a confirmação aberta (cancelar não salva nada)
func pedirEdicao(chip: AutomatoAFD, novo: AutomatoAFD) -> Confirmacao:
	var plano:= planoDeEdicao(chip, novo.custo())
	var n: int = plano.perdem.size()
	if plano.total == 0 and n == 0:
		aplicarEdicao(chip, novo)
		return null

	var texto:= "O chip agora custa %d bits." % novo.custo()
	if plano.total > 0:
		texto += "\nVocê paga %d bits." % plano.total
	if n > 0:
		texto += "\n%d torre%s sem bits: perde%s o chip." % [n, "" if n == 1 else "s", "" if n == 1 else "m"]

	return _abrirConfirmacao(texto, func(): aplicarEdicao(chip, novo), TEXTURA_CONFIRMAR)


func pedirRemocao(chip: AutomatoAFD) -> Confirmacao:
	var torres:= torresDe(chip)
	var n:= torres.size()
	var texto:= 'Deseja apagar o chip: "%s"?' % chip.nome
	if n > 0:
		var volta:= 0
		for t in torres:
			volta += Economia.devolucao(t.valorPagoPor(chip))
		texto += "\nEle será removido de %d torre%s." % [n, "" if n == 1 else "s"]
		texto += "\nVoltam %d bits." % volta

	return _abrirConfirmacao(texto, func(): remover(chip))


func _abrirConfirmacao(texto: String, aoConfirmar: Callable, textura: Texture2D = null) -> Confirmacao:
	var popup: Confirmacao = CENA_CONFIRMACAO.instantiate()
	popup.mensagem = texto
	popup.texturaConfirmar = textura
	popup.respondido.connect(func(confirmou: bool):
		Tempo.retomar("confirmacao")
		if confirmou:
			aoConfirmar.call())
	get_tree().root.add_child(popup)
	Tempo.pausar("confirmacao")
	return popup
