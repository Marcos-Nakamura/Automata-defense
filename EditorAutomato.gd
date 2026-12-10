extends CanvasLayer
class_name EditorAutomato

const MODO_NENHUM:= 0
const MODO_ADICIONAR:= 1
const MODO_LIGAR:= 2
const MODO_REMOVER:= 3
const SEM_LIGACAO:= Vector2i(-1, -1)
const TAMANHO_NOME:=  12
const CANTO_LIGACAO:= Vector2(398, 225)      # canto inferior direito do painel de ligação (dentro da área)

signal fechado

@export var cenaEstadoVisual: PackedScene
@export var cenaBotaoSimbolo: PackedScene
@export var simbolosDisponiveis: Array[String] = ["a", "b", "c"]

@onready var areaMontagem: AreaMontagem = $Interface/AreaMontagem
@onready var addBtn: TextureButton = $Interface/TaskBar/addButton
@onready var ligaBtn: TextureButton = $Interface/TaskBar/ligaButton
@onready var removBtn: TextureButton = $Interface/TaskBar/removButton
@onready var salvaBtn: TextureButton = $Interface/TaskBar/salvaButton
@onready var painelEstado: Control = $Interface/PainelEstado
@onready var caixaFinal: TextureButton = $"Interface/PainelEstado/Caixa Final"
@onready var botaoInicial: TextureButton = $"Interface/PainelEstado/BotaoInicial"
@onready var painelAlfabeto: GridContainer = $Interface/PainelAlfabeto
@onready var painelLigacao: GridContainer = $"Interface/PainelLigação"
@onready var painelNome: Control = $Interface/PainelNome
@onready var campoNome: LineEdit = $Interface/PainelNome/CampoNome
@onready var aviso: Label = $Interface/Aviso
@onready var fundoFora: Control = $FundoFora
@onready var apagarBtn: TextureButton = $Interface/TaskBar/Delete
@onready var textoCusto: Label = $Interface/Custo

var chipOriginal: AutomatoAFD =  null
var automato: AutomatoAFD
var modo: int = MODO_NENHUM
var _proximoId: int = 0
var _visuais: Dictionary = {}
var _origemPendente: EstadoAFD = null
var _selecionado: EstadoVisual = null
var _ligacaoSelecionada:= SEM_LIGACAO
var _botoesAlfabeto: Dictionary = {}
var _botoesLigacao: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not Reconhecimento.letras.is_empty():
		simbolosDisponiveis = Reconhecimento.letras.duplicate()
	fundoFora.gui_input.connect(_onFundoClicado)
	
	if chipOriginal != null:
		automato = chipOriginal.copiar()
	else:
		automato = AutomatoAFD.new()
		automato.nome = ""
		
	
	areaMontagem.automato = automato
	areaMontagem.gui_input.connect(_onAreaClicada)
	addBtn.toggled.connect(_onAdicionarAlternado)
	ligaBtn.toggled.connect(_onLigarAlternado)
	removBtn.toggled.connect(_onRemoverAlternado)
	apagarBtn.pressed.connect(_onApagarPressionado)
	apagarBtn.disabled = (chipOriginal == null)
	apagarBtn.self_modulate = Color(1, 1, 1, 0.35) if apagarBtn.disabled else Color.WHITE
	
	painelEstado.visible = false
	caixaFinal.toggle_mode = true
	caixaFinal.toggled.connect(_onFinalAlternado)
	botaoInicial.pressed.connect(_onDefinirInicial)
	
	painelLigacao.visible = false
	_montarPainelAlfabeto()
	
	painelNome.visible = false
	aviso.text = ""
	campoNome.max_length = TAMANHO_NOME
	salvaBtn.pressed.connect(_onSalvarPressionado)
	campoNome.text_submitted.connect(_onNomeConfirmado)
	campoNome.text_changed.connect(func(_t): aviso.text = "")
	campoNome.gui_input.connect(_onCampoNomeInput)
	
	_carregarVisuais()

func _carregarVisuais() -> void:
	for estado in automato.estados:
		if estado == null: 
			continue
		_criarVisual(estado)
		_proximoId = maxi(_proximoId, estado.id + 1)
	areaMontagem.queue_redraw()

