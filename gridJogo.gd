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
@export var cenaInimigo: PackedScene
@export var painelLinguagens: PainelLinguagens
@export_group("Linguagens")
@export var semente:= 42                       # 0 = aleatória a cada partida
@export var quantasLinguagens:= 4              # de 1 a 8, todas geradas antes
@export var linguagensIniciais:= 1             # quantas já começam reveladas
@export var nivelMin:= 1
@export var nivelMax:= 3
@export var palavrasPorGrupo:= 250
@export_range(0.0, 1.0) var proporcaoCivis:= 0.3
@export_range(0.0, 1.0) var sobreposicao:= 0.4 # chance de uma linguagem repetir letras de outra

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
var distancias: Dictionary = {}
var proximaCelula: Dictionary = {}
var torresPorCelula: Dictionary = {}
var circuloAlcance: Line2D     
var linguagens: Array[Linguagem] = []
var banco: BancoFase = null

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
	if not proximaCelula.has(portaEntradaCentro):
		return []

	var caminho: Array[Vector2i] = []
	var atual:= portaEntradaCentro
	while atual != portaSaidaCentro:
		caminho.append(atual)
		atual = proximaCelula[atual]
	caminho.append(atual)
	return caminho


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
	calcularMapaDistancias()
	caminhoAtual = calcularCaminho()
	linhaRota.clear_points()
	for celula in caminhoAtual:
		linhaRota.add_point(linhaRota.to_local(celulaPglobal(celula)))
	recalcularAlcances()

func _iniciarLinguagens() -> void:
	var s:= semente if semente != 0 else randi()
	var todas: Array[String] = []
	for c in "abcdefghijklmnopqrstuvwxyz":
		todas.append(c)

	var gerador:= GeradorFase.new(todas, s, sobreposicao)
	linguagens = gerador.gerar(quantasLinguagens, nivelMin, nivelMax)
	if linguagens.is_empty():
		push_error("gridJogo: o gerador não achou as linguagens da fase.")
		return
	banco = BancoFase.new(linguagens, todas, palavrasPorGrupo, s)
	Reconhecimento.configurar(banco, linguagens, todas, linguagensIniciais)
	print("linguagens: semente ", s)

func _ready() -> void:
	Tempo.limpar()                              # fase nova: sem pausa, velocidade 1×
	Economia.iniciar()
	setPrevia()
	setRota()
	GerenteSelecaoTorre.torreSelect.connect(torreEstaSelecionada)
	GerenteSelecaoTorre.torreNaoSelect.connect(torreNaoEstaSelecionada) 
	GerenteSelecaoTorre.modo_remocao_alterado.connect(_on_modo_remocao_alterado)
	
	if mapa != null:
		iniciarGrid()
		atualizarRota()
	
	Arrasto.grid = self
	_iniciarLinguagens()



func _on_modo_remocao_alterado(ativo: bool) -> void:
	if not ativo:
		iconeRemocao.visible = false
	

func setPrevia() -> void:
	previaT = Sprite2D.new()
	previaT.visible = false
	add_child(previaT)
	
	circuloAlcance = Line2D.new()
	circuloAlcance.width = 1.0
	circuloAlcance.closed = true
	circuloAlcance.antialiased = false
	circuloAlcance.z_index = 103
	previaT.add_child(circuloAlcance)
	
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
	circuloAlcance.clear_points()
	var raio:= data.alcance * mapa.tile_set.tile_size.x
	for i in range(32):
		circuloAlcance.add_point(Vector2.from_angle(TAU * i / 32.0) * raio)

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
	var pode:= estaLivre(celula) and not celulaTemInimigo(celula) \
			and Economia.podePagar(GerenteSelecaoTorre.torreSelecionada.cost)
	previaT.modulate = espacoL if pode else espacoO
	

#Colocação

func tentaColocar(posMundo: Vector2, dados_Torre: dadosTorre = null) -> bool:
	var dado: dadosTorre = dados_Torre if dados_Torre != null else GerenteSelecaoTorre.torreSelecionada
	if dado == null:
		return false

	if dado.scene == null:
		push_error("dadosTorre sem cena: %s" % dado.resource_path)
		return false

	var celula:= globalPcelula(posMundo)
	if not estaLivre(celula) or celulaTemInimigo(celula):         
		return false
	if not Economia.podePagar(dado.cost):
		return false

	estadoGrid[celula] = "ocupada"
	calcularMapaDistancias()                                       
	if calcularCaminho().is_empty() or not _inimigosChegamNaSaida():   
		estadoGrid[celula] = "livre"
		calcularMapaDistancias()                                  
		return false

	Economia.pagar(dado.cost)
	var torre:= dado.scene.instantiate()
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

	var torre: Node = torresColocadas[celula]
	if torre is Torre:
		Economia.receber(Economia.devolucao(torre.dados.cost))
	torre.queue_free()
	torresColocadas.erase(celula)
	estadoGrid[celula] = "livre"
	GerenteSelecaoTorre.clear()          # sai do modo remoção após remover
	atualizarRota()
	return true


