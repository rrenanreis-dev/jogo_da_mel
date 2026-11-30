extends CharacterBody2D

enum Estado { ANDAR, PREPARAR, ATACAR, RECUPERAR, RECUAR }

const CENA_CURA: PackedScene = preload("res://cura.tscn")

@export var velocidade := 110.0
@export var dano := 1
@export var vida_maxima := 3
@export var alcance_perseguicao := 0.0
@export var deslocamento_patrulha := Vector2.ZERO
@export var raio_deteccao := 170.0
@export var alcance_bote := 66.0
@export var velocidade_bote := 195.0
@export var tempo_aviso := 0.26
@export var intervalo_ataque := 0.65
@export var altura_salto := 0.0
@export var tempo_bote := 0.23
@export var perseguicao_continua := false
@export_range(0.0, 0.4) var antecipacao := 0.0

var vida_atual: int
var morto := false
var esta_acordando := false
var estado := Estado.ANDAR
var origem: Vector2
var destino_bote: Vector2
var mira := Vector2.ZERO
var impulso := Vector2.ZERO
var patrulha_ida := true
var player: CharacterBody2D
var tempo := 0.0
var visao_restante := 0.0
var ultima_posicao: Vector2
var passo_preferido := 1.0
var posicao_sprite: Vector2
var ponto_desvio := Vector2.ZERO
var intervalo_rota := 0.0
var chave_buraco := ""
var flash_dano := 0.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var area_dano: Area2D = $AreaDano

func _ready() -> void:
	vida_atual = vida_maxima
	origem = global_position
	posicao_sprite = sprite.position
	add_to_group("inimigos")
	sprite.play(&"andar")

func _physics_process(delta: float) -> void:
	if flash_dano > 0.0:
		flash_dano = maxf(0.0, flash_dano - delta)
		if flash_dano <= 0.0 and estado != Estado.PREPARAR:
			sprite.modulate = Color.WHITE
	if morto or esta_acordando or Viagem.em_transicao:
		return
	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as CharacterBody2D
	if player and player.vida_atual <= 0:
		return

	tempo -= delta
	match estado:
		Estado.PREPARAR:
			queue_redraw()
			if tempo <= 0.0:
				iniciar_bote()
		Estado.ATACAR:
			executar_bote(delta)
		Estado.RECUAR:
			velocity = impulso
			move_and_slide()
			impulso = impulso.move_toward(Vector2.ZERO, 1150.0 * delta)
			if tempo <= 0.0:
				recuperar(0.14)
		Estado.RECUPERAR:
			if tempo <= 0.0:
				estado = Estado.ANDAR
				sprite.play(&"andar")
		Estado.ANDAR:
			andar(delta)

func andar(delta: float) -> void:
	var detectou := percebe_player()
	intervalo_rota = maxf(0.0, intervalo_rota - delta)
	visao_restante = maxf(0.0, visao_restante - delta)
	if detectou:
		ultima_posicao = player.global_position
		visao_restante = 1.3
		if global_position.distance_to(ultima_posicao) <= alcance_bote and caminho_direto(ultima_posicao) and tem_espaco_para_atacar():
			preparar_bote()
			return

	var seguindo := detectou or visao_restante > 0.0
	var destino := origem + deslocamento_patrulha if patrulha_ida else origem
	if seguindo:
		destino = ultima_posicao
	if global_position.distance_to(destino) <= 7.0:
		if not seguindo:
			patrulha_ida = not patrulha_ida
		velocity = Vector2.ZERO
		sprite.pause()
		return
	if not caminho_direto(destino):
		var ilha := get_tree().current_scene
		if ilha.has_method("proximo_passo"):
			if intervalo_rota <= 0.0 or global_position.distance_to(ponto_desvio) < 18.0:
				ponto_desvio = ilha.proximo_passo(global_position, destino)
				intervalo_rota = 0.24
			destino = ponto_desvio
	var direcao_alvo := global_position.direction_to(destino)
	if seguindo:
		direcao_alvo = (direcao_alvo + afastar_de_outros() * 0.65).normalized()
	var direcao := desviar(direcao_alvo)
	virar(direcao)
	velocity = direcao * velocidade * (1.0 if seguindo else 0.65)
	var colidiu := move_and_slide()
	if not seguindo and colidiu and deslocamento_patrulha != Vector2.ZERO:
		patrulha_ida = not patrulha_ida
	if direcao.is_zero_approx():
		sprite.pause()
	else:
		sprite.play(&"andar")

