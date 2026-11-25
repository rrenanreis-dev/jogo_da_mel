extends CharacterBody2D

@export var velocidade: float = 110.0
@export var dano: int = 1

# =================================
# VIDA DO INIMIGO
# =================================
@export var vida_maxima: int = 3
var vida_atual: int = 3
var morto: bool = false

# =================================
# REFERÊNCIAS
# =================================
@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
var player: Node2D = null

# =================================
# ESTADOS
# =================================
var esta_acordando: bool = false
var esta_recuando: bool = false
var direcao_recuo: Vector2 = Vector2.ZERO

func _ready() -> void:
	vida_atual = vida_maxima
	add_to_group("inimigos")

	player = get_tree().get_first_node_in_group("player")

	if has_node("AreaDano"):
		if not $AreaDano.body_entered.is_connected(_on_area_dano_body_entered):
			$AreaDano.body_entered.connect(_on_area_dano_body_entered)

# =================================
# MOVIMENTAÇÃO DO INIMIGO
# =================================
func _physics_process(delta: float) -> void:
	if morto or esta_acordando:
		return

	if esta_recuando:
		if direcao_recuo != Vector2.ZERO:
			global_position += direcao_recuo * (velocidade * 1.5) * delta
		return

	if player == null or not is_instance_valid(player):
		return

	var distancia := global_position.distance_to(player.global_position)

	if distancia > 22.0:
		var direcao := global_position.direction_to(player.global_position)
		velocity = direcao * velocidade
		move_and_slide()
	else:
		velocity = Vector2.ZERO
		verificar_dano_continuo()

# =================================
# SURGIR DO BURACO
# =================================
func surgir_do_buraco() -> void:
	if morto:
		return

	esta_acordando = true
	var posicao_original := global_position
	global_position = posicao_original - Vector2(0, 40)
	scale = Vector2(0.3, 0.3)
	modulate.a = 0.0

	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "global_position", posicao_original, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector2(1.0, 1.0), 0.3)
	tween.tween_property(self, "modulate:a", 1.0, 0.2)

	await tween.finished
	if morto or not is_instance_valid(self):
		return

	esta_acordando = false

# =================================
# RECEBER DANO DA MEL
# =================================
func levar_dano(quantidade: int) -> void:
	if morto or esta_acordando or esta_recuando:
		return

	vida_atual -= quantidade

	print("==============================")
	print("INIMIGO LEVOU DANO!")
	print("Dano recebido: ", quantidade)
	print("Vida restante: ", vida_atual)
	print("==============================")

	if vida_atual <= 0:
		morrer()
	else:
		piscar_inimigo()
		pular_para_tras()

# =================================
# PISCAR QUANDO RECEBER DANO
# =================================
func piscar_inimigo() -> void:
	if morto or not is_instance_valid(self):
		return

	var tween := create_tween()
	tween.tween_property(self, "modulate", Color.RED, 0.1)
	tween.tween_property(self, "modulate", Color.WHITE, 0.1)

# =================================
# PULINHO PARA TRÁS AO LEVAR MORDIDA
# =================================
func pular_para_tras() -> void:
	if morto or esta_recuando or not is_instance_valid(self):
		return

	esta_recuando = true
	direcao_recuo = Vector2.ZERO
	velocity = Vector2.ZERO

	var direcao := Vector2.UP
	if player != null and is_instance_valid(player):
		direcao = (global_position - player.global_position).normalized()
		if direcao == Vector2.ZERO:
			direcao = Vector2.UP

	var posicao_final := global_position + direcao * 28.0
	var posicao_sprite := animated_sprite.position

	var tween := create_tween()
	tween.set_parallel(true)

	tween.tween_property(self, "global_position", posicao_final, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(animated_sprite, "position:y", posicao_sprite.y - 14.0, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.chain().tween_property(animated_sprite, "position:y", posicao_sprite.y, 0.12).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)

	await tween.finished
	if not is_instance_valid(self):
		return

	animated_sprite.position = posicao_sprite
	if not morto:
		esta_recuando = false

# =================================
# MORTE ANIMADA DO INIMIGO
# =================================
func morrer() -> void:
	if morto:
		return

	morto = true
	esta_recuando = false
	direcao_recuo = Vector2.ZERO
	velocity = Vector2.ZERO

	print("INIMIGO DERROTADO!")

	set_physics_process(false)

	var colisao := get_node_or_null("CollisionShape2D")
	if colisao:
		colisao.set_deferred("disabled", true)

	var area := get_node_or_null("AreaDano")
	if area:
		area.set_deferred("monitoring", false)
		area.set_deferred("monitorable", false)

	var posicao_original := animated_sprite.position
	var tween := create_tween()

	# 1 - Piscar amarelo
	tween.tween_property(animated_sprite, "modulate", Color(1.5, 1.5, 0.3, 1), 0.08)

	# 2 - Sacudir o corpo
	tween.tween_property(animated_sprite, "position:x", posicao_original.x + 5, 0.05)
	tween.tween_property(animated_sprite, "position:x", posicao_original.x - 5, 0.05)
	tween.tween_property(animated_sprite, "position:x", posicao_original.x, 0.05)

	# 3 - Preparar o salto
	tween.tween_property(animated_sprite, "scale", Vector2(1.3, 0.7), 0.10)

	# 4 - Saltar e girar
	tween.set_parallel(true)
	tween.tween_property(animated_sprite, "position:y", posicao_original.y - 30, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(animated_sprite, "rotation_degrees", 360.0, 0.30)
	tween.tween_property(animated_sprite, "scale", Vector2(0.9, 0.9), 0.30)

	# 5 - Encolher e desaparecer
	tween.chain()
	tween.tween_property(animated_sprite, "scale", Vector2(0.0, 0.0), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(animated_sprite, "modulate:a", 0.0, 0.25)

	# 6 - Remover o inimigo
	tween.chain().tween_callback(queue_free)

# =================================
# CAUSAR DANO NA MEL
# =================================
func _on_area_dano_body_entered(body: Node) -> void:
	if morto or esta_acordando or esta_recuando:
		return

	if body.is_in_group("player"):
		aplicar_dano_e_recuo(body)

func verificar_dano_continuo() -> void:
	if morto or esta_acordando or esta_recuando:
		return

	if not has_node("AreaDano"):
		return

	for body in $AreaDano.get_overlapping_bodies():
		if body.is_in_group("player"):
			aplicar_dano_e_recuo(body)
			break

func aplicar_dano_e_recuo(body: Node2D) -> void:
	if esta_recuando or morto:
		return

	var direcao_empurrao: Vector2 = (body.global_position - global_position).normalized()
	if direcao_empurrao == Vector2.ZERO:
		direcao_empurrao = Vector2(0, -1)

	if body.has_method("levar_dano"):
		body.levar_dano(dano, direcao_empurrao)

	iniciar_recuo(direcao_empurrao)

# =================================
# RECUAR QUANDO ATACAR A MEL
# =================================
func iniciar_recuo(direcao_player: Vector2) -> void:
	if esta_recuando or morto:
		return

	esta_recuando = true
	direcao_recuo = -direcao_player

	var arvore := get_tree()
	if arvore:
		var timer := arvore.create_timer(0.15)
		if timer:
			await timer.timeout

	if morto or not is_instance_valid(self):
		return

	esta_recuando = false
	direcao_recuo = Vector2.ZERO
