extends Control

func _ready() -> void:
	$Centro/Painel/Opcoes/Ossos.text = "Pontuação: %d pts\n%d de 3 ossos · %d inimigos · Tempo: %s" % [
		Viagem.pontuacao,
		Viagem.ossos.size(),
		Viagem.inimigos_derrotados,
		Viagem.formatar_tempo()
	]
	var painel: PanelContainer = $Centro/Painel
	painel.modulate.a = 0.0
	create_tween().tween_property(painel, "modulate:a", 1.0, 0.45)
	$Centro/Painel/Opcoes/Recomecar.grab_focus()

func recomecar() -> void:
	Som.tocar("botao")
	Viagem.nova_expedicao()

func voltar() -> void:
	Som.tocar("botao")
	Viagem.trocar("res://main_menu.tscn")
