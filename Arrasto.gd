extends CanvasLayer

signal terminado

const LIMIAR:= 4.0

@onready var fantasma: TextureRect = $Fantasma

var _candidato: AutomatoAFD = null
var _origem:= Vector2.ZERO
var chip: AutomatoAFD = null
var _torreSobMouse: Torre = null
var grid: Node = null
var lixeira: Lixeira = null

func preparar(c: AutomatoAFD) -> void:
	_candidato = c
	_origem = get_viewport().get_mouse_position()

func emAndamento() -> bool:
	return chip != null

func _input(event: InputEvent) -> void:
	if _candidato == null  and chip == null:
		return
	
	if event is InputEventMouseMotion:
		var pos:= get_viewport().get_mouse_position()
		if chip == null:
			if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
				_candidato = null
				return
			if pos.distance_to(_origem) >= LIMIAR:
				_comecar()
		if chip != null:
			_mover(pos)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.is_pressed():
		if chip != null:
			_soltar()
			get_viewport().set_input_as_handled()
		_candidato = null

func _comecar() -> void:
	chip = _candidato
	_candidato = null
	fantasma.visible = true

func _mover(pos: Vector2) -> void:
	fantasma.position = (pos - fantasma.size / 2.0).floor()
	
	var torre: Torre = null
	if grid != null:
		torre = grid.torreEm(grid.get_global_mouse_position())
	
	if torre != _torreSobMouse:
		_pintar(_torreSobMouse, Color.WHITE)
		_torreSobMouse = torre
	if torre != null:
		_pintar(torre, Color(0.5, 1, 0.5) if torre.podeReceber(chip) else Color(1, 0.5, 0.5))
	
	if _lixeiraValida():
		lixeira.texture = lixeira.texturaEmCima if lixeira.mouseEmCima() else lixeira.texturaIdle

func _soltar() -> void:
	var c:= chip
	
	if _lixeiraValida() and lixeira.mouseEmCima():
		lixeira.texture = lixeira.texturaSelecionada
		var popup:= InventarioChips.pedirRemocao(c)
		popup.respondido.connect(func(_confirmou):
			if _lixeiraValida():
				lixeira.texture = lixeira.texturaIdle)
	elif _torreSobMouse != null and _torreSobMouse.podeReceber(chip):
		_torreSobMouse.colocar(chip)
	
	_pintar(_torreSobMouse, Color.WHITE)
	_torreSobMouse = null
	chip = null
	chip = null
	fantasma.visible = false
	terminado.emit()

func _pintar(torre: Torre, cor: Color) -> void:
	if torre != null and is_instance_valid(torre):
		torre.modulate = cor

func _lixeiraValida() -> bool:
	return lixeira != null and is_instance_valid(lixeira)














	
