extends Area2D

@export_file("*.tscn") var destino := "res://ilha_aberta.tscn"

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("barco"):
		Viagem.trocar(destino)
