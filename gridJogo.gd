extends Node2D
class_name gridJogo 



const DIRECOES: Array[Vector2i] = [
	Vector2i(1, 0),    # direita
	Vector2i(-1, 0),   # esquerda
	Vector2i(0, 1),    # baixo
	Vector2i(0, -1),   # cima
]



@export var mapa: TileMapLayer 
@export var torreAtalho1: dadosTorre 
@export var idFonteM: int = 0 #Id da fonte do mapa(a partir de onde começa)
@export var idTileM: Vector2i = Vector2i(1,1) #Id do sprite especifico que serve para interação
@export var espacoL: Color = Color(0, 1, 0, 0.5) #Define um espaço como livre
@export var espacoO: Color = Color(1, 0, 0, 0.5) #Define um espaco como ocupado 
@export var texturaRemocao: Texture2D
@export var idFontePortas: int = 1
@export var idTilePortaEntrada: Vector2i = Vector2i(0, 1)
@export var idTilePortaSaida: Vector2i = Vector2i(2, 1)
@export var cenaMenuTorre: PackedScene

var torresColocadas: Dictionary = {}
var estadoGrid: Dictionary = {} #Armazena oe espaços livres/ocupados 
var previaT: Sprite2D #Mostra a previa da torre que está sendo colocada
var hoverCelula: Vector2i = Vector2i(-1, -1) #mostra a celula que esta "selecionada" no hover
var iconeRemocao: Sprite2D
var portasEntrada: Array[Vector2i] = []
var portasSaida: Array[Vector2i] = []
var caminhoAtual: Array[Vector2i] = []
var linhaRota: Line2D
var portaEntradaCentro: Vector2i
var portaSaidaCentro: Vector2i
var _menuTorre: MenuTorre = null

func iniciarGrid() ->void:
	estadoGrid.clear()
	portasEntrada.clear()
	portasSaida.clear()
	
	var celulas = mapa.get_used_cells_by_id(idFonteM, idTileM) #Pega apenas as células construíveis	
	for celula in celulas:
		estadoGrid[celula] = "livre"

	for celula in mapa.get_used_cells_by_id(idFontePortas, idTilePortaEntrada):
		portasEntrada.append(celula)
		estadoGrid[celula] = "porta"

	for celula in mapa.get_used_cells_by_id(idFontePortas, idTilePortaSaida):
		portasSaida.append(celula)
		estadoGrid[celula] = "porta"
		
	portasEntrada.sort()
	portasSaida.sort()

	if portasEntrada.is_empty() or portasSaida.is_empty():
		push_error("Mapa sem portas de entrada ou de saída.")
		return

	portaEntradaCentro = portasEntrada[portasEntrada.size() / 2]
	portaSaidaCentro = portasSaida[portasSaida.size() / 2]



#Conversões - servem para traduzir a posição local do mapa para o sistema de celulas implementado

func globalPcelula(posGlobal: Vector2) -> Vector2i:
	var posLocal := mapa.to_local(posGlobal)
	return mapa.local_to_map(posLocal)

func celulaPglobal(celula: Vector2i) -> Vector2:
	var posLocal := mapa.map_to_local(celula)
	return mapa.to_global(posLocal)

#Validação 

func estaLivre(celula: Vector2i) -> bool:
	if not estadoGrid.has(celula):
		return false
	return estadoGrid[celula] == "livre"
	
func ehCaminhavel(celula: Vector2i) -> bool:
	if not estadoGrid.has(celula):
		return false
	return estadoGrid[celula] != "ocupada"

func calcularCaminho() -> Array[Vector2i]:
	if portasEntrada.is_empty() or portasSaida.is_empty():
		return []
		
	var fila: Array[Vector2i] = []
	var veioDe: Dictionary = {}
	
	fila.append(portaEntradaCentro)
	veioDe[portaEntradaCentro] = portaEntradaCentro
	
	
	while not fila.is_empty():
		var atual: Vector2i = fila.pop_front()
		
		if atual == portaSaidaCentro:
			return reconstruirCaminho(atual, veioDe)
		
		for direcao in DIRECOES:
			var vizinho: Vector2i = atual + direcao
			if ehCaminhavel(vizinho) and not veioDe.has(vizinho):
				veioDe[vizinho] = atual
				fila.append(vizinho)
	
	return []


func reconstruirCaminho(destino: Vector2i, veioDe: Dictionary) -> Array[Vector2i]:
	var caminho: Array[Vector2i] = []
	var atual:= destino
	
	while veioDe[atual] != atual:
		caminho.append(atual)
		atual = veioDe[atual]
	
	caminho.append(atual)
	caminho.reverse()
	return caminho
	

func atualizarRota() -> void:
	caminhoAtual = calcularCaminho()
	linhaRota.clear_points()
	for celula in caminhoAtual:
		linhaRota.add_point(linhaRota.to_local(celulaPglobal(celula)))


