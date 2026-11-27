extends Resource
class_name dadosTorre

@export var id: String = ""
@export var nome: String = ""
@export var icone: Texture2D
@export var scene: PackedScene
@export var cost: int = 0
@export var capacidadeChips: int = 3
@export var ilustracao: Texture2D
@export var alcance: float = 3.0              #raio em células
@export var cadencia: float = 1.0             #tiros por segundo
@export var cenaProjetil: PackedScene        
@export var velocidadeRotacao: float = 180.0   # graus por segundo
