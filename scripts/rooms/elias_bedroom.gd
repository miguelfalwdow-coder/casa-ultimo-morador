extends Node2D

signal secret_found(secret_id: String)
signal puzzle_solved(puzzle_id: String)

@onready var nightstand_interact: Area2D = %NightstandInteract
@onready var wardrobe_interact: Area2D = %WardrobeInteract
@onready var desk_interact: Area2D = %DeskInteract
@onready var photo_interact: Area2D = %PhotoInteract
@onready var to_hallway2: Area2D = %ToHallway2

var nightstand_searched: bool = false
var wardrobe_searched: bool = false
var desk_searched: bool = false
var photo_examined: bool = false

func _ready() -> void:
	_setup_interactables()
	_restore_state()
	_setup_triggers()

func _setup_triggers() -> void:
	to_hallway2.body_entered.connect(_on_hallway2_entered)

func _setup_interactables() -> void:
	nightstand_interact.body_entered.connect(_on_nightstand_entered)
	nightstand_interact.body_exited.connect(_on_nightstand_exited)

	wardrobe_interact.body_entered.connect(_on_wardrobe_entered)
	wardrobe_interact.body_exited.connect(_on_wardrobe_exited)

	desk_interact.body_entered.connect(_on_desk_entered)
	desk_interact.body_exited.connect(_on_desk_exited)

	photo_interact.body_entered.connect(_on_photo_entered)
	photo_interact.body_exited.connect(_on_photo_exited)

func _restore_state() -> void:
	nightstand_searched = GameManager.has_flag("elias_nightstand_searched")
	wardrobe_searched = GameManager.has_flag("elias_wardrobe_searched")
	desk_searched = GameManager.has_flag("elias_desk_searched")
	photo_examined = GameManager.has_flag("elias_photo_examined")

func setup_room(room_name: String) -> void:
	pass

# ===== CRIADO-MUDO =====
func _on_nightstand_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_nightstand_interaction")

func _on_nightstand_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_nightstand_interaction() -> Dictionary:
	if nightstand_searched:
		return {"action": "examine", "prompt": "Examinar criado-mudo"}
	else:
		return {"action": "search", "prompt": "Revistar criado-mudo"}

func interact_nightstand(action: String) -> bool:
	match action:
		"search":
			_search_nightstand()
			return true
		"examine":
			_examine_nightstand()
			return true
	return false

func _search_nightstand() -> void:
	nightstand_searched = true
	GameManager.add_flag("elias_nightstand_searched")

	# Encontrar comprimidos ou chave
	if not GameManager.has_item("sanity_pills") and randf() < 0.5:
		InventoryManager.add_item("sanity_pills", 2)
		UIManager.show_notification("Comprimidos calmantes na gaveta. (x2)", 3.0, "item")
		AudioManager.play_sfx("pickup_item", 0.7)
	else:
		UIManager.show_notification("Gaveta vazia. Apenas poeira.", 2.0)
		AudioManager.play_sfx("object_move", 0.4)

func _examine_nightstand() -> void:
	UIManager.show_notification("Criado-mudo velho. Uma gaveta.", 2.0)

# ===== GUARDA-ROUPA =====
func _on_wardrobe_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_wardrobe_interaction")

func _on_wardrobe_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_wardrobe_interaction() -> Dictionary:
	if wardrobe_searched:
		return {"action": "examine", "prompt": "Examinar guarda-roupa"}
	else:
		return {"action": "search", "prompt": "Revistar guarda-roupa"}

func interact_wardrobe(action: String) -> bool:
	match action:
		"search":
			_search_wardrobe()
			return true
		"examine":
			_examine_wardrobe()
			return true
	return false

func _search_wardrobe() -> void:
	wardrobe_searched = true
	GameManager.add_flag("elias_wardrobe_searched")

	# Chance de encontrar fósforos ou lanterna
	if not GameManager.has_item("matchbox") and randf() < 0.4:
		InventoryManager.add_item("matchbox")
		UIManager.show_notification("Caixa de fósforos no bolso de um casaco!", 3.0, "item")
		AudioManager.play_sfx("pickup_item", 0.7)
	elif not GameManager.has_item("flashlight") and randf() < 0.2:
		InventoryManager.add_item("flashlight")
		UIManager.show_notification("Lanterna antiga no fundo do armário!", 3.0, "item")
		AudioManager.play_sfx("pickup_item", 0.8)
	else:
		UIManager.show_notification("Roupas velhas, cheiro de naftalina.", 2.0)
		AudioManager.play_sfx("object_move", 0.4)

func _examine_wardrobe() -> void:
	UIManager.show_notification("Guarda-roupa de madeira escura. Portas rangem ao abrir.", 2.0)

# ===== ESCRIVANINHA PEQUENA =====
func _on_desk_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_desk_interaction")

func _on_desk_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_desk_interaction() -> Dictionary:
	if desk_searched:
		return {"action": "examine", "prompt": "Examinar escrivaninha"}
	else:
		return {"action": "search", "prompt": "Revistar escrivaninha"}

func interact_desk(action: String) -> bool:
	match action:
		"search":
			_search_desk()
			return true
		"examine":
			_examine_desk()
			return true
	return false

func _search_desk() -> void:
	desk_searched = true
	GameManager.add_flag("elias_desk_searched")

	# Encontrar sal ou vela
	if not GameManager.has_item("salt_pouch") and randf() < 0.3:
		InventoryManager.add_item("salt_pouch")
		UIManager.show_notification("Saco de sal grosso na gaveta!", 3.0, "item")
		AudioManager.play_sfx("pickup_item", 0.7)
	elif not GameManager.has_item("candle_ritual") and randf() < 0.3:
		InventoryManager.add_item("candle_ritual", 2)
		UIManager.show_notification("Velas ritualísticas na gaveta! (x2)", 3.0, "item")
		AudioManager.play_sfx("pickup_item", 0.7)
	else:
		UIManager.show_notification("Papéis amarelados, tinta seca.", 2.0)
		AudioManager.play_sfx("object_move", 0.4)

func _examine_desk() -> void:
	UIManager.show_notification("Escrivaninha simples. Marcas de caneta na madeira.", 2.0)

# ===== FOTO NA PAREDE =====
func _on_photo_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_photo_interaction")

func _on_photo_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_photo_interaction() -> Dictionary:
	return {"action": "examine", "prompt": "Examinar fotografia"}

func interact_photo(action: String) -> bool:
	if action == "examine":
		_examine_photo()
		return true
	return false

func _examine_photo() -> void:
	if not photo_examined:
		photo_examined = true
		GameManager.add_flag("elias_photo_examined")
		GameManager.discover_secret("elias_photo")
		UIManager.show_notification("Uma foto de Elias jovem, sorrendo ao lado de uma mulher. O rosto dela foi riscado.", 4.0, "secret")
		AudioManager.play_sfx("scratch_wall", 0.5)
		secret_found.emit("elias_photo")
	else:
		UIManager.show_notification("Elias e... alguém. O rosto apagado propositalmente.", 2.0)
		GameManager.change_sanity(-3)

# ===== TRIGGERS =====
func _on_hallway2_entered(body: Node) -> void:
	if body.is_in_group("player"):
		HouseManager.teleport_player_to_room("hallway_2")

func is_mechanism() -> bool:
	return false

func is_device() -> bool:
	return false

func is_ritual_spot() -> bool:
	return false
