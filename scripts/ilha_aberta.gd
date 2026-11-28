extends Node2D

const Grade := 48
const Margem := 26.0

@onready var costa: CollisionPolygon2D = $Terreno/Costa
var caminhos := AStarGrid2D.new()

func _enter_tree() -> void:
	for grupo in $Buracos.get_children():
		var buracos := grupo.get_children()
		var chave := str(grupo.name)
		if not Viagem.conteudo_buracos.has(chave):
			var conteudos := [1, 0, 0, 0, 2, 2, 2, 2, 2]
			conteudos.shuffle()
			Viagem.conteudo_buracos[chave] = conteudos
		for indice in range(buracos.size()):
			buracos[indice].conteudo = Viagem.conteudo_buracos[chave][indice]

func _ready() -> void:
	var tamanho: Vector2 = ($Mapa.texture.get_size() * $Mapa.scale / Grade).ceil()
	caminhos.region = Rect2i(Vector2i.ZERO, Vector2i(tamanho))
	caminhos.cell_size = Vector2(Grade, Grade)
	caminhos.offset = Vector2.ONE * Grade * 0.5
	caminhos.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	caminhos.update()
	var poligono := costa.polygon
	for y in range(caminhos.region.size.y):
		for x in range(caminhos.region.size.x):
			var celula := Vector2i(x, y)
			var ponto := caminhos.get_point_position(celula)
			var bloqueado := not Geometry2D.is_point_in_polygon(ponto, poligono)
			if not bloqueado:
				for pedra in $Terreno.get_children():
					if pedra is CollisionShape2D and ponto.distance_to(pedra.position) <= pedra.shape.radius + Margem:
						bloqueado = true
						break
			caminhos.set_point_solid(celula, bloqueado)

func proximo_passo(origem: Vector2, alvo: Vector2) -> Vector2:
	var inicio := celula_livre(origem)
	var destino := celula_livre(alvo)
	if inicio.x < 0 or destino.x < 0:
		return alvo
	var trajeto := caminhos.get_point_path(inicio, destino, true)
	return trajeto[1] if trajeto.size() > 1 else alvo

func celula_livre(ponto: Vector2) -> Vector2i:
	var base := Vector2i((ponto / Grade).floor())
	var melhor := Vector2i(-1, -1)
	var menor := INF
	for y in range(-1, 2):
		for x in range(-1, 2):
			var celula := base + Vector2i(x, y)
			if caminhos.region.has_point(celula) and not caminhos.is_point_solid(celula):
				var distancia := ponto.distance_squared_to(caminhos.get_point_position(celula))
				if distancia < menor:
					melhor = celula
					menor = distancia
	return melhor
