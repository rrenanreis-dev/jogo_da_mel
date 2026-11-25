extends CharacterBody2D

@export var speed: float = 200.0
@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

var esta_cavando: bool = false
var esta_atacando: bool = false
var buraco_atual = null
var direcao_olhando: Vector2 = Vector2.DOWN

# === SISTEMA DE ATAQUE (MORDIDA) ===
@export var dano_ataque: int = 1
@export var alcance_ataque: float = 130.0
var pode_atacar: bool = true

# === SISTEMA DE OSSOS ===
var ossos_coletados: int = 0
var total_ossos: int = 3

# === SISTEMA DE VIDA E DANO ===
@export var vida_maxima: int = 3
var vida_atual: int = 3

@export var label_vida_path: NodePath
var label_vida: Label

var esta_levando_dano: bool = false
var invencivel: bool = false

func _ready() -> void:
	vida_atual = vida_maxima

	if not label_vida_path.is_empty():
		label_vida = get_node_or_null(label_vida_path)
	else:
		label_vida = get_tree().get_first_node_in_group("hud_vida")

	atualizar_hud_vida()
	atualizar_hud_ossos()

func _physics_process(_delta: float) -> void:
	if esta_cavando or esta_atacando:
		return

	if esta_levando_dano:
		move_and_slide()
		return

	var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	velocity = direction * speed
	move_and_slide()

	if direction != Vector2.ZERO:
		direcao_olhando = direction.normalized()
		animated_sprite.play()

		if abs(direction.y) > abs(direction.x):
			if direction.y < 0:
				animated_sprite.animation = "cima"
				animated_sprite.flip_h = false
			else:
				animated_sprite.animation = "baixo"
				animated_sprite.flip_h = false
		else:
			animated_sprite.animation = "lado"
			animated_sprite.flip_h = (direction.x < 0)
	else:
		animated_sprite.stop()

	if Input.is_action_just_pressed("atacar"):
		atacar()

	if Input.is_action_just_pressed("ui_accept"):
		if buraco_atual != null and not buraco_atual.ja_foi_cavado:
			iniciar_cavar()

# =================================
# SISTEMA DE ATAQUE
# =================================
func atacar() -> void:
	if not pode_atacar or esta_cavando or esta_levando_dano:
		return

	pode_atacar = false
	esta_atacando = true
	velocity = Vector2.ZERO

	var animacao_ataque := ""

	if abs(direcao_olhando.y) > abs(direcao_olhando.x):
		if direcao_olhando.y < 0:
			animacao_ataque = "mordida_cima"
			animated_sprite.flip_h = false
		else:
			animacao_ataque = "mordida_baixo"
			animated_sprite.flip_h = false
	else:
		animacao_ataque = "mordida_lado"
		animated_sprite.flip_h = (direcao_olhando.x < 0)

	var animacao_existe := animated_sprite.sprite_frames != null and animated_sprite.sprite_frames.has_animation(animacao_ataque)

	if animacao_existe:
		animated_sprite.play(animacao_ataque)
	else:
		print("ERRO: Animação não encontrada: ", animacao_ataque)

	causar_dano_no_inimigo()
	print("Mel deu uma mordida!")

	if animacao_existe:
		await animated_sprite.animation_finished
	else:
		await get_tree().create_timer(0.3).timeout

	if not is_instance_valid(self):
		return

	esta_atacando = false
	pode_atacar = true
	animated_sprite.animation = "baixo"

func causar_dano_no_inimigo() -> void:
	var inimigos := get_tree().get_nodes_in_group("inimigos")

	if inimigos.is_empty():
		print("AVISO: Nenhum inimigo encontrado no grupo 'inimigos'.")
		return

	var acertou := false

	for inimigo in inimigos:
		if not is_instance_valid(inimigo) or inimigo.is_queued_for_deletion():
			continue
		if inimigo.get("morto") == true:
			continue

		var diferenca: Vector2 = inimigo.global_position - global_position
		var distancia: float = diferenca.length()

		if distancia <= 0.0 or distancia > alcance_ataque:
			continue

		var direcao_inimigo := diferenca.normalized()
		var alinhamento := direcao_olhando.dot(direcao_inimigo)

		# 0.3 representa um cone frontal amplo (~72 graus para cada lado)
		if alinhamento < 0.3:
			continue

		if inimigo.has_method("levar_dano"):
			inimigo.levar_dano(dano_ataque)
			print("MORDIDA ACERTOU O INIMIGO! Dano causado: ", dano_ataque)
			acertou = true

	if not acertou:
		print("A MORDIDA NÃO ACERTOU NENHUM INIMIGO!")

# =================================
# ESCAVAÇÃO E REAÇÃO A BURACOS
# =================================
func definir_buraco_atual(buraco) -> void:
	buraco_atual = buraco

