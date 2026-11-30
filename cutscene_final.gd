extends Control

@export_file("*.tscn") var proxima_cena: String = "res://vitoria.tscn"
@export var velocidade_texto := 0.032

const TRECHOS: Array[String] = [
	"Com todos os ossos encontrados e o último firme na boca, Mel se senta à beira da ilha e olha para o céu estrelado...",
	"No silêncio da noite, uma estrela brilha mais forte lá em cima — como se o seu dono estivesse sorrindo para ela mais uma vez.",
	"A jornada chegou ao fim. Cada osso guardado é a certeza de que o amor dele sempre vai iluminar o caminho da Mel."
]

var _indice := 0
var _digitando := false
var _encerrando := false
var _tween_texto: Tween
var _arte: TextureRect
var _texto: RichTextLabel
var _dica: Label
var _tempo_dica := 0.0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_montar_cena()
	Som.tocar("vitoria", -5.0, 0.0)
	await get_tree().process_frame
	if is_instance_valid(_arte):
		_arte.pivot_offset = _arte.size * 0.5
		var zoom := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		zoom.tween_property(_arte, "scale", Vector2(1.06, 1.06), 14.0)
	_mostrar_trecho(0)

func _process(delta: float) -> void:
	if is_instance_valid(_dica) and _dica.visible:
		_tempo_dica += delta
		_dica.modulate.a = 0.55 + 0.45 * sin(_tempo_dica * 3.6)

func _unhandled_input(evento: InputEvent) -> void:
	if _encerrando:
		return
	var avancar: bool = evento.is_action_pressed("ui_accept") \
		or evento.is_action_pressed("ui_cancel") \
		or (evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT) \
		or (evento is InputEventKey and evento.pressed and not evento.echo and evento.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER])
	if not avancar:
		return
	get_viewport().set_input_as_handled()
	if _digitando:
		if _tween_texto:
			_tween_texto.kill()
		_texto.visible_ratio = 1.0
		_digitando = false
		_dica.visible = true
	else:
		Som.tocar("botao", -8.0, 0.05)
		if _indice + 1 < TRECHOS.size():
			_mostrar_trecho(_indice + 1)
		else:
			_encerrando = true
			Viagem.trocar(proxima_cena)

func _mostrar_trecho(idx: int) -> void:
	_indice = idx
	_digitando = true
	_dica.visible = false
	_dica.text = "Enter ou Clique · Ver pontuação ★" if idx == TRECHOS.size() - 1 else "Enter ou Clique · Continuar ▸"
	_texto.text = TRECHOS[idx]
	_texto.visible_ratio = 0.0
	if _tween_texto:
		_tween_texto.kill()
	var duracao := maxf(1.2, TRECHOS[idx].length() * velocidade_texto)
	_tween_texto = create_tween()
	_tween_texto.tween_property(_texto, "visible_ratio", 1.0, duracao)
	_tween_texto.tween_callback(func() -> void:
		_digitando = false
		_dica.visible = true
	)

func _montar_cena() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color("#080d1c")
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)

	_arte = TextureRect.new()
	_arte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_arte.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_arte.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_arte.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists("res://sprites/cutscene_final_mel.jpg"):
		_arte.texture = load("res://sprites/cutscene_final_mel.jpg")
	elif ResourceLoader.exists("res://sprites/cutscene_final_mel.png"):
		_arte.texture = load("res://sprites/cutscene_final_mel.png")
	add_child(_arte)

	var efeito_ceu := _CeuAnimado.new()
	efeito_ceu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	efeito_ceu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(efeito_ceu)

	var caixa := PanelContainer.new()
	caixa.anchor_left = 0.07
	caixa.anchor_right = 0.93
	caixa.anchor_top = 0.77
	caixa.anchor_bottom = 0.97
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.05, 0.08, 0.16, 0.84)
	estilo.border_color = Color("#f1d08a")
	estilo.set_border_width_all(3)
	estilo.set_corner_radius_all(14)
	estilo.content_margin_left = 28
	estilo.content_margin_right = 28
	estilo.content_margin_top = 18
	estilo.content_margin_bottom = 16
	caixa.add_theme_stylebox_override("panel", estilo)
	add_child(caixa)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	caixa.add_child(vbox)

	_texto = RichTextLabel.new()
	_texto.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_texto.scroll_active = false
	_texto.fit_content = false
	_texto.add_theme_color_override("default_color", Color("#fff5dc"))
	_texto.add_theme_font_size_override("normal_font_size", 20)
	vbox.add_child(_texto)

	_dica = Label.new()
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_dica.add_theme_color_override("font_color", Color("#f5d68a"))
	_dica.add_theme_font_size_override("font_size", 15)
	_dica.visible = false
	vbox.add_child(_dica)


