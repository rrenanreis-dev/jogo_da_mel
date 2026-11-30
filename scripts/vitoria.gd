extends Control

func _ready() -> void:
	Som.tocar("vitoria", -2.0, 0.0)
	$Centro/Painel/Opcoes/Resumo.text = "Pontuação final: %d pts\nOssos: %d / 3   ·   Inimigos: %d   ·   Tempo: %s" % [
		Viagem.pontuacao,
		Viagem.ossos.size(),
		Viagem.inimigos_derrotados,
		Viagem.formatar_tempo()
	]
	var painel: PanelContainer = $Centro/Painel
	painel.modulate.a = 0.0
	create_tween().tween_property(painel, "modulate:a", 1.0, 0.45)
	$Centro/Painel/Opcoes/JogarNovamente.grab_focus()

func jogar_novamente() -> void:
	Som.tocar("botao")
	Viagem.nova_expedicao()

func voltar() -> void:
	Som.tocar("botao")
	Viagem.trocar("res://main_menu.tscn")
