extends Node2D

signal secret_found(secret_id: String)
signal puzzle_solved(puzzle_id: String)

@onready var diary1: Area2D = %Diary1
@onready var fireplace_interact: Area2D = %FireplaceInteract
@onready var fireplace_sprite: AnimatedSprite2D = %Furniture/Fireplace
@onready var fire_light: Light2D = %Lighting/FireLight
@onready var sofa_interact: Area2D = %SofaInteract
@onready var coffee_table_interact: Area2D = %CoffeeTableInteract
@onready var painting1_interact: Area2D = %Painting1Interact
@onready var to_entrance: Area2D = %ToEntrance
@onready var to_hallway1: Area2D = %ToHallway1
@onready var to_study: Area2D = %ToStudy

var diary_collected: bool = false
var fireplace_lit: bool = false
var fireplace_secret_found: bool = false
var painting_secret_found: bool = false

func _ready() -> void:
	_setup_interactables()
	_restore_state()
	_setup_triggers()

func _setup_triggers() -> void:
	to_entrance.body_entered.connect(_on_entrance_entered)
	to_hallway1.body_entered.connect(_on_hallway1_entered)
	to_study.body_entered.connect(_on_study_entered)

func _setup_interactables() -> void:
	# Diário 1
	diary1.body_entered.connect(_on_diary_entered)
	diary1.body_exited.connect(_on_diary_exited)

	# Lareira
	fireplace_interact.body_entered.connect(_on_fireplace_entered)
	fireplace_interact.body_exited.connect(_on_fireplace_exited)

	# Sofá
	sofa_interact.body_entered.connect(_on_sofa_entered)
	sofa_interact.body_exited.connect(_on_sofa_exited)

	# Mesa de centro
	coffee_table_interact.body_entered.connect(_on_table_entered)
	coffee_table_interact.body_exited.connect(_on_table_exited)

	# Quadro 1
	painting1_interact.body_entered.connect(_on_painting1_entered)
	painting1_interact.body_exited.connect(_on_painting1_exited)

func _restore_state() -> void:
	diary_collected = GameManager.has_item("elias_diary_1")
	fireplace_lit = GameManager.has_flag("living_room_fireplace_lit")
	fireplace_secret_found = GameManager.has_discovered_secret("fireplace_secret")
	painting_secret_found = GameManager.has_discovered_secret("painting_secret")

	if diary_collected and diary1:
		diary1.queue_free()
		diary1 = null

	if fireplace_lit:
		fireplace_sprite.play("lit")
		fire_light.enabled = true
		_start_fire_animation()

func setup_room(room_name: String) -> void:
	pass

# ===== DIÁRIO 1 =====
func _on_diary_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_diary_interaction")

func _on_diary_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_diary_interaction() -> Dictionary:
	return {"action": "read", "prompt": "Ler Diário de Elias"}

func interact_diary(action: String) -> bool:
	if action == "read":
		_read_diary()
		return true
	return false

func _read_diary() -> void:
	if diary_collected:
		return

	diary_collected = true
	InventoryManager.add_item("elias_diary_1")
	AudioManager.play_sfx("read_paper", 0.6)
	UIManager.show_notification("Diário de Elias - Entrada 1 obtido!", 3.0, "item")

	var tween = diary1.create_tween()
	tween.tween_property(diary1, "modulate:a", 0.0, 0.3)
	tween.tween_property(diary1, "scale", Vector2(0.1, 0.1), 0.3)
	tween.finished.connect(diary1.queue_free.bind)
	diary1 = null

	# Objetivo
	ObjectiveManager.complete_objective("find_first_diary")
	ObjectiveManager.complete_objective("explore_living_room")

	# Evento narrativo
	NarrativeManager.trigger_custom_event("diary_discovery")

	# Desbloquear próximas áreas
	GameManager.add_flag("area_unlocked_kitchen")
	GameManager.add_flag("area_unlocked_hallway_2")
	HouseManager.force_unlock_area("kitchen")
	HouseManager.force_unlock_area("hallway_2")

# ===== LAREIRA =====
func _on_fireplace_entered(body: Node) -> void:
	if body.is_in_group("player"):
		if fireplace_lit:
			body.get_interaction_data = callable(self, "_get_fireplace_interaction_lit")
		else:
			body.get_interaction_data = callable(self, "_get_fireplace_interaction_unlit")

func _on_fireplace_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_fireplace_interaction_unlit() -> Dictionary:
	return {"action": "light", "prompt": "Acender lareira"}

func _get_fireplace_interaction_lit() -> Dictionary:
	return {"action": "examine", "prompt": "Examinar lareira"}

func interact_fireplace(action: String) -> bool:
	match action:
		"light":
			_light_fireplace()
			return true
		"examine":
			_examine_fireplace()
			return true
	return false

