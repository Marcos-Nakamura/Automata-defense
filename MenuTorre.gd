extends CanvasLayer
class_name MenuTorre

signal fechado

const PASSO:= 28
const ENCAIXE:= 13
const ALTURA_SLOT:= 24
const FOLGA_NOME:= 4
const LARGURA_NOME:= 60
const LINHA_POR_PAGINA:= 6
const ALTURA_LINHA:= 12
const LIMITE_BAIXO:= 280
const SEM_SLOT:= -1

@export var texturaChip: Texture2D
@export var texturaVazio: Texture2D
@export var centro:= Vector2(145, 145)

@onready var fundo: ColorRect = $Fundo
@onready var conteudo: Control = $Conteudo
@onready var ilustracao: TextureRect = $Conteudo/Ilustracao
@onready var barra: NinePatchRect = $Conteudo/Barra
@onready var slots: Control =  $Conteudo/Slots
@onready var botaoX: TextureButton = $Conteudo/BotaoX                        
@onready var lista: ColorRect = $Conteudo/Lista                              
@onready var linhas: VBoxContainer = $Conteudo/Lista/Linhas                   
@onready var setaAnterior: TextureButton = $Conteudo/Lista/SetaAnterior      
@onready var setaProxima: TextureButton = $Conteudo/Lista/SetaProxima         
@onready var painelRegistro: ColorRect = $Registro
@onready var textoRegistro: Label = $Registro/Texto

var torre: Torre
var _xChip:= 0.0
var _yPrimeiroSlot:= 0.0
var _botoesSlot: Array[TextureButton]
var _slotSelecionado:= SEM_SLOT
var _paginaLista:= 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	fundo.gui_input.connect(_onFundoInput)
	conteudo.gui_input.connect(_onConteudoInput)
	botaoX.pressed.connect(_onXPressionado)
	setaAnterior.pressed.connect(_virarLista.bind(-1))
	setaProxima.pressed.connect(_virarLista.bind(1))
	torre.chipsAlterados.connect(_montarSlots)
	torre.registroMudou.connect(_montarRegistro)
	_montarLayout()
	_montarSlots()
	_montarRegistro()

func _montarLayout() -> void:
	var tex:= torre.dados.ilustracao
	var tamIlus:= tex.get_size() if tex != null else Vector2(96, 96)
	var larguraBarra:= barra.texture.get_size().x
	var alturaBarra:= float((torre.capacidade() + 2) * PASSO)
	var altura:= maxf(alturaBarra, tamIlus.y)
	var xBarra:= tamIlus.x
	_xChip = xBarra + larguraBarra - ENCAIXE
	var largura:= _xChip + texturaChip.get_size().x + FOLGA_NOME + LARGURA_NOME
	
	ilustracao.texture = tex
	ilustracao.position = Vector2(0, altura - tamIlus.y)
	ilustracao.size = tamIlus
	
	var yBarra:= altura - alturaBarra
	barra.position = Vector2(xBarra, yBarra)
	barra.size = Vector2(larguraBarra, alturaBarra)
	
	_yPrimeiroSlot = yBarra + PASSO + (PASSO - ALTURA_SLOT) / 2.0
	
	conteudo.size = Vector2(largura, altura)
	conteudo.position = (centro - conteudo.size / 2.0).floor()


func _montarSlots() -> void:
	_desselecionar()
	for c in slots.get_children():
		slots.remove_child(c)
		c.queue_free()
	_botoesSlot.clear()
	
	for i in range(torre.chips.size()):
		var chip:= torre.chips[i]
		var y:= +_yPrimeiroSlot + i  * PASSO
		
		var botao:= TextureButton.new()
		botao.texture_normal =  texturaChip if chip != null else texturaVazio
		botao.position = Vector2(_xChip, y)
		botao.pressed.connect(_onSlotClicado.bind(i))
		slots.add_child(botao)
		_botoesSlot.append(botao)
		
		var nome:= Label.new()
		nome.text = chip.nome if chip != null else ""
		nome.position = Vector2(_xChip + texturaChip.get_size().x + FOLGA_NOME, y)
		nome.size = Vector2(LARGURA_NOME, ALTURA_SLOT)
		nome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		nome.clip_text = true
		nome.add_theme_font_size_override("font_size", 8)
		slots.add_child(nome)

