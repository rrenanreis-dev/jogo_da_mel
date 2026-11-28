extends Control

func _ready() -> void:
	$Centro/Painel/Opcoes/Ossos.text = "%d de 3 ossos encontrados" % Viagem.ossos.size()
	var painel: PanelContainer = $Centro/Painel
	painel.modulate.a = 0.0
	create_tween().tween_property(painel, "modulate:a", 1.0, 0.45)
	$Centro/Painel/Opcoes/Recomecar.grab_focus()

func recomecar() -> void:
	Viagem.nova_expedicao()

func voltar() -> void:
	Viagem.trocar("res://main_menu.tscn")
