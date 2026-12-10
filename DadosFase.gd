extends Resource
class_name DadosFase

# Tudo que descreve uma fase. Cada fase é um arquivo .tres deste tipo.

@export var totalRounds:= 40

@export_group("Linguagens")
@export var chegadas: Array[int] = [1, 1, 11, 21, 31]     # round em que cada linguagem aparece
@export var niveis: Array[Vector2i] = [Vector2i(1, 1), Vector2i(1, 1), Vector2i(1, 2),
		Vector2i(2, 2), Vector2i(2, 3)]                    # nível mínimo (x) e máximo (y) de cada uma

@export_group("Ondas")
@export var entidadesBase:= 7                  # round r tem entidadesBase + r entidades
@export var picos: Array[int] = [10, 20, 30, 40]
@export var multiplicadorPico:= 1.4
@export var respiros: Array[int] = [11, 21, 31]
@export var multiplicadorRespiro:= 0.6
@export var intervaloInicial:= 1.2             # segundos entre entidades no round 1
@export var intervaloFinal:= 0.5               # ... e no último
@export_range(0.0, 1.0) var proporcaoCivis:= 0.3

@export_group("Bônus")
@export var bonusRound:= 25                    # fim do round r rende bonusRound + r
@export var bonusLinguagem:= 150


func entidades(r: int) -> int:
	var n:= float(entidadesBase + r)
	if picos.has(r):
		n *= multiplicadorPico
	elif respiros.has(r):
		n *= multiplicadorRespiro
	return maxi(roundi(n), 1)


func intervalo(r: int) -> float:
	return lerpf(intervaloInicial, intervaloFinal, float(r - 1) / maxi(totalRounds - 1, 1))


# quantas linguagens aparecem no round r
func chegamEm(r: int) -> int:
	return chegadas.count(r)


func bonusFimDeRound(r: int) -> int:
	return bonusRound + r