func _onAreaClicada(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if modo == MODO_ADICIONAR:
		adicionarEstado(event.position)
		return
	
	_origemPendente = null
	var par:= areaMontagem.ligacaoEm(event.position)
	
	if modo == MODO_REMOVER:
		if par!= SEM_LIGACAO:
			removerLigacao(par)
		return
	
	if modo == MODO_NENHUM and par != SEM_LIGACAO:
		selecionarLigacao(par)
	else:
		selecionar(null)
		selecionarLigacao(SEM_LIGACAO)

func _onFundoClicado(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		fechar()

func fechar() -> void:
	fechado.emit()
	queue_free()

func _onAdicionarAlternado(ligado:bool) -> void:
	if ligado:
		modo = MODO_ADICIONAR
	elif modo == MODO_ADICIONAR:
		modo = MODO_NENHUM
	_aoTrocarModo()

func _onLigarAlternado(ligado: bool) ->void:
	if ligado:
		modo = MODO_LIGAR
	elif modo == MODO_LIGAR:
		modo = MODO_NENHUM
	_aoTrocarModo()

func _onRemoverAlternado(ligado: bool) -> void:
	if ligado:
		modo = MODO_REMOVER
	elif modo == MODO_REMOVER:
		modo = MODO_NENHUM
	_aoTrocarModo()

func _aoTrocarModo() -> void:
	_origemPendente = null
	selecionar(null)
	selecionarLigacao(SEM_LIGACAO)
	for id in _visuais:
		_visuais[id].arrastavel = _podeArrastar()

func _podeArrastar() -> bool:
	return modo != MODO_LIGAR and modo != MODO_REMOVER


func _onEstadoClicado(visual: EstadoVisual) -> void:
	if modo == MODO_LIGAR:
		if _origemPendente == null:
			_origemPendente = visual.dados
			print("origem: q%d — agora clique no destino" % _origemPendente.id)
			return
		criarTransicao(_origemPendente, visual.dados)
		_origemPendente = null
		return
	
	if modo == MODO_REMOVER:
		removerEstado(visual)
		return
	
	selecionar(visual)

func _onSalvarPressionado() -> void:
	var problemas:= automato.validar()
	if problemas.is_empty():
		aviso.text = ""
	else:
		aviso.text = problemas[0]
	
	campoNome.text = automato.nome
	campoNome.placeholder_text = InventarioChips.nomeAutomatico()
	painelNome.visible = true
	campoNome.grab_focus()
	campoNome.select_all()
	
	
func _onNomeConfirmado(texto: String) -> void:
	var nome = texto.strip_edges()
	if nome == "":
		nome = InventarioChips.nomeAutomatico()
	
	if InventarioChips.nomeExiste(nome, chipOriginal):
		aviso.text = "Já existe um chip de nome %s" % nome
		return
	
	automato.nome = nome
	
	if chipOriginal == null:
		InventarioChips.adicionar(automato)
		fechar()
		return
	
	# chip já existente: se ficou mais caro e está em torres, pergunta antes
	var popup:= InventarioChips.pedirEdicao(chipOriginal, automato)
	if popup == null:
		fechar()
		return
	popup.respondido.connect(func(confirmou: bool):
		if confirmou:
			fechar())

# o preço acompanha o desenho
func _process(_delta: float) -> void:
	var custo:= automato.custo()
	if chipOriginal != null and chipOriginal.custo() != custo:
		textoCusto.text = "Custo: %d bits (era %d)" % [custo, chipOriginal.custo()]
	else:
		textoCusto.text = "Custo: %d bits" % custo
func _onCampoNomeInput(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		painelNome.visible = false
		aviso.text = ""
		campoNome.release_focus()
		get_viewport().set_input_as_handled()
		



func removerEstado(visual: EstadoVisual) -> void:
	var id:= visual.dados.id
	
	selecionar(null)
	selecionarLigacao(SEM_LIGACAO)
	
	for i in range(automato.transicoes.size() -1, -1, -1):
		var t: TransicaoAFD = automato.transicoes[i]
		if t == null or t.origem == id or t.destino == id:
			automato.transicoes.remove_at(i)
	
	automato.estados.erase(visual.dados)
	_visuais.erase(id)
	visual.queue_free()
	
	if automato.estadoInicial == id and not automato.estados.is_empty():
		automato.estadoInicial = automato.estados[0].id
	
	if automato.estados.is_empty():
		_proximoId = 0
		automato.estadoInicial = 0
	
	automato.invalidar()
	_atualizarPainelAlfabeto()
	areaMontagem.queue_redraw()
	print("estado q%d removido" % id)

func removerLigacao(par: Vector2i) -> void:
	for i in range(automato.transicoes.size() - 1, -1, -1):
		var t:TransicaoAFD = automato.transicoes[i]
		if t != null and t.origem == par.x and t.destino == par.y:
			automato.transicoes.remove_at(i)
	
	selecionarLigacao(SEM_LIGACAO)
	automato.invalidar()
	_atualizarPainelAlfabeto()
	areaMontagem.queue_redraw()
	print("ligacao q%d -> q%d removida" % [par.x, par.y])





func selecionar(visual: EstadoVisual) -> void:
	if _selecionado != null:
		_selecionado.destacar(false)
	
	_selecionado = visual
	
	if _selecionado == null:
		painelEstado.visible = false
		return
	
	selecionarLigacao(SEM_LIGACAO	)
	_selecionado.destacar(true)
	caixaFinal.set_pressed_no_signal(_selecionado.dados.ehFinal)
	_atualizarBotaoInicial()
	painelEstado.visible = true

func _atualizarBotaoInicial() -> void:
	var jaInicial:= (_selecionado !=  null and _selecionado.dados.id == automato.estadoInicial)
	botaoInicial.disabled = jaInicial
	botaoInicial.self_modulate = Color(1, 1, 1, 0.35) if jaInicial else Color.WHITE

func _onFinalAlternado(ligado: bool) -> void:
	if _selecionado == null:
		return
	_selecionado.dados.ehFinal = ligado
	_selecionado.atualizarAparencia()
	automato.invalidar()

func _onDefinirInicial() -> void:
	if _selecionado == null:
		return
	automato.estadoInicial = _selecionado.dados.id
	_atualizarBotaoInicial() 
	automato.invalidar()
	areaMontagem.queue_redraw()

func selecionarLigacao(par: Vector2i) -> void:
	_ligacaoSelecionada = par
	areaMontagem.ligacaoSelecionada = par
	areaMontagem.queue_redraw()
	
	if par == SEM_LIGACAO:
		painelLigacao.visible = false
		return
	
	selecionar(null)
	_montarPainelLigacao()
	painelLigacao.visible = true

func _montarPainelLigacao() -> void:
	for b in _botoesLigacao.values():
		painelLigacao.remove_child(b)
		b.queue_free()
	_botoesLigacao.clear()
	
	for s in automato.alfabeto:
		var b: BotaoSimbolo = cenaBotaoSimbolo.instantiate()
		painelLigacao.add_child(b)
		b.configurar(s)
		b.simboloAlternado.connect(_onLigacaoAlternada)
		_botoesLigacao[s] = b
	_atualizarPainelLigacao()
	painelLigacao.reset_size()                 # encolhe/cresce até caber exatamente as letras
	painelLigacao.position = CANTO_LIGACAO - painelLigacao.size

func _atualizarPainelLigacao() -> void:
	var origem:= _ligacaoSelecionada.x
	var destino:= _ligacaoSelecionada.y
	for s in _botoesLigacao:
		var nestaLigacao:= _acharTransicao(origem, s, destino) != null
		var ocupadoEmOutra:= not nestaLigacao and _origemUsaSimbolo(origem, s)
		_botoesLigacao[s].definir(nestaLigacao, not ocupadoEmOutra)

func _onLigacaoAlternada(s: String, ligado: bool) -> void:
	var par:= _ligacaoSelecionada
	if ligado:
		var t:= TransicaoAFD.new()
		t.origem = par.x
		t.simbolo = s
		t.destino = par.y
		automato.transicoes.append(t)
	else:
		var t:= _acharTransicao(par.x, s, par.y)
		if t != null:
			automato.transicoes.erase(t)
	
	automato.invalidar()
	_atualizarPainelAlfabeto()
	
	if _ligacaoExiste(par):
		_atualizarPainelLigacao()
		areaMontagem.queue_redraw()
	else:
		selecionarLigacao(SEM_LIGACAO)

func _montarPainelAlfabeto() -> void:
	var letras: Array[String] = simbolosDisponiveis.duplicate()
	for s in automato.alfabeto:                # letras que um chip salvo em outra fase já usa
		if not letras.has(s):
			letras.append(s)
	letras.sort()

	for s in letras:
		var b: BotaoSimbolo = cenaBotaoSimbolo.instantiate()
		painelAlfabeto.add_child(b)
		b.configurar(s)
		b.simboloAlternado.connect(_onAlfabetoAlternado)
		_botoesAlfabeto[s] = b
	_atualizarPainelAlfabeto()

func _atualizarPainelAlfabeto() -> void:
	for s in _botoesAlfabeto:
		var noAlfabeto:= automato.alfabeto.has(s)
		_botoesAlfabeto[s].definir(noAlfabeto, not _simboloEmUso(s))

func _onAlfabetoAlternado(s: String, ligado: bool) -> void:
	aviso.text = ""
	if ligado and not automato.alfabeto.has(s):
		automato.alfabeto.append(s)
		automato.alfabeto.sort()
	elif not ligado:
		automato.alfabeto.erase(s)
	automato.invalidar()
	
	if _ligacaoSelecionada != SEM_LIGACAO:
		_montarPainelLigacao()

func _acharTransicao(origem: int, simbolo: String, destino: int) -> TransicaoAFD:
	for t in automato.transicoes:
		if t != null and t.origem == origem and t.simbolo == simbolo and t.destino == destino:
			return t
	return null

func _origemUsaSimbolo(origem: int, simbolo: String) -> bool:
	for t in automato.transicoes:
		if t!= null and t.origem == origem and t.simbolo == simbolo:
			return true
	return false

func _simboloEmUso(simbolo: String) -> bool:
	for t in automato.transicoes:
		if t!= null and t.simbolo == simbolo:
			return true
	return false

func _ligacaoExiste(par: Vector2i) -> bool:
	for t in automato.transicoes:
		if t!= null and t.origem == par.x and t.destino == par.y:
			return true
	return false

func criarTransicao(de: EstadoAFD, para: EstadoAFD) -> void:
	var simbolo:= _primeiroSimboloLivre(de.id)
	if simbolo == "":
		if automato.alfabeto.is_empty():
			aviso.text = "Ligue ao menos uma letra."
		else:
			aviso.text = "q%d já usa todas as letras." % de.id
		return
	
	var t := TransicaoAFD.new()
	t.origem = de.id
	t.simbolo = simbolo
	t.destino = para.id
	
	automato.transicoes.append(t)
	automato.invalidar()
	_atualizarPainelAlfabeto()
	areaMontagem.queue_redraw()
	print("transição q%d --%s--> q%d" % [de.id, simbolo, para.id])

func _primeiroSimboloLivre(origemId: int) -> String:
	for simbolo in automato.alfabeto:
		if not _origemUsaSimbolo(origemId, simbolo):
			return simbolo
	return""

func adicionarEstado(posicaoLocal: Vector2) -> void:
	var estado:= EstadoAFD.new()
	estado.id = _proximoId
	estado.nome = "q%d" % _proximoId
	estado.posicaoEditor = posicaoLocal
	_proximoId += 1
	
	if automato.estados.is_empty():
		automato.estadoInicial = estado.id
	
	automato.estados.append(estado)
	automato.invalidar()
	
	_criarVisual(estado)
	areaMontagem.queue_redraw()
	print("estado %d criado em %s" % [estado.id, estado.posicaoEditor])
	

func _criarVisual(estado: EstadoAFD) -> void:
	var visual: EstadoVisual = cenaEstadoVisual.instantiate()
	areaMontagem.add_child(visual)
	visual.configurar(estado)
	_visuais[estado.id] = visual
	
	visual.clicado.connect(_onEstadoClicado)
	visual.movido.connect(areaMontagem.queue_redraw)
	visual.arrastavel = _podeArrastar()
	areaMontagem.queue_redraw()

func _onApagarPressionado() -> void:
	var popup:= InventarioChips.pedirRemocao(chipOriginal)
	popup.respondido.connect(func(confirmou: bool):
		if confirmou:
			fechar())