func afastar_de_outros() -> Vector2:
	var ajuste := Vector2.ZERO
	for outro in get_tree().get_nodes_in_group("inimigos"):
		if outro == self or outro.morto:
			continue
		var diferenca: Vector2 = global_position - outro.global_position
		var distancia := diferenca.length()
		if distancia > 0.0 and distancia < 64.0:
			ajuste += diferenca.normalized() * (1.0 - distancia / 64.0)
	return ajuste.limit_length()

func tem_espaco_para_atacar() -> bool:
	for outro in get_tree().get_nodes_in_group("inimigos"):
		if outro == self or not outro is CharacterBody2D or not outro.has_method("preparar_bote"):
			continue
		if outro.estado in [Estado.PREPARAR, Estado.ATACAR] and global_position.distance_squared_to(outro.global_position) < 155.0 * 155.0:
			return false
	return true

func desviar(direcao: Vector2) -> Vector2:
	if not test_move(global_transform, direcao * 12.0):
		return direcao
	for lado in [passo_preferido, -passo_preferido]:
		var alternativa := direcao.rotated(lado * 1.3)
		if not test_move(global_transform, alternativa * 12.0):
			passo_preferido = lado
			return alternativa
	return Vector2.ZERO

func percebe_player() -> bool:
	if not player:
		return false
	if perseguicao_continua:
		return true
	if alcance_perseguicao > 0.0 and origem.distance_to(player.global_position) > alcance_perseguicao:
		visao_restante = 0.0
		return false
	return global_position.distance_to(player.global_position) <= raio_deteccao and caminho_direto(player.global_position)

func caminho_direto(alvo: Vector2) -> bool:
	var consulta := PhysicsRayQueryParameters2D.create(global_position, alvo, 2)
	return get_world_2d().direct_space_state.intersect_ray(consulta).is_empty()

func virar(direcao: Vector2) -> void:
	if absf(direcao.x) > 0.1:
		sprite.flip_h = direcao.x < 0.0

func preparar_bote() -> void:
	var alvo := player.global_position
	var previsao := maxf(0.18, antecipacao) if altura_salto > 0.0 else antecipacao
	alvo += (player.velocity * previsao).limit_length(42.0)
	var deslocamento := (alvo - global_position).limit_length(velocidade_bote * tempo_bote)
	destino_bote = global_position + deslocamento
	mira = deslocamento.normalized()
	if mira.is_zero_approx():
		mira = Vector2.DOWN
	virar(mira)
	estado = Estado.PREPARAR
	tempo = tempo_aviso
	velocity = Vector2.ZERO
	sprite.animation = &"ataque"
	sprite.set_frame_and_progress(0, 0)
	sprite.pause()
	sprite.modulate = Color("#ffc190")
	if altura_salto > 0.0:
		sprite.position.y = posicao_sprite.y + 5.0
	queue_redraw()

func iniciar_bote() -> void:
	estado = Estado.ATACAR
	tempo = tempo_bote
	sprite.modulate = Color.WHITE
	sprite.play(&"ataque")
	if altura_salto <= 0.0:
		sprite.set_frame_and_progress(1, 0)
	else:
		sprite.pause()
	queue_redraw()

func executar_bote(delta: float) -> void:
	if altura_salto > 0.0:
		var fase := 1.0 - clampf(tempo / tempo_bote, 0.0, 1.0)
		sprite.position.y = posicao_sprite.y - sin(fase * PI) * altura_salto
		if fase > 0.72 and sprite.frame == 0:
			sprite.set_frame_and_progress(1, 0)
		queue_redraw()
		velocity = (destino_bote - global_position).limit_length(velocidade_bote * delta) / delta
		move_and_slide()
		if tempo <= 0.0:
			sprite.set_frame_and_progress(1, 0)
			if player and global_position.distance_to(player.global_position) <= 56.0 and caminho_direto(player.global_position):
				acertar(player)
			else:
				recuperar(intervalo_ataque)
		return

	velocity = mira * velocidade_bote
	var bateu := move_and_slide()
	for indice in range(get_slide_collision_count()):
		var corpo := get_slide_collision(indice).get_collider() as Node2D
		if corpo and corpo.is_in_group("player"):
			acertar(corpo)
			return
	for corpo in area_dano.get_overlapping_bodies():
		if corpo.is_in_group("player") and caminho_direto(corpo.global_position):
			acertar(corpo)
			return
	if bateu or tempo <= 0.0:
		recuperar(intervalo_ataque)

