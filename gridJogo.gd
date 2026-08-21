extends Node2D
class_name gridJogo 

@export var mapa: TileMapLayer 
@export var torreAtalho1: dadosTorre 
@export var idFonteM: int = 0 #Id da fonte do mapa(a partir de onde começa)
@export var idTileM: Vector2i = Vector2i(1,1) #Id do sprite especifico que serve para interação
@export var espacoL: Color = Color(0, 1, 0, 0.5) #Define um espaço como livre
@export var espacoO: Color = Color(1, 0, 0, 0.5) #Define um espaco como ocupado 
@export var texturaRemocao: Texture2D


var torresColocadas: Dictionary = {}
var estadoGrid: Dictionary = {} #Armazena oe espaços livres/ocupados 
var previaT: Sprite2D #Mostra a previa da torre que está sendo colocada
var hoverCelula: Vector2i = Vector2i(-1, -1) #mostra a celula que esta "selecionada" no hover
var iconeRemocao: Sprite2D



func iniciarGrid() ->void:
	estadoGrid.clear()
	var celulas = mapa.get_used_cells_by_id(idFonteM, idTileM) #Pega apenas as células construíveis	
	for celula in celulas:
		estadoGrid[celula] = "livre"
	

#Conversões - servem para traduzir a posição local do mapa para o sistema de celulas implementado

func globalPcelula(posGlobal: Vector2) -> Vector2i:
	var posLocal := mapa.to_local(posGlobal)
	return mapa.local_to_map(posLocal)

func celulaPglobal(celula: Vector2) -> Vector2i:
	var posLocal := mapa.map_to_local(celula)
	return mapa.to_global(posLocal)

#Validação 

func estaLivre(celula: Vector2i) -> bool:
	if not estadoGrid.has(celula):
		return false
	return estadoGrid[celula] == "livre"

func _ready() -> void:
	setPrevia()
	GerenteSelecaoTorre.torreSelect.connect(torreEstaSelecionada)
	GerenteSelecaoTorre.torreSelect.connect(torreNaoEstaSelecionada)
	GerenteSelecaoTorre.modo_remocao_alterado.connect(_on_modo_remocao_alterado)
	print("GridManager conectado ao modo_remocao_alterado")    
	
	if mapa != null:
		iniciarGrid()

func _on_modo_remocao_alterado(ativo: bool) -> void:
	print("modo remoção mudou para: ", ativo)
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
	
func torreEstaSelecionada(data: dadosTorre) -> void:
	previaT.texture = data.icone

func torreNaoEstaSelecionada() -> void:
	previaT.visible = false

#Preview, roda a cada frame

func atualizarPreview(pos_mouse: Vector2) -> void:
	if GerenteSelecaoTorre.modoRemocao:
		print("dentro do modo remoção, mouse em: ", pos_mouse)
		previaT.visible = false
		var celula := globalPcelula(pos_mouse)
		if not estadoGrid.has(celula):
			iconeRemocao.visible = false
			return
		iconeRemocao.visible = true
		print("iconeRemocao visible=", iconeRemocao.visible, " texture=", iconeRemocao.texture, " pos=", iconeRemocao.global_position)
		iconeRemocao.global_position = celulaPglobal(celula)
		return

	iconeRemocao.visible = false
	if GerenteSelecaoTorre.torreSelecionada == null:
		previaT.visible = false
		return
	
	
	if GerenteSelecaoTorre.torreSelecionada == null:
		previaT.visible = false
		return
	
	var celula := globalPcelula(pos_mouse)
	hoverCelula = celula
	
	
	if not estadoGrid.has(celula):
		previaT.visible = false
		return 
	
	previaT.visible =  true
	previaT.global_position = celulaPglobal(celula)
	previaT.modulate = espacoL if estaLivre(celula) else espacoO

#Colocação

func tentaColocar(posMundo: Vector2, dados_Torre: dadosTorre = null) -> bool:
	var dado: dadosTorre = dados_Torre if dados_Torre != null else GerenteSelecaoTorre.torreSelecionada
	if dado == null:
		return false
	
	var celula := globalPcelula(posMundo)
	if not estaLivre(celula):
		return false
	
	var torre := dado.scene.instantiate()
	add_child(torre)
	torre.global_position = celulaPglobal(celula)
	
	estadoGrid[celula] = "ocupada"
	torresColocadas[celula] = torre  
	GerenteSelecaoTorre.clear()
	return true

func tentaRemover(posMundo: Vector2) -> bool:
	var celula := globalPcelula(posMundo)
	if not torresColocadas.has(celula):
		return false

	torresColocadas[celula].queue_free()
	torresColocadas.erase(celula)
	estadoGrid[celula] = "livre"
	GerenteSelecaoTorre.clear()          # sai do modo remoção após remover
	return true

func removerTorre(celula: Vector2i) -> void:
	if estadoGrid.has(celula):
		estadoGrid[celula] = "livre"

#inputs

func _process(delta: float) -> void:
	atualizarPreview(get_global_mouse_position())

#func _unhandled_input(event: InputEvent) -> void:
	#if event is InputEventMouseButton and event.is_pressed():
		#if event.button_index == MOUSE_BUTTON_LEFT:
			#tentaColocar(get_global_mouse_position())
		#elif event.button_index == MOUSE_BUTTON_MASK_RIGHT:
			#GerenteSelecaoTorre.clear()
			#
func _input(event: InputEvent) -> void:	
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
