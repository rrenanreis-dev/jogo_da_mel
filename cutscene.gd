extends Control
## Cutscene de abertura: o dono da Mel aparece assustador, a carta abre
## e ele vira um bobão apaixonado pela Mel.
## Tudo é montado e animado por código (Godot 4.x), não precisa de AnimationPlayer.

signal finished

## Cena carregada ao final.
@export_file("*.tscn") var next_scene: String = "res://ilhas.tscn"
const NEXT_SCENE_PREFIX := "ilhas"
## Pode deixar vazio: o script procura "pirate_scary.png" sozinho.
@export var scary_texture: Texture2D
## Pode deixar vazio: o script procura "pirate_happy.png" sozinho.
@export var happy_texture: Texture2D
@export var type_speed: float = 0.035 ## segundos por letra

const SEARCH_FOLDERS := ["res://assets/", "res://", "res://Assets/", "res://imagens/", "res://sprites/"]

const LETTER_TEXT := """[font_size=46][b]Querida Mel,[/b][/font_size]

Se você está lendo esta carta, é porque eu não estou mais aí para coçar a sua barriguinha...

Mas não fique triste, minha pequena! Antes de partir, eu escondi [b]vários ossos[/b] por aí, só para você.

Use esse focinho esperto e encontre todos eles. Cada osso é um pedacinho do meu amor.

[right]Com todo o carinho do mundo,
[b]Seu dono[/b][/right]"""

signal _advance

var _pirate: TextureRect
var _envelope: Envelope
var _letter: PanelContainer
var _letter_label: RichTextLabel
var _hint: Label
var _flash: ColorRect
var _fade: ColorRect
var _heart_timer: Timer
var _waiting_input := false
var _type_tween: Tween


var _k := 1.0 # escala das fontes conforme o tamanho da tela


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_k = get_viewport_rect().size.y / 1080.0
	if scary_texture == null:
		scary_texture = _find_texture("pirate_scary.png")
	if happy_texture == null:
		happy_texture = _find_texture("pirate_happy.png")
	_build()
	await get_tree().process_frame # espera o layout calcular os tamanhos
	_play()


# ------------------------------------------------------------------ montagem
func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.03, 0.08)
	_place(bg, 0, 0, 1, 1)
	add_child(bg)

	# Dono (no lugar da Peach) do lado esquerdo
	_pirate = TextureRect.new()
	_pirate.texture = scary_texture
	_pirate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pirate.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_pirate.modulate = Color(1, 1, 1, 0)
	_place(_pirate, 0.01, 0.12, 0.38, 0.95)
	add_child(_pirate)

	# Envelope fechado
	_envelope = Envelope.new()
	_envelope.modulate.a = 0.0
	_place(_envelope, 0.48, 0.28, 0.90, 0.72)
	add_child(_envelope)

	# Carta aberta cobrindo a maior parte da tela
	_letter = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.97, 0.91, 0.76)
	style.border_color = Color(0.55, 0.38, 0.22)
	style.set_border_width_all(6)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(int(56 * _k))
	style.shadow_color = Color(0, 0, 0, 0.5)
	style.shadow_size = 18
	_letter.add_theme_stylebox_override("panel", style)
	_place(_letter, 0.36, 0.05, 0.97, 0.93)
	_letter.visible = false
	add_child(_letter)

	_letter_label = RichTextLabel.new()
	_letter_label.bbcode_enabled = true
	_letter_label.scroll_active = false
	_letter_label.text = LETTER_TEXT.replace("[font_size=46]", "[font_size=%d]" % int(46 * _k))
	_letter_label.add_theme_color_override("default_color", Color(0.25, 0.15, 0.08))
	_letter_label.add_theme_font_size_override("normal_font_size", int(34 * _k))
	_letter_label.add_theme_font_size_override("bold_font_size", int(34 * _k))
	_letter_label.visible_ratio = 0.0
	_letter.add_child(_letter_label)

	_hint = Label.new()
	_hint.text = "Pressione Enter"
	_hint.add_theme_font_size_override("font_size", int(26 * _k))
	_hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_place(_hint, 0.6, 0.94, 0.97, 0.99)
	_hint.visible = false
	add_child(_hint)

	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_flash, 0, 0, 1, 1)
	add_child(_flash)

	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 1)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_fade, 0, 0, 1, 1)
	add_child(_fade)

	_heart_timer = Timer.new()
	_heart_timer.wait_time = 0.3
	_heart_timer.timeout.connect(_spawn_heart)
	add_child(_heart_timer)


