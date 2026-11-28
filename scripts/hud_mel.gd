extends CanvasLayer

const ICONES := preload("res://sprites/hud_mel.png")
const ROSA := preload("res://scripts/bussola.gd")

var coracoes: HBoxContainer
var contador: Label

func _ready() -> void:
	var moldura := MarginContainer.new()
	moldura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(moldura)
	moldura.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lado in ["left", "top", "right", "bottom"]:
		moldura.add_theme_constant_override("margin_" + lado, 14)

	var coluna := VBoxContainer.new()
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	moldura.add_child(coluna)
	var painel := PanelContainer.new()
	painel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("#201b16ed")
	estilo.border_color = Color("#c79656")
	estilo.set_border_width_all(2)
	estilo.set_corner_radius_all(9)
	for lado in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		estilo.set_content_margin(lado, 9.0)
	painel.add_theme_stylebox_override("panel", estilo)
	coluna.add_child(painel)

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

	var espaco := Control.new()
	espaco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	espaco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	coluna.add_child(espaco)
	var bussola := ROSA.new()
	bussola.mel = get_parent() as Node2D
	bussola.custom_minimum_size = Vector2(178, 118)
	bussola.size_flags_horizontal = Control.SIZE_SHRINK_END
	bussola.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(bussola)

func atualizar_vida(vida: int, vida_maxima: int) -> void:
	for filho in coracoes.get_children():
		coracoes.remove_child(filho)
		filho.queue_free()
	for indice in range(vida_maxima):
		coracoes.add_child(icone(0 if indice < vida else 1))

func atualizar_ossos(ossos: int, total: int) -> void:
	contador.text = "Todos os ossos!" if ossos >= total else "%d / %d ossos" % [ossos, total]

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
