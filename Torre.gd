extends Node2D
class_name Torre

signal chipsAlterados
signal registroMudou

const TOLERANCIA_MIRA:= 5.0                    # graus de erro aceitos para atirar
const STUN_POR_ERRO:= 0.5                      # segundos a mais a cada civil atingido
const NIVEL_MAXIMO:= 8                         # 8 x 0,5 = 4 s
const TEMPO_PARA_ACALMAR:= 20.0                # segundos sem errar para descer um nível
const REGISTRO_MAXIMO:= 5
const COR_ATORDOADA:= Color(1, 0.4, 0.4)
const COR_ATORDOADA_CLARA:= Color(1, 0.75, 0.75)

var alvo: Inimigo
var _disparou:= false                          # já atirou neste alvo
var dados: dadosTorre
var celula: Vector2i
var chips: Array[AutomatoAFD] = []
var pagos: Array[int] = []                     # bits pagos pelo chip de cada slot
var _recarga:= 0.0
var _vetor:= PackedByteArray()                 # OU das respostas dos chips desta torre
var _vetorValido:= false
var registro: Array[Dictionary] = []           # civis atingidos, o mais novo primeiro
var nivelErro:= 0
var _atordoada:= 0.0                           # segundos que ainda faltam
var _semErro:= 0.0

@onready var base: Sprite2D = $Base
@onready var canhao: Sprite2D = $Canhao

func configurar(d: dadosTorre, c: Vector2i) ->void:
	dados =  d
	celula = c
	add_to_group("torres")
	_ajustarSlots()
	chipsAlterados.connect(_aoMudarChips)
	Reconhecimento.respostasMudaram.connect(_aoMudarChips)

func _ajustarSlots() -> void:
	while chips.size() < capacidade():
		chips.append(null)
		pagos.append(0)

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
	return chip != null and not temChip(chip) and not estaCheia() \
			and Economia.podePagar(chip.custo())


func colocarNoSlot(chip: AutomatoAFD, slot:int) -> bool:
	if chip == null or slot < 0  or slot >= chips.size():
		return false
	if chips[slot] != null or temChip(chip):
		return false
	var preco:= chip.custo()
	if not Economia.pagar(preco):
		return false
	chips[slot] = chip
	pagos[slot] = preco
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
	
	Economia.receber(Economia.devolucao(pagos[slot]))
	chips[slot] = null
	pagos[slot] = 0
	chipsAlterados.emit()
	return c

func tirarChip(chip: AutomatoAFD) -> bool:
	var i:= chips.find(chip)
	if i == -1:
		return false
	tirarDoSlot(i)
	return true

# quanto esta torre pagou por este chip (0 se não o tem)
func valorPagoPor(chip: AutomatoAFD) -> int:
	var i:= chips.find(chip)
	return pagos[i] if i != -1 else 0

# o chip foi editado: cobra ou devolve a diferença para o novo preço
func ajustarPagamento(chip: AutomatoAFD, novoCusto: int) -> void:
	var i:= chips.find(chip)
	if i == -1:
		return
	var diferenca:= novoCusto - pagos[i]
	if diferenca > 0 and not Economia.pagar(diferenca):
		return
	if diferenca < 0:
		Economia.receber(-diferenca)
	pagos[i] = novoCusto

# preço da torre mais o que foi pago pelos chips instalados
func valorInvestido() -> int:
	var total:= dados.cost
	for v in pagos:
		total += v
	return total


func aceita(palavra: String) -> bool:
	for c in chips:
		if c != null and c.aceita(palavra):
			return true
	return false

# um chip entrou, saiu ou foi editado
func _aoMudarChips() -> void:
	_vetorValido = false
	_conferirConserto()


func atordoada() -> bool:
	return _atordoada > 0.0

# quanto dura o atordoamento no nível atual
func duracaoStun() -> float:
	return nivelErro * STUN_POR_ERRO