func _find_texture(file_name: String) -> Texture2D:
	for folder in SEARCH_FOLDERS:
		var path: String = folder + file_name
		if ResourceLoader.exists(path):
			print("Cutscene: usando ", path)
			return load(path)
	# não achou nas pastas comuns: procura no projeto inteiro
	var found := _search_project(file_name.get_basename().to_lower(), "." + file_name.get_extension())
	if found != "":
		print("Cutscene: usando ", found)
		return load(found)
	push_warning("Cutscene: não achei '%s'. Arraste a imagem no Inspetor." % file_name)
	return null


## Procura no projeto todo um arquivo cujo nome começa com `prefix` e termina com `ext`.
func _search_project(prefix: String, ext: String, dir: String = "res://") -> String:
	var d := DirAccess.open(dir)
	if d == null:
		return ""
	d.list_dir_begin()
	var f := d.get_next()
	while f != "":
		if d.current_is_dir():
			if not f.begins_with(".") and f != "addons":
				var r := _search_project(prefix, ext, dir.path_join(f))
				if r != "":
					return r
		else:
			var clean := f.trim_suffix(".import").trim_suffix(".remap")
			var low := clean.to_lower()
			if low.begins_with(prefix) and low.ends_with(ext):
				return dir.path_join(clean)
		f = d.get_next()
	return ""


func _place(c: Control, l: float, t: float, r: float, b: float) -> void:
	c.set_anchor_and_offset(SIDE_LEFT, l, 0)
	c.set_anchor_and_offset(SIDE_TOP, t, 0)
	c.set_anchor_and_offset(SIDE_RIGHT, r, 0)
	c.set_anchor_and_offset(SIDE_BOTTOM, b, 0)