func iniciar_cavar() -> void:
	esta_cavando = true
	velocity = Vector2.ZERO
	animated_sprite.play("cavando")

	if not animated_sprite.animation_finished.is_connected(_on_animacao_cavar_terminou):
		animated_sprite.animation_finished.connect(_on_animacao_cavar_terminou)

func _on_animacao_cavar_terminou() -> void:
	if animated_sprite.animation_finished.is_connected(_on_animacao_cavar_terminou):
		animated_sprite.animation_finished.disconnect(_on_animacao_cavar_terminou)

	esta_cavando = false
	animated_sprite.animation = "baixo"

	if buraco_atual != null:
		buraco_atual.revelar_conteudo()

func fazer_salto_evasivo() -> void:
	esta_levando_dano = true

	var direcao_fuga := Vector2(0, 1)
	if buraco_atual != null:
		direcao_fuga = (global_position - buraco_atual.global_position).normalized()
		if direcao_fuga == Vector2.ZERO:
			direcao_fuga = Vector2(0, 1)

	var tween_salto := create_tween()
	var alvo_pos := global_position + (direcao_fuga * 40.0)
	tween_salto.tween_property(self, "global_position", alvo_pos, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	await tween_salto.finished
	if is_instance_valid(self):
		esta_levando_dano = false

func reagir_buraco_vazio() -> void:
	esta_levando_dano = true
	velocity = Vector2.ZERO

	if animated_sprite.sprite_frames.has_animation("triste"):
		animated_sprite.play("triste")
	elif animated_sprite.sprite_frames.has_animation("desapontada"):
		animated_sprite.play("desapontada")
	else:
		animated_sprite.play("baixo")

	print("Mel cavou e não achou nada... que decepção!")

	await get_tree().create_timer(0.8).timeout
	if not is_instance_valid(self):
		return

	esta_levando_dano = false
	animated_sprite.animation = "baixo"

# =================================
# COLETAR OSSOS E HUD
# =================================
func coletar_osso() -> void:
	if ossos_coletados < total_ossos:
		ossos_coletados += 1
		print("Osso coletado! Total: ", ossos_coletados, "/", total_ossos)
		atualizar_hud_ossos()

		if ossos_coletados >= total_ossos:
			print("Parabéns! A Mel coletou todos os ossos!")

func atualizar_hud_ossos() -> void:
	var hud_ossos = get_tree().get_first_node_in_group("hud_ossos")
	if hud_ossos:
		hud_ossos.text = str(ossos_coletados) + "/" + str(total_ossos)

func atualizar_hud_vida() -> void:
	var hud = get_tree().get_first_node_in_group("hud_vida")
	if hud:
		hud.text = "       " + str(vida_atual)
	elif label_vida and is_instance_valid(label_vida):
		label_vida.text = "      " + str(vida_atual)

# =================================
# RECEBER DANO E GAME OVER
# =================================
func levar_dano(quantidade: int, direcao_empurrao: Vector2) -> void:
	if esta_levando_dano or invencivel:
		return

	vida_atual -= quantidade
	print("Mel levou dano! Vida restante: ", vida_atual)

	atualizar_hud_vida()

	if vida_atual <= 0:
		game_over()
		return

	esta_levando_dano = true
	invencivel = true

	if animated_sprite.sprite_frames.has_animation("espantada"):
		animated_sprite.play("espantada")
	else:
		animated_sprite.play("baixo")

	piscar_sprite()

	var tween_salto := create_tween()
	var alvo_pos := global_position + (direcao_empurrao * 60.0)
	tween_salto.tween_property(self, "global_position", alvo_pos, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	await tween_salto.finished
	if not is_instance_valid(self):
		return

	esta_levando_dano = false

	await get_tree().create_timer(0.4).timeout
	if not is_instance_valid(self):
		return

	var inimigo = get_tree().get_first_node_in_group("inimigos")
	if inimigo and is_instance_valid(inimigo):
		var distancia := global_position.distance_to(inimigo.global_position)
		if distancia < 35.0:
			var direcao_escape: Vector2 = (global_position - inimigo.global_position).normalized()
			if direcao_escape == Vector2.ZERO:
				direcao_escape = Vector2(0, 1)
			global_position += direcao_escape * 30.0

	invencivel = false

func piscar_sprite() -> void:
	var tween := create_tween()
	for i in range(3):
		tween.tween_property(animated_sprite, "modulate", Color(1, 0.3, 0.3, 0.4), 0.05)
		tween.tween_property(animated_sprite, "modulate", Color(1, 1, 1, 1), 0.05)

func game_over() -> void:
	print("GAME OVER! A Mel perdeu todas as vidas.")
	get_tree().reload_current_scene()
