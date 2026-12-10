extends Resource

class_name AutomatoAFD

const CUSTO_ESTADO:= 10
const CUSTO_TRANSICAO:= 5

@export var nome: String = ""
@export var alfabeto: Array[String] = []
@export var estados: Array[EstadoAFD] = []
@export var transicoes: Array[TransicaoAFD] = []
@export var estadoInicial: int = 0

var _tabela: Dictionary = {}
var _porId: Dictionary = {}
var _compilado: bool = false

# preço em bits para instalar este chip numa torre
func custo() -> int:
	return CUSTO_ESTADO * estados.size() + CUSTO_TRANSICAO * transicoes.size()

func compilar() -> void:
	_tabela.clear()
	_porId.clear()
	
	for estado in estados:
		if estado == null:
			continue
		_porId[estado.id] = estado
	
	for t in transicoes:
		if t == null:
			continue
		if not _tabela.has(t.origem):
			_tabela[t.origem] = {}
		_tabela[t.origem][t.simbolo] = t.destino
		
	_compilado = true
	
	
func invalidar() -> void:
	_compilado = false

func simular(palavra: String) -> Array[int]:
	if not _compilado:
		compilar()
	
	var trilha: Array[int] = []
	trilha.append(estadoInicial)
	var atual:= estadoInicial
	
	for simbolo in palavra:
		if not _tabela.has(atual):
			return trilha
		if not _tabela[atual].has(simbolo):
			return trilha
		atual = _tabela[atual][simbolo]
		trilha.append(atual)
	
	return trilha
	
func estadoEhFinal(id: int) -> bool:
	if not _compilado:
		compilar()
	if not _porId.has(id):
		return false
	return _porId[id].ehFinal

func aceita(palavra: String) -> bool:
	var trilha := simular(palavra)
	if trilha.size() != palavra.length() + 1:
		return false
	return estadoEhFinal(trilha.back())
	


func validar() -> Array[String]:
	var problemas: Array[String] = []
	var idsVistos:= {}
	
	for estado in estados:
		if estado == null:
			problemas.append("Há um estado vazio na lista.")
			continue
		if idsVistos.has(estado.id):
			problemas.append("Dois estados com o mesmo id: %d." % estado.id)
		idsVistos[estado.id] = true
		
	if estados.is_empty():
		problemas.append("O autômato não tem nenhum estado.") 
	elif not idsVistos.has(estadoInicial):
		problemas.append("O estado inicial (%d) não existe." % estadoInicial)
	
	var temFinal:= false
	for estado in estados:
		if estado != null  and estado.ehFinal:
			temFinal = true
			break
	if not temFinal:
		problemas.append("O autômato não tem nenhum estado de aceitação.")
	
	for simbolo in alfabeto:
		if simbolo.length() != 1:
			problemas.append("Símbolo do alfabeto precisa ter 1 caractere: '%s'." % simbolo)
	
	var paresVistos:= {}
	for t in transicoes:
		if t == null:
			problemas.append("Há uma transição vazia na lista.")
			continue
		if not idsVistos.has(t.origem):
			problemas.append("Transição saindo de estado inexistente: %d." % t.origem)
		if not idsVistos.has(t.destino):
			problemas.append("Transição chegando em estado inexistente: %d." % t.destino)
		if not alfabeto.has(t.simbolo):
			problemas.append("Símbolo fora do alfabeto: '%s'." % t.simbolo)
	
		var chave:= "%d|%s" % [t.origem, t.simbolo]
		if paresVistos.has(chave):
			problemas.append("Não determinismo: duas saídas de %d com '%s'." % [t.origem, t.simbolo])
		paresVistos[chave] = true
	return problemas
		
func copiar() -> AutomatoAFD:
	var novo:= AutomatoAFD.new()
	novo.receberDe(self)
	return novo

func receberDe(outro: AutomatoAFD) -> void:
	nome = outro.nome
	estadoInicial = outro.estadoInicial
	
	alfabeto.clear()
	for s in outro.alfabeto:
		alfabeto.append(s)
	
	estados.clear()
	for e in outro.estados:
		if e ==  null:
			continue
		var c:= EstadoAFD.new()
		c.id = e.id
		c.nome = e.nome
		c.ehFinal = e.ehFinal
		c.posicaoEditor = e.posicaoEditor
		estados.append(c)
	
	transicoes.clear()
	for t in outro.transicoes:
		if t == null:
			continue
		var c:= TransicaoAFD.new()
		c.origem = t.origem
		c.simbolo = t.simbolo
		c.destino = t.destino
		transicoes.append(c)
		
	invalidar()
	







	
