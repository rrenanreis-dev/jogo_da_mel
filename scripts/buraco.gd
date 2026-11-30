@tool
extends Area2D

enum Bioma { PRAIA, FLORESTA, NEVE }
enum Conteudo { INIMIGO, OSSO, VAZIO }

const ATLAS := preload("res://sprites/buracos_biomas.png")
const TAMANHO := Vector2i(40, 28)

@export var bioma: Bioma = Bioma.PRAIA:
	set(valor):
		bioma = valor
		atualizar_sprite()
@export var conteudo: Conteudo = Conteudo.VAZIO:
	set(valor):
		conteudo = valor
		atualizar_sprite()
@export var cena_inimigo: PackedScene
@export var cena_osso: PackedScene

var ja_foi_cavado := false
var chave: String
var player_perto := false
var tempo_aviso := 0.0

func _ready() -> void:
	atualizar_sprite()
	if Engine.is_editor_hint():
		return
	var cena := get_tree().current_scene
	if cena == null or not cena.is_ancestor_of(self):
		cena = get_parent()
		while cena.get_parent() != get_tree().root:
			cena = cena.get_parent()
	chave = cena.scene_file_path + "/" + str(cena.get_path_to(self))
	if Viagem.buracos_abertos.has(chave):
		ja_foi_cavado = true
		atualizar_sprite()
		if conteudo == Conteudo.OSSO and not Viagem.ossos.has(chave):
			criar_osso.call_deferred(false)
		if conteudo == Conteudo.INIMIGO and Viagem.inimigos_despertos.has(chave):
			var dados: Array = Viagem.inimigos_despertos[chave]
			if dados[1] > 0:
				criar_inimigo.call_deferred(dados[0], dados[1])
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if player_perto and not ja_foi_cavado:
		tempo_aviso += delta
		queue_redraw()

func _draw() -> void:
	if Engine.is_editor_hint() or not player_perto or ja_foi_cavado:
		return
	var y_base := -38.0 + sin(tempo_aviso * 5.0) * 2.5
	var caixa := Rect2(-46, y_base - 13, 92, 22)
	draw_rect(caixa, Color("#1f1812eb"))
	draw_rect(caixa, Color("#e8bb68"), false, 1.8)
	draw_string(ThemeDB.fallback_font, Vector2(-46, y_base + 3), "Espaço · Cavar", HORIZONTAL_ALIGNMENT_CENTER, 92, 12, Color("#fff2cf"))

func atualizar_sprite() -> void:
	var sprite := get_node_or_null("Sprite2D") as Sprite2D
	if not sprite:
		return
	var coluna := 5 if ja_foi_cavado else 2
	var textura := AtlasTexture.new()
	textura.atlas = ATLAS
	textura.region = Rect2(Vector2(coluna, bioma) * Vector2(TAMANHO), TAMANHO)
	sprite.texture = textura

func _on_body_entered(body: Node2D) -> void:
	if body.has_method("definir_buraco_atual"):
		body.definir_buraco_atual(self)
		player_perto = true
		queue_redraw()

func _on_body_exited(body: Node2D) -> void:
	if body.has_method("limpar_buraco_atual"):
		body.limpar_buraco_atual(self)
		player_perto = false
		queue_redraw()

func revelar_conteudo() -> void:
	if ja_foi_cavado:
		return
	ja_foi_cavado = true
	player_perto = false
	Viagem.buracos_abertos[chave] = true
	atualizar_sprite()
	queue_redraw()
	var player := get_tree().get_first_node_in_group("player") as Node2D
	match conteudo:
		Conteudo.INIMIGO:
			Som.tocar("inimigo_surgir", -4.0, 0.08)
			var desvio := Vector2.RIGHT
			if player and not player.global_position.is_equal_approx(global_position):
				desvio = player.global_position.direction_to(global_position)
			criar_inimigo(global_position + desvio * 22.0, -1)
		Conteudo.OSSO:
			criar_osso(true)
		Conteudo.VAZIO:
			if player:
				player.reagir_buraco_vazio()

func criar_osso(animar: bool) -> void:
	if not cena_osso:
		return
	var osso := cena_osso.instantiate() as Area2D
	osso.chave_buraco = chave
	if "bioma" in osso:
		osso.bioma = bioma
	add_child(osso)
	if animar:
		osso.pular_do_buraco()

func criar_inimigo(ponto: Vector2, vida: int) -> void:
	if not cena_inimigo:
		return
	var inimigo := cena_inimigo.instantiate() as Node2D
	inimigo.perseguicao_continua = true
	inimigo.chave_buraco = chave
	var camada := get_tree().current_scene.get_node("Encontros") as Node2D
	inimigo.position = camada.to_local(ponto)
	camada.add_child(inimigo)
	if vida < 0:
		inimigo.surgir_do_buraco()
	else:
		inimigo.vida_atual = vida