class _CeuAnimado extends Control:
	var _t := 0.0
	var _estrelas: Array[Dictionary] = []
	var _vagalumes: Array[Dictionary] = []
	var _cadente_tempo := 1.4
	var _cadente_prog := -1.0
	var _cadente_inicio := Vector2.ZERO
	var _cadente_vel := Vector2.ZERO

	func _ready() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 20261129
		for i in range(34):
			_estrelas.append({
				"u": rng.randf_range(0.04, 0.96),
				"v": rng.randf_range(0.04, 0.44),
				"r": rng.randf_range(1.4, 3.0),
				"fase": rng.randf_range(0.0, TAU),
				"vel": rng.randf_range(1.6, 3.8),
				"dourada": (i % 5 == 0)
			})
		for i in range(12):
			_vagalumes.append({
				"u": rng.randf_range(0.08, 0.92),
				"v": rng.randf_range(0.48, 0.72),
				"fase": rng.randf_range(0.0, TAU),
				"vel": rng.randf_range(0.6, 1.4)
			})

	func _process(delta: float) -> void:
		_t += delta
		if _cadente_prog >= 0.0:
			_cadente_prog += delta * 1.35
			if _cadente_prog > 1.0:
				_cadente_prog = -1.0
				_cadente_tempo = randf_range(2.8, 5.2)
		else:
			_cadente_tempo -= delta
			if _cadente_tempo <= 0.0:
				_cadente_prog = 0.0
				_cadente_inicio = Vector2(randf_range(0.18, 0.72), randf_range(0.06, 0.22))
				_cadente_vel = Vector2(randf_range(0.22, 0.34), randf_range(0.11, 0.18))
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		for e in _estrelas:
			var vel_e: float = float(e["vel"])
			var fase_e: float = float(e["fase"])
			var raio_e: float = float(e["r"])
			var brilho: float = 0.30 + 0.70 * (0.5 + 0.5 * sin(_t * vel_e + fase_e))
			var pos := Vector2(float(e["u"]) * w, float(e["v"]) * h)
			var cor: Color = Color("#ffe9a6") if bool(e["dourada"]) else Color("#eef5ff")
			cor.a = brilho * 0.85
			draw_circle(pos, raio_e * (0.75 + 0.35 * brilho), cor)
			if brilho > 0.78:
				var cruz: float = raio_e * 2.4
				var c2: Color = cor
				c2.a = (brilho - 0.78) * 2.6
				draw_line(pos - Vector2(cruz, 0), pos + Vector2(cruz, 0), c2, 1.2)
				draw_line(pos - Vector2(0, cruz), pos + Vector2(0, cruz), c2, 1.2)

		if _cadente_prog >= 0.0:
			var cabeca := Vector2(
				(_cadente_inicio.x + _cadente_vel.x * _cadente_prog) * w,
				(_cadente_inicio.y + _cadente_vel.y * _cadente_prog) * h
			)
			var cauda := cabeca - Vector2(_cadente_vel.x * w, _cadente_vel.y * h) * 0.28
			var alpha: float = sin(_cadente_prog * PI)
			draw_line(cauda, cabeca, Color(1.0, 0.94, 0.72, alpha * 0.85), 2.2)
			draw_circle(cabeca, 3.2, Color(1.0, 0.98, 0.88, alpha))

		for v in _vagalumes:
			var vel_v: float = float(v["vel"])
			var fase_v: float = float(v["fase"])
			var px: float = (float(v["u"]) + 0.018 * sin(_t * vel_v + fase_v)) * w
			var py: float = (float(v["v"]) + 0.022 * cos(_t * vel_v * 0.8 + fase_v)) * h
			var a: float = 0.20 + 0.55 * (0.5 + 0.5 * sin(_t * 2.2 + fase_v))
			draw_circle(Vector2(px, py), 4.5, Color(1.0, 0.88, 0.48, a * 0.28))
			draw_circle(Vector2(px, py), 1.8, Color(1.0, 0.95, 0.68, a))
