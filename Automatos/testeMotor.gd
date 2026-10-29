extends Node

const CAMINHO_AFD := "res://Automatos/terminaEmAb.tres"

func _ready() -> void:
	var afd: AutomatoAFD = load(CAMINHO_AFD)
	if afd == null:
		push_error("Não consegui carregar " + CAMINHO_AFD)
		return

	print("chip: '", afd.nome, "'   alfabeto: ", afd.alfabeto)
	print("estados: ", afd.estados.size(), "   transições: ", afd.transicoes.size())

	print("--- validação ---")
	var problemas := afd.validar()
	if problemas.is_empty():
		print("autômato válido")
	else:
		for p in problemas:
			print("  ", p)

	print("--- simulação ---")
	_conferir(afd, "ab", true)
	_conferir(afd, "aab", true)
	_conferir(afd, "babab", true)
	_conferir(afd, "ba", false)
	_conferir(afd, "abb", false)
	_conferir(afd, "", false)
	_conferir(afd, "abc", false)


func _conferir(afd: AutomatoAFD, palavra: String, esperado: bool) -> void:
	var obtido := afd.aceita(palavra)
	var marca := "ok    " if obtido == esperado else "FALHOU"
	print("%s '%s' -> %s   trilha: %s" % [marca, palavra, obtido, afd.simular(palavra)])
