extends Area2D

@export var quantidade := 1
@export var persistente := true

var chave: String
var coletada := false
var tempo := 0.0

func _ready() -> void:
	chave = str(name)
	if persistente and Viagem.curas_coletadas.has(chave):
		queue_free()
		return
	body_entered.connect(_tentar)

func _physics_process(delta: float) -> void:
	tempo += delta
	$Sprite2D.position.y = -11.0 + sin(tempo * 3.5) * 3.0
	for corpo in get_overlapping_bodies():
		_tentar(corpo)

func _tentar(corpo: Node2D) -> void:
	if coletada or not corpo.is_in_group("player") or not corpo.recuperar_vida(quantidade):
		return
	coletada = true
	if persistente:
		Viagem.curas_coletadas[chave] = true
	queue_free()