func calcularMapaDistancias() -> void:
	distancias.clear()
	proximaCelula.clear()
	if portasSaida.is_empty():
		return

	var fila: Array[Vector2i] = []
	fila.append(portaSaidaCentro)
	distancias[portaSaidaCentro] = 0
	proximaCelula[portaSaidaCentro] = portaSaidaCentro

	while not fila.is_empty():
		var atual: Vector2i = fila.pop_front()
		for direcao in DIRECOES:
			var vizinho: Vector2i = atual + direcao
			if ehCaminhavel(vizinho) and not distancias.has(vizinho):
				distancias[vizinho] = distancias[atual] + 1
				proximaCelula[vizinho] = atual
				fila.append(vizinho)


# só as linguagens reveladas geram inimigos; civis valem para qualquer fase
func soltarInimigo() -> void:
	if cenaInimigo == null or portasEntrada.is_empty() or banco == null:
		return
	if Reconhecimento.reveladas == 0:
		return
	var id:= banco.sortearEntidade(proporcaoCivis, Reconhecimento.reveladas)
	var e: Inimigo = cenaInimigo.instantiate()
	e.idPalavra = id
	e.palavra = banco.palavras[id]
	e.ehCivil = banco.ehCivil(id)
	e.grid = self
	add_child(e)
	e.comecarEm(portaEntradaCentro)


func celulaTemInimigo(c: Vector2i) -> bool:
	for e in get_tree().get_nodes_in_group("inimigos"):
		if e.celulaAtual == c or e.celulaAlvo == c:
			return true
	return false


func _inimigosChegamNaSaida() -> bool:
	for e in get_tree().get_nodes_in_group("inimigos"):
		if not distancias.has(e.celulaAlvo):
			return false
	return true

func recalcularAlcances() -> void:
	torresPorCelula.clear()
	for torre in torresColocadas.values():
		if not torre is Torre:
			continue
		var raio: float = torre.alcance()
		var r:= ceili(raio)
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				var d:= Vector2i(dx, dy)
				var c: Vector2i = torre.celula + d
				if Vector2(d).length() <= raio and estadoGrid.has(c):
					if not torresPorCelula.has(c):
						torresPorCelula[c] = []
					torresPorCelula[c].append(torre)


# só escolhe alvo para torres sem um; a torre mira e atira sozinha
func _mirar() -> void:
	# 1) solta alvos que sumiram ou saíram do alcance
	for t in torresColocadas.values():
		if not t is Torre:
			continue
		if not t.alvoValido() or not torresPorCelula.get(globalPcelula(t.alvo.global_position), []).has(t):
			t.soltarAlvo()

	# 2) para cada torre sem alvo, o inimigo ao alcance mais perto da saída
	var escolhidos: Dictionary = {}               # torre -> inimigo
	for e in get_tree().get_nodes_in_group("inimigos"):
		if e.alvejado or e._chegou:
			continue
		var c:= globalPcelula(e.global_position)
		for t in torresPorCelula.get(c, []):
			if t.alvo != null or not t.reconhece(e.idPalavra):
				continue
			if not escolhidos.has(t) \
					or distancias.get(e.celulaAlvo, 99999) < distancias.get(escolhidos[t].celulaAlvo, 99999):
				escolhidos[t] = e

	for t in escolhidos:
		t.definirAlvo(escolhidos[t])

#inputs

func torreEm(posMundo: Vector2) -> Torre:
	var celula:= globalPcelula(posMundo)
	if not torresColocadas.has(celula):
		return null
	return torresColocadas[celula] as Torre	

func _process(_delta: float) -> void:
	atualizarPreview(get_global_mouse_position())
	if not get_tree().paused:                     # pausado: as torres não escolhem alvo
		_mirar()

func abrirMenuTorre(torre: Torre) -> void:
	if _menuTorre != null or cenaMenuTorre == null:
		return
	GerenteSelecaoTorre.clear()
	_menuTorre = cenaMenuTorre.instantiate()
	_menuTorre.torre = torre
	_menuTorre.fechado.connect(_aoFecharMenuTorre)
	get_tree().root.add_child(_menuTorre)
	Tempo.pausar("menuTorre")

func _aoFecharMenuTorre() -> void:
	_menuTorre = null
	Tempo.retomar("menuTorre")


# o mouse está sobre o pop-up de linguagens aberto?
func _mouseSobrePainel() -> bool:
	if painelLinguagens == null or not painelLinguagens.visible:
		return false
	return painelLinguagens.get_global_rect().has_point(get_viewport().get_mouse_position())


func _input(event: InputEvent) -> void:	
	# Editor, menu da torre ou confirmação abertos: o mapa por trás não recebe nada.
	if not Tempo.podeInteragir():
		return

	# Durante o arrasto de um chip, o soltar do mouse pertence ao Arrasto.
	if Arrasto.emAndamento():
		return

	# Clicar no pop-up não pode colocar, remover nem abrir nada no mapa por baixo dele.
	if event is InputEventMouseButton and _mouseSobrePainel():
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
		elif event.keycode == KEY_I:
			soltarInimigo()
		elif event.keycode == KEY_N:                 # TEMPORÁRIO: revela a próxima linguagem
			Reconhecimento.revelar()
