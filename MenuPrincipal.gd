extends Node2D
class_name MenuPrincipal

# Tela inicial: uma demonstração do jogo rodando atrás dos botões.
# Inimigos e civis contornam a logo; cada torre tem um chip que aceita só uma palavra.

const BLOCO:= 18
const CENA_FASE:= "res://node_2d.tscn"
const PALAVRAS_INIMIGOS: Array[String] = ["virus", "bug", "erro", "falha", "spam", "trojan"]
const PALAVRAS_CIVIS: Array[String] = ["dados", "foto", "email", "jogo", "musica", "save"]

@export var mapa: TileMapLayer
@export var cenaInimigo: PackedScene
@export var dadosTorres: dadosTorre
@export var celulasTorres: Array[Vector2i] = [Vector2i(2, 5), Vector2i(4, 3), Vector2i(7, 1), Vector2i(16, 1), Vector2i(19, 3), Vector2i(21, 5)]
@export var palavrasTorres: Array[String] = ["virus", "bug", "erro", "falha", "spam", "trojan"]   # uma por torre, na mesma ordem
@export var cantosRota: Array[Vector2i] = [Vector2i(0, 8), Vector2i(3, 8), Vector2i(3, 2), Vector2i(20, 2), Vector2i(20, 8), Vector2i(23, 8)]
@export var intervaloMin:= 1.2                  # segundos entre uma entidade e outra
@export var intervaloMax:= 2.2
@export_range(0.0, 1.0) var proporcaoCivis:= 0.35

# lidos pelo Inimigo.gd, o mesmo da fase: aqui o menu faz o papel do grid
var proximaCelula: Dictionary = {}
var portaSaidaCentro: Vector2i

var _torres: Array[Torre] = []
var _espera:= 0.5                               # a primeira entidade sai logo
var rng:= RandomNumberGenerator.new()

@onready var botaoJogar: TextureButton = $Botoes/Jogar
@onready var botaoTutorial: TextureButton = $Botoes/Tutorial
@onready var botaoOpcoes: TextureButton = $Botoes/Opcoes
@onready var botaoSair: TextureButton = $Botoes/Sair


func _ready() -> void:
	Tempo.limpar()                              # voltando de uma fase: sem pausa, velocidade 1×
	Economia.desligar()                         # demonstração: nada custa nem rende
	rng.randomize()
	Reconhecimento.configurar(null)             # sem banco de palavras: quem decide é o chip de cada torre
	_montarRota()
	_colocarTorres()
	botaoJogar.pressed.connect(_aoJogar)
	botaoTutorial.pressed.connect(_aoTutorial)
	botaoOpcoes.pressed.connect(_aoOpcoes)
	botaoSair.pressed.connect(_aoSair)


func celulaPglobal(celula: Vector2i) -> Vector2:
	return mapa.to_global(mapa.map_to_local(celula))


# liga os cantos em linha reta, célula por célula (cada par de cantos precisa estar na mesma linha ou coluna)
func _montarRota() -> void:
	proximaCelula.clear()
	var celulas: Array[Vector2i] = [cantosRota[0]]
	for i in range(1, cantosRota.size()):
		var passo:= (cantosRota[i] - cantosRota[i - 1]).sign()
		var atual:= cantosRota[i - 1]
		while atual != cantosRota[i]:
			atual += passo
			celulas.append(atual)

	for i in celulas.size() - 1:
		proximaCelula[celulas[i]] = celulas[i + 1]
	portaSaidaCentro = celulas.back()
	_desenharRota(celulas)


# a mesma linha amarela da fase
func _desenharRota(celulas: Array[Vector2i]) -> void:
	var linha:= Line2D.new()
	linha.width = 2.0
	linha.default_color = Color(1, 1, 0, 0.5)
	linha.z_index = 100
	linha.antialiased = false
	add_child(linha)
	for c in celulas:
		linha.add_point(linha.to_local(celulaPglobal(c)))


func _colocarTorres() -> void:
	if dadosTorres == null or dadosTorres.scene == null:
		push_error("MenuPrincipal: preencha Dados Torres no Inspector.")
		return
	if palavrasTorres.size() != celulasTorres.size():
		push_error("MenuPrincipal: Palavras Torres e Celulas Torres precisam ter o mesmo tamanho.")
		return
	for i in celulasTorres.size():
		var t: Torre = dadosTorres.scene.instantiate()
		add_child(t)
		t.global_position = celulaPglobal(celulasTorres[i])
		t.configurar(dadosTorres, celulasTorres[i])
		t.colocar(_chipDaPalavra(palavrasTorres[i]))
		_torres.append(t)


# um autômato em cadeia que aceita exatamente a palavra:
# q0 -p[0]-> q1 -p[1]-> ... -> qN, e só qN é final
func _chipDaPalavra(palavra: String) -> AutomatoAFD:
	var a:= AutomatoAFD.new()
	a.nome = palavra
	for i in palavra.length() + 1:
		var est:= EstadoAFD.new()
		est.id = i
		est.nome = "q%d" % i
		est.ehFinal = i == palavra.length()
		a.estados.append(est)
	for i in palavra.length():
		var s:= palavra[i]
		if not a.alfabeto.has(s):
			a.alfabeto.append(s)
		var tr:= TransicaoAFD.new()
		tr.origem = i
		tr.simbolo = s
		tr.destino = i + 1
		a.transicoes.append(tr)
	return a


func _process(delta: float) -> void:
	_espera -= delta
	if _espera <= 0.0:
		_soltarEntidade()
		_espera = rng.randf_range(intervaloMin, intervaloMax)
	_mirar()


func _soltarEntidade() -> void:
	if cenaInimigo == null:
		return
	var civil:= rng.randf() < proporcaoCivis
	var lista: Array[String] = PALAVRAS_CIVIS if civil else PALAVRAS_INIMIGOS
	var e: Inimigo = cenaInimigo.instantiate()
	e.ehCivil = civil
	e.palavra = lista[rng.randi() % lista.size()]
	e.grid = self
	add_child(e)
	e.comecarEm(cantosRota[0])


# cada torre fica com o alvo enquanto ele estiver ao alcance;
# senão pega, entre os que o chip dela aceita, o mais perto
func _mirar() -> void:
	var inimigos:= get_tree().get_nodes_in_group("inimigos")
	for t in _torres:
		var raio:= t.alcance() * BLOCO
		if t.alvoValido() and t.global_position.distance_to(t.alvo.global_position) <= raio:
			continue
		t.soltarAlvo()

		var melhor: Inimigo = null
		var menor:= raio
		for e in inimigos:
			if e.alvejado or e._chegou or not t.aceita(e.palavra):
				continue
			var d:= t.global_position.distance_to(e.global_position)
			if d <= menor:
				menor = d
				melhor = e
		if melhor != null:
			t.definirAlvo(melhor)


func _aoJogar() -> void:
	get_tree().change_scene_to_file(CENA_FASE)


func _aoTutorial() -> void:
	print("Tutorial: ainda não existe")


func _aoOpcoes() -> void:
	print("Opções: ainda não existe")


func _aoSair() -> void:
	get_tree().quit()
