extends CanvasLayer

const ICONES := preload("res://sprites/hud_mel.png")
const ROSA := preload("res://scripts/bussola.gd")

var coracoes: HBoxContainer
var contador: Label
var placar: Label
var painel_aviso: PanelContainer
var texto_aviso: Label
var tween_aviso: Tween
var camada_pausa: ColorRect
var botao_som: Button
var botao_continuar: Button

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var moldura := MarginContainer.new()
	moldura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(moldura)
	moldura.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lado in ["left", "top", "right", "bottom"]:
		moldura.add_theme_constant_override("margin_" + lado, 14)

	var coluna := VBoxContainer.new()
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	moldura.add_child(coluna)

	var topo := HBoxContainer.new()
	topo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(topo)

	var painel := PanelContainer.new()
	painel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo := _estilo_painel()
	painel.add_theme_stylebox_override("panel", estilo)
	topo.add_child(painel)

	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 12)
	painel.add_child(linha)
	coracoes = HBoxContainer.new()
	coracoes.add_theme_constant_override("separation", 3)
	linha.add_child(coracoes)
	linha.add_child(VSeparator.new())
	linha.add_child(icone(2))
	contador = Label.new()
	contador.add_theme_color_override("font_color", Color("#fff0cd"))
	linha.add_child(contador)
	linha.add_child(VSeparator.new())
	placar = Label.new()
	placar.add_theme_color_override("font_color", Color("#ffd875"))
	placar.text = "0 pts"
	linha.add_child(placar)

	var espaco_topo := Control.new()
	espaco_topo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	espaco_topo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(espaco_topo)

	var dica_pausa := Label.new()
	dica_pausa.text = "Esc · Pausa"
	dica_pausa.add_theme_color_override("font_color", Color("#fae9c1cc"))
	dica_pausa.add_theme_color_override("font_outline_color", Color("#14100d"))
	dica_pausa.add_theme_constant_override("outline_size", 5)
	dica_pausa.add_theme_font_size_override("font_size", 15)
	dica_pausa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	topo.add_child(dica_pausa)

	# Faixa de aviso (toast) para ossos encontrados e dicas da Arara
	var centro_aviso := CenterContainer.new()
	centro_aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(centro_aviso)
	painel_aviso = PanelContainer.new()
	painel_aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel_aviso.add_theme_stylebox_override("panel", _estilo_painel())
	painel_aviso.modulate.a = 0.0
	painel_aviso.visible = false
	centro_aviso.add_child(painel_aviso)
	texto_aviso = Label.new()
	texto_aviso.add_theme_font_size_override("font_size", 18)
	texto_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto_aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel_aviso.add_child(texto_aviso)

	var espaco := Control.new()
	espaco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	espaco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	coluna.add_child(espaco)

	var bussola := ROSA.new()
	bussola.mel = get_parent() as Node2D
	bussola.custom_minimum_size = Vector2(206, 144)
	bussola.size_flags_horizontal = Control.SIZE_SHRINK_END
	bussola.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(bussola)

	_criar_menu_pausa()

func _estilo_painel() -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("#201b16ed")
	estilo.border_color = Color("#c79656")
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(9)
	for lado in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		estilo.set_content_margin(lado, 9.0)
	return estilo

func _estilo_botao(cor: Color) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = cor
	estilo.set_corner_radius_all(6)
	estilo.border_width_bottom = 2
	estilo.border_color = Color("#c79656")
	return estilo

