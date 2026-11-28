extends Area2D

@export var retorno_no_mar := Vector2(535, 365)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and body.vida_atual > 0:
		Viagem.embarcar(retorno_no_mar)