func _light_fireplace() -> void:
	if fireplace_lit:
		return

	# Verificar se tem fósforos ou isqueiro
	if InventoryManager.has_item("matchbox") or InventoryManager.has_item("flashlight"):
		fireplace_lit = true
		GameManager.add_flag("living_room_fireplace_lit")
		fireplace_sprite.play("lit")
		fire_light.enabled = true
		_start_fire_animation()
		AudioManager.play_sfx("switch_click", 0.5)
		UIManager.show_notification("A lareira crepita. O calor é reconfortante.", 3.0)
		GameManager.change_sanity(5)

		# Consumir fósforos se tiver
		if InventoryManager.has_item("matchbox"):
			InventoryManager.remove_item("matchbox")
	else:
		UIManager.show_notification("Não tenho como acender a lareira.", 2.0)
		AudioManager.play_sfx("ui_error", 0.5)

func _start_fire_animation() -> void:
	# Animação de luz piscando
	var tween = fire_light.create_tween()
	tween.set_loops()
	tween.tween_property(fire_light, "energy", 0.8, 0.5).set_trans(Tween.TRANS_SINE)
	tween.tween_property(fire_light, "energy", 0.4, 0.5).set_trans(Tween.TRANS_SINE)

func _examine_fireplace() -> void:
	if not fireplace_secret_found:
		# Segredo: chave pequena ou nota na cinza
		fireplace_secret_found = true
		GameManager.discover_secret("fireplace_secret")
		InventoryManager.add_item("crank_handle")
		UIManager.show_notification("Encontrou uma manivela enferrujada na cinza!", 3.0, "secret")
		AudioManager.play_sfx("puzzle_solve", 0.7)
		secret_found.emit("fireplace_secret")
	else:
		UIManager.show_notification("A lareira está acesa. Nada mais aqui.", 2.0)

# ===== SOFÁ =====
func _on_sofa_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_sofa_interaction")

func _on_sofa_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_sofa_interaction() -> Dictionary:
	return {"action": "search", "prompt": "Revistar sofá"}

func interact_sofa(action: String) -> bool:
	if action == "search":
		_search_sofa()
		return true
	return false

func _search_sofa() -> void:
	# Chance de encontrar algo
	if randf() < 0.3 and not GameManager.has_item("sanity_pills"):
		InventoryManager.add_item("sanity_pills")
		UIManager.show_notification("Encontrou comprimidos calmantes entre as almofadas!", 3.0, "item")
		AudioManager.play_sfx("pickup_item", 0.7)
	else:
		UIManager.show_notification("Apenas poeira e moedas antigas.", 2.0)
		AudioManager.play_sfx("object_move", 0.4)

# ===== MESA DE CENTRO =====
func _on_table_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_table_interaction")

func _on_table_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_table_interaction() -> Dictionary:
	return {"action": "examine", "prompt": "Examinar mesa"}

func interact_table(action: String) -> bool:
	if action == "examine":
		_examine_table()
		return true
	return false

func _examine_table() -> void:
	UIManager.show_notification("Uma xícara de chá fria e um cinzeiro cheio. Alguém saiu às pressas.", 3.0)
	GameManager.change_sanity(-3)

# ===== QUADRO 1 =====
func _on_painting1_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_painting1_interaction")

func _on_painting1_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_painting1_interaction() -> Dictionary:
	return {"action": "examine", "prompt": "Examinar quadro"}

func interact_painting1(action: String) -> bool:
	if action == "examine":
		_examine_painting1()
		return true
	return false

func _examine_painting1() -> void:
	if not painting_secret_found:
		painting_secret_found = true
		GameManager.discover_secret("painting_secret")
		# Revelar cofre ou passagem secreta atrás do quadro
		UIManager.show_notification("O quadro está torto. Atrás dele, uma marca na parede...", 3.0, "secret")
		AudioManager.play_sfx("object_move", 0.6)
		secret_found.emit("painting_secret")
	else:
		UIManager.show_notification("Um retrato de família antigo. Os olhos parecem seguir você.", 2.0)
		GameManager.change_sanity(-2)

# ===== TRIGGERS DE SAÍDA =====
func _on_entrance_entered(body: Node) -> void:
	if body.is_in_group("player"):
		HouseManager.teleport_player_to_room("entrance")

func _on_hallway1_entered(body: Node) -> void:
	if body.is_in_group("player"):
		HouseManager.teleport_player_to_room("hallway_1")

func _on_study_entered(body: Node) -> void:
	if body.is_in_group("player"):
		HouseManager.teleport_player_to_room("study")

func is_mechanism() -> bool:
	return false

func is_device() -> bool:
	return false

func is_ritual_spot() -> bool:
	return false
