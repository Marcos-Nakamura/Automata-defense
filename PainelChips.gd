extends HBoxContainer
class_name PainelChips

const CHIPS_POR_COLUNA:= 2
const COLUNAS_POR_PAGINA:= 3
const CHIPS_POR_PAGINA:= CHIPS_POR_COLUNA * COLUNAS_POR_PAGINA
const SEPARACAO_LINHAS:= 2

@export var cenaCelulaChip: PackedScene
@export var chipsDeTeste:= 0      # TEMPORÁRIO: cria chips vazios para testar
@export var abridor: BotaoAutomato

@onready var setaEsquerda: TextureButton = $SetaEsquerda
@onready var setaDireita: TextureButton = $SetaDireita
@onready var pagina: HBoxContainer = $Pagina

var _paginaAtual:= 0


func _ready() -> void:
	setaEsquerda.pressed.connect(virarPagina.bind(-1))
	setaDireita.pressed.connect(virarPagina.bind(1))
	InventarioChips.alterado.connect(_onInventarioAlterado)
	InventarioChips.editado.connect(reconstruir)
	InventarioChips.removido.connect(reconstruir)  
	Arrasto.terminado.connect(reconstruir)
	
	if abridor != null:
		abridor.editorFechado.connect(reconstruir)

	for i in range(chipsDeTeste):
		var c:= AutomatoAFD.new()
		c.nome = "teste %d" % (i + 1)
		InventarioChips.chips.append(c)
	
	
	reconstruir()


# Sempre pelo menos 1 página, mesmo com o inventário vazio.
func totalPaginas() -> int:
	var n:= InventarioChips.chips.size()
	if n == 0:
		return 1
	return (n - 1) / CHIPS_POR_PAGINA + 1


# Monta SEMPRE 6 células, preenchidas ou vazias, para as posições nunca mudarem.
func reconstruir() -> void:
	for c in pagina.get_children():
		pagina.remove_child(c)
		c.queue_free()

	_paginaAtual = clampi(_paginaAtual, 0, totalPaginas() - 1)
	var primeiro:= _paginaAtual * CHIPS_POR_PAGINA

	for col in range(COLUNAS_POR_PAGINA):
		var coluna:= VBoxContainer.new()
		coluna.add_theme_constant_override("separation", SEPARACAO_LINHAS)
		coluna.alignment = BoxContainer.ALIGNMENT_CENTER
		coluna.size_flags_vertical = Control.SIZE_EXPAND_FILL
		pagina.add_child(coluna)

		for linha in range(CHIPS_POR_COLUNA):
			var celula: CelulaChip = cenaCelulaChip.instantiate()
			coluna.add_child(celula)
			celula.editarPedido.connect(_onEditarPedido)

			var indice:= primeiro + col * CHIPS_POR_COLUNA + linha
			if indice < InventarioChips.chips.size():
				celula.configurar(InventarioChips.chips[indice])
			else:
				celula.vazia()

	_atualizarSetas()


# direcao: -1 página anterior, +1 próxima.
func virarPagina(direcao: int) -> void:
	var alvo:= clampi(_paginaAtual + direcao, 0, totalPaginas() - 1)
	if alvo == _paginaAtual:
		return
	_paginaAtual = alvo
	reconstruir()


func _atualizarSetas() -> void:
	_definirSeta(setaEsquerda, _paginaAtual > 0)
	_definirSeta(setaDireita, _paginaAtual < totalPaginas() - 1)


func _definirSeta(seta: TextureButton, ativa: bool) -> void:
	seta.disabled = not ativa
	seta.modulate = Color.WHITE if ativa else Color(1, 1, 1, 0.35)


# Chip novo salvo: vai para a última página, para o jogador ver o que criou.
func _onInventarioAlterado() -> void:
	_paginaAtual = totalPaginas() - 1
	reconstruir()

func _onEditarPedido(chip:AutomatoAFD) -> void:
	if abridor == null:
		push_error("PainelChips: preencha o campo Abridor com o no BotaoAutomato")
		return
	abridor.abrir(chip)

# Roda do mouse sobre o painel: vira página.
func _input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed):
		return
	if not get_global_rect().has_point(get_global_mouse_position()):
		return

	if event.button_index == MOUSE_BUTTON_WHEEL_UP:
		virarPagina(-1)
	elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		virarPagina(1)
	else:
		return
	get_viewport().set_input_as_handled()
