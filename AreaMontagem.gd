extends Control
class_name AreaMontagem

const raio:= 12.0
const ponta:= 5.0
const folga:= 6.0 
const curvaBase:= 16.0
const amostras:= 16
const tolerancia:= 5.0

@export var cor: Color = Color(0.95, 0.9, 0.35, 0.9) 
@export var corSelecionada: Color = Color(1.0, 0.45, 0.2, 1.0)
@export var texturaInicial: Texture2D

var automato: AutomatoAFD
var ligacaoSelecionada:= Vector2i(-1, -1)
var _trilhas: Dictionary = {}


@onready var _fonte: Font = get_theme_default_font()


func _draw() -> void:
	_trilhas.clear()	
	if automato == null:
		return
	
	var centros:= {}
	for e in automato.estados:
		if e != null:
			centros[e.id] = e.posicaoEditor
	
	var grupos:= {}
	for t in automato.transicoes:
		if t == null:
			continue
		if not centros.has(t.origem) or not centros.has(t.destino):
			continue
			
		var par:= Vector2i(t.origem, t.destino)
		if not grupos.has(par):
			grupos[par] = []
		grupos[par].append(t.simbolo)
	
	for par in grupos:
		var simbolos: Array = grupos[par]
		simbolos.sort()
		
		var rotulo:= ", ".join(PackedStringArray(simbolos))
		
		if par.x == par.y:
			_desenhaLaco(par, centros[par.x], rotulo)
			continue
		
		var temInverso: bool = grupos.has(Vector2i(par.y, par.x))
		var curvatura:= _calcularCurvatura(par, centros, temInverso)
		_desenhaSeta(par, centros[par.x], centros[par.y], rotulo, curvatura)
	
	if texturaInicial != null and centros.has(automato.estadoInicial):
		var centroInicial: Vector2 = centros[automato.estadoInicial]
		var tamanho:= texturaInicial.get_size()
		draw_texture(texturaInicial, centroInicial - Vector2(raio * 1.5 + 1, raio * 1.5 + 1))

func ligacaoEm(pos: Vector2) -> Vector2i:
	var melhor:=  Vector2i(-1, -1)
	var melhorDistancia:= tolerancia
	for par in _trilhas:
		var pts: PackedVector2Array = _trilhas[par]
		for i in range(pts.size() - 1):
			var maisProximo:= Geometry2D.get_closest_point_to_segment(pos, pts[i], pts[i + 1])
			var d:= pos.distance_to(maisProximo)
			if d < melhorDistancia:
				melhorDistancia = d
				melhor = par
	return melhor

func _corDe(par: Vector2i) -> Color:
	return corSelecionada if par == ligacaoSelecionada else cor

func _calcularCurvatura(par: Vector2i, centros: Dictionary, temInverso: bool) -> float:
	var orig: Vector2 = centros[par.x]
	var dest: Vector2 = centros[par.y]
	var delta:= dest - orig
	var comprimento:= delta.length()
	
	if comprimento < 1.0:
		return 0.0
	
	var direcao:= delta/comprimento
	var perp:= Vector2(-direcao.y, direcao.x)
	
	var curvatura:= curvaBase if temInverso else 0.0
	
	for id in centros:
		if id == par.x or id == par.y:
			continue
		
		var c: Vector2 = centros[id]
		var t:= clampf((c - orig).dot(direcao), 0.0, comprimento)
		if t < raio or t > comprimento - raio:
			continue
		
		var maisProximo:= orig + direcao * t
		var distancia:= c.distance_to(maisProximo)
		if distancia >= raio + folga:
			continue
		
		var lado:= signf(perp.dot(c - orig))
		if lado == 0.0:
			lado = 1.0
			
		var desejado:= -lado * (raio + folga - distancia) * 2
		if absf(desejado) > absf(curvatura):
			curvatura = desejado
	
	return curvatura

func _desenhaLaco(par: Vector2i, centro: Vector2, simbolos: String) -> void:
	var c:= _corDe(par)
	var raioLaco:= raio * 0.7
	var centroLaco:= centro + Vector2(0, -raio - raioLaco * 0.5)
	var pts:= PackedVector2Array()
	
	for i in range(21):
		pts.append(centroLaco + Vector2.from_angle(TAU * i/20.0) * raioLaco)
	_trilhas[par] = pts
	
	draw_polyline(pts, c, 1.0, false)
	draw_string(_fonte, centroLaco + Vector2(raioLaco + 2, 0), simbolos, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, c)

func _desenhaSeta(par: Vector2i, orig: Vector2, dest: Vector2, simbolos: String, curvatura: float) -> void:
	var delta:= dest - orig
	if delta.length() < 1.0:
		return
	
	var direcao:= delta.normalized()
	var perp:= Vector2(-direcao.y, direcao.x) #perpendicular
	
	var controle:= (orig + dest) * 0.5 + perp * curvatura
	
	var pontos:= PackedVector2Array()
	for i in range(amostras + 1):
		var t:= float(i) / float(amostras)
		var p:= _bezier(orig, controle, dest, t)
		if p.distance_to(orig) < raio or p.distance_to(dest) < raio:
			continue
		pontos.append(p)
		
	if pontos.size() < 2:
		return
	
	_trilhas[par] = pontos
	var c:= _corDe(par)
	
	draw_polyline(pontos, cor, 1.0, false)
	
	var fim:= pontos[pontos.size() - 1]
	var dirPonta:= (fim - pontos[pontos.size() - 2]).normalized()
	var perpPonta:= Vector2(-dirPonta.y, dirPonta.x)
	var base:= fim - dirPonta * ponta
	
	draw_polygon(
		PackedVector2Array([fim, base + perpPonta * (ponta * 0.5), base - perpPonta * (ponta * 0.5)]),
		PackedColorArray([c, c, c])
	)
	
	var meio:= _bezier(orig, controle, dest, 0.5)
	var afastamento:=  perp * (7.0 if curvatura >= 0.0 else -7.0)
	draw_string(_fonte, meio + afastamento, simbolos, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, c)
	
	

func _bezier(p0: Vector2, p1: Vector2, p2: Vector2, t: float) -> Vector2:
	var u:= 1.0 - t
	return u * u * p0 + 2 * u * t * p1 + t * t * p2 
