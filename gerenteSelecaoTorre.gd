extends Node

signal torreSelect(data: dadosTorre)
signal torreNaoSelect
signal modo_remocao_alterado(ativo: bool)

var torreSelecionada: dadosTorre = null
var modoRemocao: bool = false

func select(data: dadosTorre) -> void:
	torreSelecionada = data
	torreSelect.emit(data)

func ativarModoRemocao() -> void:
	torreSelecionada = null            # cancela seleção de torre se tinha
	modoRemocao = true
	modo_remocao_alterado.emit(true)

func clear() -> void:
	if torreSelecionada == null and not modoRemocao:
		return
	torreSelecionada = null
	modoRemocao = false
	torreNaoSelect.emit()
	modo_remocao_alterado.emit(false)
	