# o projétil desta torre acertou um civil
func atingiuCivil(palavra: String) -> void:
	var culpados: Array[String] = []
	for c in chips:
		if c != null and c.aceita(palavra):
			culpados.append(c.nome)
	if culpados.is_empty():                     # o chip foi consertado com o tiro no ar
		return
	nivelErro = mini(nivelErro + 1, NIVEL_MAXIMO)
	_atordoada = duracaoStun()
	_semErro = 0.0
	registro.push_front({"palavra": palavra, "chips": ", ".join(culpados)})
	if registro.size() > REGISTRO_MAXIMO:
		registro.pop_back()
	_pintarStun()
	registroMudou.emit()

# há chip na torre e nenhum aceita mais os civis registrados: perdoa tudo
func _conferirConserto() -> void:
	if registro.is_empty() or chips.count(null) == chips.size():
		return
	for r in registro:
		if aceita(r.palavra):
			return
	registro.clear()
	nivelErro = 0
	_atordoada = 0.0
	_pintarStun()
	registroMudou.emit()

func _passarTempo(delta: float) -> void:
	if _atordoada > 0.0:
		_atordoada -= delta
		_pintarStun()
	if nivelErro > 0:
		_semErro += delta
		if _semErro >= TEMPO_PARA_ACALMAR:
			_semErro = 0.0
			nivelErro -= 1
			registroMudou.emit()

# pisca em vermelho enquanto atordoada. Pinta os sprites, não a torre:
# o arrasto de chips usa a cor da torre inteira
func _pintarStun() -> void:
	var cor:= Color.WHITE
	if atordoada():
		cor = COR_ATORDOADA if int(_atordoada * 8.0) % 2 == 0 else COR_ATORDOADA_CLARA
	base.modulate = cor
	canhao.modulate = cor


func _montarVetor() -> void:
	_vetor = PackedByteArray()
	_vetor.resize(Reconhecimento.banco.palavras.size())   # começa tudo 0
	for c in chips:
		if c == null:
			continue
		var v:= Reconhecimento.vetorDe(c)
		for id in v.size():
			if v[id] == 1:
				_vetor[id] = 1
	_vetorValido = true


func reconhece(idPalavra: int) -> bool:
	if Reconhecimento.banco == null:
		return true                            # fase sem linguagens: comportamento antigo
	if idPalavra < 0:
		return false
	if not _vetorValido:
		_montarVetor()
	return _vetor[idPalavra] == 1

func alcance() -> float:
	return dados.alcance if dados != null else 0.0

func pronta() -> bool:
	return _recarga <= 0.0 and dados != null and dados.cenaProjetil != null

func _process(delta: float) -> void:
	if _recarga > 0.0:
		_recarga -= delta

	_passarTempo(delta)
	if atordoada():                             # não gira nem atira
		return

	if not alvoValido():
		return

	var angulo:= (alvo.global_position - global_position).angle()
	var passo:= deg_to_rad(dados.velocidadeRotacao) * delta
	canhao.rotation = rotate_toward(canhao.rotation, angulo, passo)

	var alinhado:= absf(angle_difference(canhao.rotation, angulo)) <= deg_to_rad(TOLERANCIA_MIRA)
	if pronta() and not _disparou and alinhado:
		_disparar()


func definirAlvo(a: Inimigo) -> void:
	alvo = a
	_disparou = false


func soltarAlvo() -> void:
	alvo = null
	_disparou = false


# o alvo existe, está vivo, e nenhuma outra torre atirou nele
func alvoValido() -> bool:
	if not is_instance_valid(alvo) or alvo._chegou:
		return false
	if not reconhece(alvo.idPalavra):
		return false
	return _disparou or not alvo.alvejado

# o projétil sai da ponta do cano
func _disparar() -> void:
	_recarga = 1.0 / maxf(dados.cadencia, 0.01)
	_disparou = true
	alvo.alvejado = true
	var p: Projetil = dados.cenaProjetil.instantiate()
	p.torre = self
	p.alvo = alvo
	get_parent().add_child(p)
	p.global_position = global_position + Vector2.from_angle(canhao.rotation) * 8.0	