func _draw() -> void:
	if not morto and vida_atual < vida_maxima and vida_atual > 0:
		var largura := 30.0
		var topo := sprite.position.y - 30.0
		draw_rect(Rect2(-largura * 0.5 - 1.0, topo - 1.0, largura + 2.0, 6.0), Color("#1b1410d8"))
		var pct := float(vida_atual) / float(maxi(vida_maxima, 1))
		draw_rect(Rect2(-largura * 0.5, topo, largura * pct, 4.0), Color("#e85d52"))
	if estado == Estado.PREPARAR:
		var progresso := 1.0 - clampf(tempo / maxf(tempo_aviso, 0.01), 0.0, 1.0)
		var aviso := Color("#eeb371")
		aviso.a = 0.28 + 0.58 * progresso
		if altura_salto > 0.0:
			draw_arc(to_local(destino_bote), 22.0 + 10.0 * (1.0 - progresso), 0.0, TAU, 18, aviso, 2.0)
		else:
			var lado := mira.orthogonal() * 10.0
			var ponta := mira * 43.0
			draw_polyline(PackedVector2Array([ponta - lado - mira * 12.0, ponta, ponta + lado - mira * 12.0]), aviso, 3.0)
	if altura_salto > 0.0 and estado == Estado.ATACAR:
		draw_set_transform(Vector2(0, 3), 0.0, Vector2(1.0, 0.35))
		draw_circle(Vector2.ZERO, 16.0, Color(0.09, 0.13, 0.21, 0.42))

func acertar(corpo: Node2D) -> void:
	var direcao := global_position.direction_to(corpo.global_position)
	corpo.levar_dano(dano, mira if direcao.is_zero_approx() else direcao)
	recuperar(intervalo_ataque)

func recuperar(duracao: float) -> void:
	estado = Estado.RECUPERAR
	tempo = duracao
	velocity = Vector2.ZERO
	sprite.position = posicao_sprite
	sprite.modulate = Color.WHITE
	sprite.pause()
	queue_redraw()

func surgir_do_buraco() -> void:
	esta_acordando = true
	sprite.position.y += 19.0
	sprite.modulate.a = 0.0
	var tween := create_tween().set_parallel(true)
	tween.tween_property(sprite, "position", posicao_sprite, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(sprite, "modulate:a", 1.0, 0.18)
	await tween.finished
	esta_acordando = false

func pode_receber_golpe() -> bool:
	return not morto and not esta_acordando and estado != Estado.RECUAR

func levar_dano(quantidade: int) -> void:
	if morto or esta_acordando or estado == Estado.RECUAR:
		return
	vida_atual = maxi(0, vida_atual - quantidade)
	sprite.position = posicao_sprite
	sprite.modulate = Color(2.2, 1.8, 1.8, 1.0)
	flash_dano = 0.10
	if vida_atual == 0:
		morrer()
		return

	var direcao := player.global_position.direction_to(global_position) if is_instance_valid(player) else Vector2.UP
	impulso = (direcao if not direcao.is_zero_approx() else Vector2.UP) * 240.0
	estado = Estado.RECUAR
	tempo = 0.22
	sprite.play(&"dano")
	queue_redraw()

func guardar_estado_do_buraco() -> void:
	if not chave_buraco.is_empty():
		Viagem.inimigos_despertos[chave_buraco] = [global_position, vida_atual]

func _tentar_soltar_cura() -> void:
	if not is_instance_valid(player) or player.vida_atual >= player.vida_maxima:
		return
	if randf() > 0.35:
		return
	var cena := get_tree().current_scene
	if not cena:
		return
	var coracao := CENA_CURA.instantiate() as Area2D
	coracao.persistente = false
	var camada := cena.get_node_or_null("Curas") as Node2D
	var pai: Node2D = camada if camada else cena as Node2D
	coracao.position = pai.to_local(global_position)
	pai.add_child(coracao)

func morrer() -> void:
	morto = true
	Viagem.inimigos_derrotados += 1
	Viagem.adicionar_pontos(100)
	Som.tocar("derrota_inimigo", -4.0, 0.08)
	guardar_estado_do_buraco()
	estado = Estado.RECUPERAR
	queue_redraw()
	velocity = Vector2.ZERO
	$CollisionShape2D.set_deferred("disabled", true)
	area_dano.set_deferred("monitoring", false)
	sprite.play(&"derrota")
	await sprite.animation_finished
	_tentar_soltar_cura()
	var tween := create_tween()
	tween.tween_property(sprite, "modulate:a", 0.0, 0.24)
	tween.tween_callback(queue_free)