func _criar_menu_pausa() -> void:
	camada_pausa = ColorRect.new()
	camada_pausa.color = Color(0.05, 0.05, 0.08, 0.68)
	camada_pausa.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	camada_pausa.visible = false
	add_child(camada_pausa)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	camada_pausa.add_child(centro)

	var painel := PanelContainer.new()
	painel.custom_minimum_size = Vector2(400, 0)
	var estilo := _estilo_painel()
	for lado in [SIDE_LEFT, SIDE_RIGHT]:
		estilo.set_content_margin(lado, 28.0)
	for lado in [SIDE_TOP, SIDE_BOTTOM]:
		estilo.set_content_margin(lado, 22.0)
	painel.add_theme_stylebox_override("panel", estilo)
	centro.add_child(painel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	painel.add_child(box)

	var titulo := Label.new()
	titulo.text = "Jogo Pausado"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 32)
	titulo.add_theme_color_override("font_color", Color("#ffd898"))
	box.add_child(titulo)

	var teclas := Label.new()
	teclas.text = "Setas / WASD · Andar    Shift / Z · Correr\nX · Morder    Espaço · Cavar    Q · Bússola"
	teclas.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	teclas.add_theme_font_size_override("font_size", 15)
	teclas.add_theme_color_override("font_color", Color("#e5d5bc"))
	box.add_child(teclas)

	botao_continuar = _criar_botao("Continuar", func() -> void: alternar_pausa(false))
	box.add_child(botao_continuar)

	botao_som = _criar_botao(_rotulo_som(), func() -> void:
		Som.alternar_mudo()
		botao_som.text = _rotulo_som()
		if not Som.mudo:
			Som.tocar("botao")
	)
	box.add_child(botao_som)

	box.add_child(_criar_botao("Recomeçar expedição", func() -> void:
		Som.tocar("botao")
		alternar_pausa(false)
		Viagem.nova_expedicao()
	))

	box.add_child(_criar_botao("Voltar ao menu", func() -> void:
		Som.tocar("botao")
		alternar_pausa(false)
		Viagem.trocar("res://main_menu.tscn")
	))

func _criar_botao(texto: String, acao: Callable) -> Button:
	var btn := Button.new()
	btn.text = texto
	btn.custom_minimum_size = Vector2(0, 42)
	btn.add_theme_font_size_override("font_size", 18)
	btn.add_theme_color_override("font_color", Color("#ffe7bd"))
	btn.add_theme_stylebox_override("normal", _estilo_botao(Color("#47271d")))
	btn.add_theme_stylebox_override("hover", _estilo_botao(Color("#6b3c27")))
	btn.add_theme_stylebox_override("pressed", _estilo_botao(Color("#6b3c27")))
	btn.pressed.connect(acao)
	return btn

func _rotulo_som() -> String:
	return "Som: Desligado" if Som.mudo else "Som: Ligado"

func _unhandled_input(evento: InputEvent) -> void:
	if Viagem.em_transicao or Viagem.vitoria_alcancada:
		return
	var mel := get_parent()
	if mel and "vida_atual" in mel and mel.vida_atual <= 0:
		return
	if evento.is_action_pressed("ui_cancel") and not evento.is_echo():
		alternar_pausa(not get_tree().paused)
		get_viewport().set_input_as_handled()

func alternar_pausa(pausar: bool) -> void:
	get_tree().paused = pausar
	camada_pausa.visible = pausar
	if pausar:
		botao_som.text = _rotulo_som()
		Som.tocar("botao")
		botao_continuar.grab_focus()

func mostrar_aviso(texto: String, cor: Color = Color("#fff0cd")) -> void:
	if tween_aviso and tween_aviso.is_valid():
		tween_aviso.kill()
	texto_aviso.text = texto
	texto_aviso.add_theme_color_override("font_color", cor)
	painel_aviso.visible = true
	painel_aviso.modulate.a = 0.0
	tween_aviso = create_tween()
	tween_aviso.tween_property(painel_aviso, "modulate:a", 1.0, 0.2)
	tween_aviso.tween_interval(2.2)
	tween_aviso.tween_property(painel_aviso, "modulate:a", 0.0, 0.4)
	tween_aviso.tween_callback(func() -> void: painel_aviso.visible = false)

func atualizar_vida(vida: int, vida_maxima: int) -> void:
	for filho in coracoes.get_children():
		coracoes.remove_child(filho)
		filho.queue_free()
	for indice in range(vida_maxima):
		coracoes.add_child(icone(0 if indice < vida else 1))

func atualizar_ossos(ossos: int, total: int) -> void:
	contador.text = "Todos os ossos!" if ossos >= total else "%d / %d ossos" % [ossos, total]

func atualizar_pontuacao(pontos: int) -> void:
	if placar:
		placar.text = "%d pts" % pontos

func icone(indice: int) -> TextureRect:
	var textura := AtlasTexture.new()
	textura.atlas = ICONES
	textura.region = Rect2(indice * 16, 0, 16, 16)
	var imagem := TextureRect.new()
	imagem.texture = textura
	imagem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	imagem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	imagem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	imagem.custom_minimum_size = Vector2(24, 24)
	imagem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return imagem
