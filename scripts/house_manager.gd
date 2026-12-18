extends Node

# Gerenciador da casa - pontos de patrulha, conexões entre salas, etc.

static var patrol_points_cache: Array[Vector2] = []
static var room_connections: Dictionary = {}
static var spawn_points: Dictionary = {}

func _ready() -> void:
	_initialize_house_data()

func _initialize_house_data() -> void:
	# Pontos de patrulha para o Observador (coordenadas globais)
	patrol_points_cache = [
		# Entrada
		Vector2(100, 400),
		Vector2(200, 350),
		# Sala de estar
		Vector2(500, 400),
		Vector2(600, 350),
		Vector2(550, 500),
		# Cozinha
		Vector2(800, 400),
		Vector2(850, 500),
		# Banheiro
		Vector2(950, 300),
		# Corredor
		Vector2(650, 200),
		Vector2(750, 200),
		Vector2(850, 200),
		# Escritório
		Vector2(950, 150),
		Vector2(1050, 150),
		# Quarto do Elias
		Vector2(1150, 150),
		Vector2(1200, 250),
		# Quarto principal
		Vector2(1150, 500),
		Vector2(1100, 600),
		# Porão
		Vector2(400, 650),
		Vector2(500, 700),
		# Sótão
		Vector2(600, 50),
		Vector2(700, 50),
		# Sala final
		Vector2(1250, 350),
	]

	# Conexões entre salas (para navegação)
	room_connections = {
		"entrance": ["living_room"],
		"living_room": ["entrance", "kitchen", "hallway"],
		"kitchen": ["living_room", "bathroom"],
		"bathroom": ["kitchen"],
		"hallway": ["living_room", "study", "basement_stairs", "attic_stairs"],
		"study": ["hallway", "elias_bedroom"],
		"elias_bedroom": ["study"],
		"master_bedroom": ["hallway"],
		"basement": ["hallway"],
		"attic": ["hallway"],
		"final_room": ["elias_bedroom"],
	}

	# Pontos de spawn por sala
	spawn_points = {
		"entrance": Vector2(150, 400),
		"living_room": Vector2(550, 400),
		"kitchen": Vector2(820, 450),
		"bathroom": Vector2(950, 350),
		"hallway": Vector2(700, 200),
		"study": Vector2(1000, 150),
		"elias_bedroom": Vector2(1180, 200),
		"master_bedroom": Vector2(1120, 550),
		"basement": Vector2(450, 680),
		"attic": Vector2(650, 50),
		"final_room": Vector2(1250, 350),
	}

func get_patrol_points() -> Array[Vector2]:
	return patrol_points_cache.duplicate()

func get_room_connections() -> Dictionary:
	return room_connections.duplicate()

func get_spawn_point(room_name: String) -> Vector2:
	return spawn_points.get(room_name, Vector2.ZERO)

func get_connected_rooms(room_name: String) -> Array[String]:
	return room_connections.get(room_name, [])

func is_room_accessible(from_room: String, to_room: String) -> bool:
	var connections = room_connections.get(from_room, [])
	return to_room in connections

func get_random_patrol_point() -> Vector2:
	if patrol_points_cache.empty():
		return Vector2.ZERO
	return patrol_points_cache[randi() % patrol_points_cache.size()]

func get_patrol_point_near(position: Vector2, radius: float = 200.0) -> Vector2:
	var valid_points = []
	for point in patrol_points_cache:
		if position.distance_to(point) <= radius:
			valid_points.append(point)

	if valid_points.empty():
		return get_random_patrol_point()

	return valid_points[randi() % valid_points.size()]

func get_furthest_patrol_point(from_position: Vector2) -> Vector2:
	var furthest = Vector2.ZERO
	var max_dist = 0.0

	for point in patrol_points_cache:
		var dist = from_position.distance_to(point)
		if dist > max_dist:
			max_dist = dist
			furthest = point

	return furthest if furthest != Vector2.ZERO else get_random_patrol_point()

# Métodos para streaming dinâmico de salas
func get_rooms_near_position(position: Vector2, radius: float = 500.0) -> Array[String]:
	var nearby = []
	for room_name, spawn_pos in spawn_points:
		if position.distance_to(spawn_pos) <= radius:
			nearby.append(room_name)
	return nearby

func should_load_room(room_name: String, player_position: Vector2) -> bool:
	var spawn = spawn_points.get(room_name, Vector2.ZERO)
	return player_position.distance_to(spawn) < 600.0

func should_unload_room(room_name: String, player_position: Vector2) -> bool:
	var spawn = spawn_points.get(room_name, Vector2.ZERO)
	return player_position.distance_to(spawn) > 800.0