func _ready() -> void:
	setPrevia()
	setRota()
	GerenteSelecaoTorre.torreSelect.connect(torreEstaSelecionada)
	GerenteSelecaoTorre.torreNaoSelect.connect(torreNaoEstaSelecionada) 
	GerenteSelecaoTorre.modo_remocao_alterado.connect(_on_modo_remocao_alterado)
	
	if mapa != null:
		iniciarGrid()
		atualizarRota()
	
	Arrasto.grid = self

func _on_modo_remocao_alterado(ativo: bool) -> void:
	if not ativo:
		iconeRemocao.visible = false
	

func setPrevia() -> void:
	previaT = Sprite2D.new()
	previaT.visible = false
	add_child(previaT)
	
	
	iconeRemocao = Sprite2D.new() 
	iconeRemocao.visible = false
	iconeRemocao.texture = texturaRemocao
	iconeRemocao.z_index = 1000    
	add_child(iconeRemocao)

func setRota() -> void:
	linhaRota = Line2D.new()
	linhaRota.width = 2.0
	linhaRota.default_color = Color(1, 1, 0, 0.5)
	linhaRota.z_index = 100
	linhaRota.antialiased = false
	add_child(linhaRota)


func torreEstaSelecionada(data: dadosTorre) -> void:
	previaT.texture = data.icone

func torreNaoEstaSelecionada() -> void:
	previaT.visible = false

#Preview, roda a cada frame

func atualizarPreview(pos_mouse: Vector2) -> void:
	var celula := globalPcelula(pos_mouse)

	if GerenteSelecaoTorre.modoRemocao:
		previaT.visible = false
		iconeRemocao.visible = estadoGrid.has(celula)
		if iconeRemocao.visible:
			iconeRemocao.global_position = celulaPglobal(celula)
		return

	iconeRemocao.visible = false

	if GerenteSelecaoTorre.torreSelecionada == null or not estadoGrid.has(celula):
		previaT.visible = false
		return

	hoverCelula = celula
	previaT.visible = true
	previaT.global_position = celulaPglobal(celula)
	previaT.modulate = espacoL if estaLivre(celula) else espacoO
#Colocação

func tentaColocar(posMundo: Vector2, dados_Torre: dadosTorre = null) -> bool:
	var dado: dadosTorre = dados_Torre if dados_Torre != null else GerenteSelecaoTorre.torreSelecionada
	if dado == null:
		return false
	
	if dado.scene == null:                                                
		push_error("dadosTorre sem cena: %s" % dado.resource_path)           
		return false                 
	
	var celula := globalPcelula(posMundo)
	if not estaLivre(celula):
		return false
	
	estadoGrid[celula] = "ocupada"
	if calcularCaminho().is_empty():
		estadoGrid[celula] = "livre"
		return false
	
	var torre := dado.scene.instantiate()
	add_child(torre)
	torre.global_position = celulaPglobal(celula)
	if torre is Torre:
		torre.configurar(dado, celula)
	
	torresColocadas[celula] = torre  
	GerenteSelecaoTorre.clear()
	atualizarRota()
	return true

func tentaRemover(posMundo: Vector2) -> bool:
	var celula := globalPcelula(posMundo)
	if not torresColocadas.has(celula):
		return false

	torresColocadas[celula].queue_free()
	torresColocadas.erase(celula)
	estadoGrid[celula] = "livre"
	GerenteSelecaoTorre.clear()          # sai do modo remoção após remover
	atualizarRota()
	return true

#inputs

func torreEm(posMundo: Vector2) -> Torre:
	var celula:= globalPcelula(posMundo)
	if not torresColocadas.has(celula):
		return null
	return torresColocadas[celula] as Torre	

func _process(_delta: float) -> void:
	atualizarPreview(get_global_mouse_position())

func abrirMenuTorre(torre: Torre) -> void:
	if _menuTorre != null or cenaMenuTorre == null:
		return
	GerenteSelecaoTorre.clear()
	_menuTorre = cenaMenuTorre.instantiate()
	_menuTorre.torre = torre
	_menuTorre.fechado.connect(_aoFecharMenuTorre)
	get_tree().root.add_child(_menuTorre)
	get_tree().paused = true

func _aoFecharMenuTorre() -> void:
	_menuTorre = null
	get_tree().paused = false


func _input(event: InputEvent) -> void:	
	# Durante o arrasto de um chip, o soltar do mouse pertence ao Arrasto.
	if Arrasto.emAndamento():
		return

	if event is InputEventMouseButton and event.pressed and event.double_click \
			and event.button_index == MOUSE_BUTTON_RIGHT:
		var torre:= torreEm(get_global_mouse_position())
		if torre != null:
			abrirMenuTorre(torre)
			get_viewport().set_input_as_handled()
			return
	
	if event is InputEventMouseButton and not event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if GerenteSelecaoTorre.modoRemocao:
				tentaRemover(get_global_mouse_position())
			else:
				tentaColocar(get_global_mouse_position())
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			GerenteSelecaoTorre.clear()
			
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_1:
			if torreAtalho1:
				GerenteSelecaoTorre.select(torreAtalho1)
		elif event.keycode == KEY_R:
			GerenteSelecaoTorre.ativarModoRemocao()	