# ------------------------------------------------------------------ sequência
func _play() -> void:
	_pirate.pivot_offset = _pirate.size / 2
	_envelope.pivot_offset = _envelope.size / 2
	_letter.pivot_offset = _letter.size / 2

	# 1) Abre do preto
	await _tw(_fade, "color:a", 0.0, 1.0).finished

	# 2) Dono aparece ASSUSTADOR: avermelhado, relâmpago e tremida
	var t := create_tween()
	t.tween_property(_pirate, "modulate", Color(0.75, 0.3, 0.3, 1), 0.9)
	await t.finished
	await _lightning()
	_shake(_pirate, 14.0, 0.6)
	await get_tree().create_timer(0.7).timeout

	# 3) Envelope entra
	var env_pos := _envelope.position
	_envelope.position.x += 300
	t = create_tween().set_parallel()
	t.tween_property(_envelope, "modulate:a", 1.0, 0.5)
	t.tween_property(_envelope, "position", env_pos, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await t.finished
	await _wait_input()

	# 4) Envelope vira e a carta aparece
	t = create_tween()
	t.tween_property(_envelope, "scale:x", 0.0, 0.2)
	await t.finished
	_envelope.visible = false
	_letter.visible = true
	_letter.scale = Vector2(0.0, 0.9)
	t = create_tween()
	t.tween_property(_letter, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# 5) Dono vira um BOBÃO apaixonado
	_make_happy()
	await t.finished

	# 6) Texto da carta (efeito máquina de escrever, Enter pula)
	var chars := _letter_label.get_total_character_count()
	_type_tween = create_tween()
	_type_tween.tween_property(_letter_label, "visible_ratio", 1.0, chars * type_speed)
	while _letter_label.visible_ratio < 1.0:
		await get_tree().process_frame
	_type_tween = null
	await _wait_input()

	# 7) Fim
	await _tw(_fade, "color:a", 1.0, 1.0).finished
	_heart_timer.stop()
	finished.emit()
	if next_scene == "" or not ResourceLoader.exists(next_scene):
		next_scene = _search_project(NEXT_SCENE_PREFIX, ".tscn")
		print("Cutscene: próxima cena encontrada: ", next_scene)
	if next_scene != "":
		get_tree().change_scene_to_file(next_scene)


func _make_happy() -> void:
	if happy_texture:
		_pirate.texture = happy_texture
	var t := create_tween().set_parallel()
	t.tween_property(_pirate, "modulate", Color(1.1, 1.0, 1.05, 1), 0.3)
	t.tween_property(_pirate, "scale", Vector2(1.12, 1.12), 0.15)
	t.chain().tween_property(_pirate, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	# balançadinha boba contínua
	var bob := create_tween().set_loops()
	bob.tween_property(_pirate, "rotation_degrees", 4.0, 0.6).set_trans(Tween.TRANS_SINE)
	bob.tween_property(_pirate, "rotation_degrees", -4.0, 0.6).set_trans(Tween.TRANS_SINE)
	_heart_timer.start()


# ------------------------------------------------------------------ efeitos
func _lightning() -> void:
	for i in 2:
		var t := create_tween()
		t.tween_property(_flash, "color:a", 0.85, 0.05)
		t.tween_property(_flash, "color:a", 0.0, 0.25)
		await t.finished


func _shake(node: Control, strength: float, duration: float) -> void:
	var base := node.position
	var t := create_tween()
	for i in int(duration / 0.04):
		t.tween_property(node, "position", base + Vector2(randf_range(-strength, strength), randf_range(-strength, strength)), 0.04)
	t.tween_property(node, "position", base, 0.04)


func _spawn_heart() -> void:
	var h := Heart.new()
	var s := randf_range(26, 48)
	h.size = Vector2(s, s)
	h.pivot_offset = h.size / 2
	h.position = _pirate.position + Vector2(_pirate.size.x * randf_range(0.25, 0.75), _pirate.size.y * 0.15)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(h)
	move_child(h, _letter.get_index()) # corações ficam atrás da carta
	var t := create_tween().set_parallel()
	t.tween_property(h, "position:y", h.position.y - randf_range(150, 260), 1.6)
	t.tween_property(h, "position:x", h.position.x + randf_range(-60, 60), 1.6)
	t.tween_property(h, "modulate:a", 0.0, 1.6).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(h.queue_free)


func _tw(obj: Object, prop: String, value: Variant, time: float) -> Tween:
	var t := create_tween()
	t.tween_property(obj, prop, value, time)
	return t


# ------------------------------------------------------------------ entrada
func _wait_input() -> void:
	_hint.visible = true
	_waiting_input = true
	await _advance
	_hint.visible = false


func _unhandled_input(event: InputEvent) -> void:
	var pressed: bool = event.is_action_pressed("ui_accept")
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		pressed = true
	if not pressed:
		return
	if _type_tween and _type_tween.is_running():
		_type_tween.kill()
		_letter_label.visible_ratio = 1.0
	elif _waiting_input:
		_waiting_input = false
		_advance.emit()


# ------------------------------------------------------------------ desenhos
class Envelope extends Control:
	func _draw() -> void:
		var w := size.x
		var h := size.y
		draw_rect(Rect2(Vector2(8, 10), size), Color(0, 0, 0, 0.4)) # sombra
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.93, 0.84, 0.66))
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.55, 0.38, 0.22), false, 5)
		var flap := PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w / 2, h * 0.55)])
		draw_colored_polygon(flap, Color(0.86, 0.75, 0.56))
		draw_polyline(PackedVector2Array([Vector2(0, 0), Vector2(w / 2, h * 0.55), Vector2(w, 0)]), Color(0.55, 0.38, 0.22), 4)
		# selo de cera
		var c := Vector2(w / 2, h * 0.55)
		var r := h * 0.13
		draw_circle(c, r, Color(0.6, 0.05, 0.08))
		draw_circle(c, r * 0.72, Color(0.75, 0.1, 0.12))
		Heart.draw_heart(self, c - Vector2(r, r) * 0.5, r, Color(0.5, 0.02, 0.05))


class Heart extends Control:
	func _draw() -> void:
		draw_heart(self, Vector2.ZERO, size.x, Color(1, 0.3, 0.45))

	static func draw_heart(ci: CanvasItem, pos: Vector2, s: float, color: Color) -> void:
		ci.draw_circle(pos + Vector2(s * 0.3, s * 0.32), s * 0.27, color)
		ci.draw_circle(pos + Vector2(s * 0.7, s * 0.32), s * 0.27, color)
		ci.draw_colored_polygon(PackedVector2Array([
			pos + Vector2(s * 0.05, s * 0.42),
			pos + Vector2(s * 0.95, s * 0.42),
			pos + Vector2(s * 0.5, s * 0.95),
		]), color)