# civis que esta torre atingiu: palavra e o chip que a aceitou
func _montarRegistro() -> void:
	painelRegistro.visible = not torre.registro.is_empty()
	var texto:= "Civis (stun %.1fs)" % torre.duracaoStun()
	for r in torre.registro:
		texto += "\n%s - %s" % [r.palavra, r.chips]
	textoRegistro.text = texto

func _onSlotClicado(i: int) -> void:
	if i == _slotSelecionado:
		_desselecionar()
		return
	
	_desselecionar()
	_slotSelecionado = i
	_botoesSlot[i].modulate = Color(1, 1, 0.6)
	var y:= _botoesSlot[i].position.y
	
	if torre.chips[i] != null:
		var larguraX:= botaoX.texture_normal.get_size().x
		botaoX.position = Vector2(_xChip + texturaChip.get_size().x - larguraX, y)
		botaoX.visible = true
	else:
		_paginaLista = 0
		_abrirLista(y)

func _desselecionar() -> void:
	if _slotSelecionado != SEM_SLOT and _slotSelecionado < _botoesSlot.size():
		_botoesSlot[_slotSelecionado].modulate = Color.WHITE
	_slotSelecionado = SEM_SLOT
	botaoX.visible = false
	lista.visible = false

func _onXPressionado() -> void:
	var slot:= _slotSelecionado
	_desselecionar()
	torre.tirarDoSlot(slot)

func _onConteudoInput(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_desselecionar()

func _abrirLista(ySlot: float) -> void:
	var x:= _xChip + texturaChip.get_size().x + 2
	var yMax:= LIMITE_BAIXO - conteudo.position.y - lista.size.y
	lista.position = Vector2(x, minf(ySlot, yMax)).floor()
	_montarLista()
	lista.visible = true

func _chipsDisponiveis() -> Array[AutomatoAFD]:
	var lista_: Array[AutomatoAFD] = []
	for c in InventarioChips.chips:
		if not torre.temChip(c):
			lista_.append(c)
	return lista_


func _totalPaginasLista() -> int:
	var n:= _chipsDisponiveis().size()
	if n == 0:
		return 1
	return (n - 1) / LINHA_POR_PAGINA + 1

func _montarLista() -> void:
	for c in linhas.get_children():
		linhas.remove_child(c)
		c.queue_free()
	
	var chips:= _chipsDisponiveis()
	_paginaLista = clampi(_paginaLista, 0, _totalPaginasLista() - 1)
	
	if chips.is_empty():
		linhas.add_child(_criarLinha("Nenhum chip", null))
	else:
		var primeiro:= _paginaLista * LINHA_POR_PAGINA
		for i in range(primeiro, mini(primeiro + LINHA_POR_PAGINA, chips.size())):
			linhas.add_child(_criarLinha("%d  %s" % [chips[i].custo(), chips[i].nome], chips[i]))
			linhas.add_child(_criarLinha(chips[i].nome, chips[i]))
	
	_definirSeta(setaAnterior, _paginaLista > 0)
	_definirSeta(setaProxima, _paginaLista < _totalPaginasLista() - 1)

func _criarLinha(texto: String, chip: AutomatoAFD) -> Label:
	var linha:= Label.new()
	linha.text = texto
	linha.custom_minimum_size = Vector2(LARGURA_NOME, ALTURA_LINHA)
	linha.clip_text = true
	linha.add_theme_font_size_override("font_size", 8)
	
	var ativa:= chip != null and torre.podeReceber(chip)     # sem bits: linha apagada
	linha.modulate = Color.WHITE if ativa else Color(1, 1, 1, 0.35)
	
	if ativa:
		linha.mouse_filter = Control.MOUSE_FILTER_STOP
		linha.gui_input.connect(_onLinhaInput.bind(chip))
		linha.mouse_entered.connect(func(): linha.modulate = Color(1, 1, 0.6))
		linha.mouse_exited.connect(func(): linha.modulate = Color.WHITE)
	return linha

func _onLinhaInput(event: InputEvent, chip: AutomatoAFD) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var slot:= _slotSelecionado
		_desselecionar()
		torre.colocarNoSlot(chip, slot)

func _virarLista(direcao: int) -> void:
	_paginaLista += direcao
	_montarLista()

func _definirSeta(seta: TextureButton, ativa: bool) -> void:
	seta.disabled = not ativa
	seta.modulate = Color.WHITE if ativa else Color(1, 1, 1, 0.35)
	






func _onFundoInput(event:InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		fechar()

func fechar() -> void:
	fechado.emit()
	queue_free()



















	
