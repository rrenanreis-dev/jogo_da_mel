extends Control

@onready var botoes: VBoxContainer = $Arte/Botoes
@onready var instrucoes: VBoxContainer = $Arte/Instrucoes

func _ready() -> void:
	$Arte/Botoes/Jogar.grab_focus()

func _unhandled_input(evento: InputEvent) -> void:
	if instrucoes.visible and evento.is_action_pressed("ui_cancel"):
		mostrar_controles(false)
		get_viewport().set_input_as_handled()

func jogar() -> void:
	Som.tocar("botao")
	Viagem.novo_jogo()

func sair() -> void:
	Som.tocar("botao")
	get_tree().quit()

func mostrar_controles(mostrar: bool) -> void:
	Som.tocar("botao")
	botoes.visible = not mostrar
	instrucoes.visible = mostrar
	if mostrar:
		$Arte/Instrucoes/Voltar.grab_focus()
	else:
		$Arte/Botoes/Controles.grab_focus()
