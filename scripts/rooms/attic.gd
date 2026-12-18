extends Node2D

signal secret_found(secret_id: String)
signal puzzle_solved(puzzle_id: String)

@onready var desk_diary_final: Area2D = %DeskDiaryFinal
@onready var history_doc: Area2D = %HistoryDoc
@onready var entity_origin: Area2D = %EntityOrigin
@onready var entity_origin_sprite: AnimatedSprite2D = %EntityOrigin/Sprite
@onready var trunk_interact: Area2D = %TrunkInteract
@onready var attic_key: Area2D = %AtticKey
@onready var attic_key_sprite: AnimatedSprite2D = %AtticKey/Sprite
@onready var telescope_interact: Area2D = %TelescopeInteract
@onready var master_key: Area2D = %MasterKey
@onready var master_key_sprite: AnimatedSprite2D = %MasterKey/Sprite
@onready var hidden_compartment: Area2D = %HiddenCompartment
@onready var to_hallway1: Area2D = %ToHallway1
@onready var to_hidden_attic: Area2D = %ToHiddenAttic
@onready var to_observatory: Area2D = %ToObservatory

var diary_final_collected: bool = false
var history_collected: bool = false
var origin_collected: bool = false
var trunk_opened: bool = false
var key_revealed: bool = false
var master_key_revealed: bool = false
var compartment_found: bool = false

func _ready() -> void:
	_setup_interactables()
	_restore_state()
	_setup_triggers()

func _setup_triggers() -> void:
	to_hallway1.body_entered.connect(_on_hallway1_entered)
	to_hidden_attic.body_entered.connect(_on_hidden_attic_entered)
	to_observatory.body_entered.connect(_on_observatory_entered)

func _setup_interactables() -> void:
	desk_diary_final.body_entered.connect(_on_diary_final_entered)
	desk_diary_final.body_exited.connect(_on_diary_final_exited)

	history_doc.body_entered.connect(_on_history_entered)
	history_doc.body_exited.connect(_on_history_exited)

	entity_origin.body_entered.connect(_on_origin_entered)
	entity_origin.body_exited.connect(_on_origin_exited)

	trunk_interact.body_entered.connect(_on_trunk_entered)
	trunk_interact.body_exited.connect(_on_trunk_exited)

	attic_key.body_entered.connect(_on_attic_key_entered)
	attic_key.body_exited.connect(_on_attic_key_exited)

	telescope_interact.body_entered.connect(_on_telescope_entered)
	telescope_interact.body_exited.connect(_on_telescope_exited)

	master_key.body_entered.connect(_on_master_key_entered)
	master_key.body_exited.connect(_on_master_key_exited)

	hidden_compartment.body_entered.connect(_on_compartment_entered)
	hidden_compartment.body_exited.connect(_on_compartment_exited)

func _restore_state() -> void:
	diary_final_collected = GameManager.has_item("elias_final_entry")
	history_collected = GameManager.has_item("house_history")
	origin_collected = GameManager.has_item("entity_origin")
	trunk_opened = GameManager.has_flag("attic_trunk_opened")
	key_revealed = GameManager.has_flag("attic_key_revealed")
	master_key_revealed = GameManager.has_flag("master_key_revealed")
	compartment_found = GameManager.has_discovered_secret("attic_hidden_compartment")

	if diary_final_collected and desk_diary_final:
		desk_diary_final.queue_free()
		desk_diary_final = null

	if history_collected and history_doc:
		history_doc.queue_free()
		history_doc = null

	if origin_collected and entity_origin:
		entity_origin.queue_free()
		entity_origin = null

	if key_revealed:
		attic_key_sprite.visible = true
	else:
		attic_key_sprite.visible = false

	if master_key_revealed:
		master_key_sprite.visible = true
	else:
		master_key_sprite.visible = false

	if compartment_found:
		entity_origin_sprite.visible = true
	else:
		entity_origin_sprite.visible = false

func setup_room(room_name: String) -> void:
	pass

# ===== DIÁRIO FINAL =====
func _on_diary_final_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_diary_final_interaction")

func _on_diary_final_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_diary_final_interaction() -> Dictionary:
	return {"action": "read", "prompt": "Ler Última Entrada de Elias"}

func interact_diary_final(action: String) -> bool:
	if action == "read":
		_read_diary_final()
		return true
	return false

func _read_diary_final() -> void:
	if diary_final_collected:
		return

	diary_final_collected = true
	InventoryManager.add_item("elias_final_entry")
	AudioManager.play_sfx("read_paper", 0.6)
	UIManager.show_notification("Última Entrada de Elias obtida!", 3.0, "item")

	var tween = desk_diary_final.create_tween()
	tween.tween_property(desk_diary_final, "modulate:a", 0.0, 0.3)
	tween.finished.connect(desk_diary_final.queue_free.bind)
	desk_diary_final = null

	ObjectiveManager.complete_objective("read_final_entry")
	NarrativeManager.trigger_custom_event("elias_truth")
	GameManager.discover_secret("elias_true_nature")

# ===== HISTÓRIA DA CASA =====
func _on_history_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_history_interaction")

func _on_history_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_history_interaction() -> Dictionary:
	return {"action": "read", "prompt": "Ler História da Casa"}

func interact_history(action: String) -> bool:
	if action == "read":
		_read_history()
		return true
	return false

func _read_history() -> void:
	if history_collected:
		return

	history_collected = true
	InventoryManager.add_item("house_history")
	AudioManager.play_sfx("read_paper", 0.6)
	UIManager.show_notification("História da Casa obtida!", 3.0, "item")

	var tween = history_doc.create_tween()
	tween.tween_property(history_doc, "modulate:a", 0.0, 0.3)
	tween.finished.connect(history_doc.queue_free.bind)
	history_doc = null

	ObjectiveManager.complete_objective("find_house_history")
	NarrativeManager.trigger_custom_event("house_memory")
	GameManager.discover_secret("house_origin")

# ===== ORIGEM DA ENTIDADE =====
func _on_origin_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_origin_interaction")

func _on_origin_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_origin_interaction() -> Dictionary:
	return {"action": "read", "prompt": "Ler fragmento sobre a origem"}

func interact_origin(action: String) -> bool:
	if action == "read":
		_read_origin()
		return true
	return false

func _read_origin() -> void:
	if origin_collected:
		return

	origin_collected = true
	InventoryManager.add_item("entity_origin")
	AudioManager.play_sfx("read_paper", 0.6)
	UIManager.show_notification("Origem da Entidade obtida!", 3.0, "item")

	var tween = entity_origin.create_tween()
	tween.tween_property(entity_origin, "modulate:a", 0.0, 0.3)
	tween.finished.connect(entity_origin.queue_free.bind)
	entity_origin = null

	ObjectiveManager.complete_objective("find_entity_origin")

# ===== BAÚ =====
func _on_trunk_entered(body: Node) -> void:
	if body.is_in_group("player"):
		if trunk_opened:
			body.get_interaction_data = callable(self, "_get_trunk_interaction_open")
		else:
			body.get_interaction_data = callable(self, "_get_trunk_interaction_closed")

func _on_trunk_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_trunk_interaction_closed() -> Dictionary:
	return {"action": "open", "prompt": "Abrir baú"}

func _get_trunk_interaction_open() -> Dictionary:
	return {"action": "examine", "prompt": "Examinar baú"}

func interact_trunk(action: String) -> bool:
	match action:
		"open":
			_open_trunk()
			return true
		"examine":
			_examine_trunk()
			return true
	return false

func _open_trunk() -> void:
	trunk_opened = true
	GameManager.add_flag("attic_trunk_opened")
	AudioManager.play_sfx("secret_open", 0.8)

	# Revelar chave do sótão se não foi revelada
	if not key_revealed:
		key_revealed = true
		GameManager.add_flag("attic_key_revealed")
		attic_key_sprite.visible = true

		var tween = attic_key_sprite.create_tween()
		attic_key_sprite.scale = Vector2(0.1, 0.1)
		tween.tween_property(attic_key_sprite, "scale", Vector2(1.5, 1.5), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

		UIManager.show_notification("Chave do Sótão encontrada no baú!", 3.0, "item")
		AudioManager.play_sfx("puzzle_solve", 0.7)
	else:
		UIManager.show_notification("O baú está vazio agora.", 2.0)

func _examine_trunk() -> void:
	UIManager.show_notification("Baú velho. Cheira a naftalina e segredos.", 2.0)

# ===== CHAVE DO SÓTÃO =====
func _on_attic_key_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_attic_key_interaction")

func _on_attic_key_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_attic_key_interaction() -> Dictionary:
	return {"action": "pickup", "prompt": "Pegar Chave do Sótão"}

func interact_attic_key(action: String) -> bool:
	if action == "pickup":
		_pickup_attic_key()
		return true
	return false

func _pickup_attic_key() -> void:
	if GameManager.has_item("attic_key"):
		return

	InventoryManager.add_item("attic_key")
	AudioManager.play_sfx("pickup_item", 0.7)
	UIManager.show_notification("Chave do Sótão obtida!", 3.0, "item")

	var tween = attic_key.create_tween()
	tween.tween_property(attic_key, "modulate:a", 0.0, 0.3)
	tween.finished.connect(attic_key.queue_free.bind)
	attic_key = null

	ObjectiveManager.complete_objective("find_attic_key")

# ===== TELESCÓPIO =====
func _on_telescope_entered(body: Node) -> void:
	if body.is_in_group("player"):
		if master_key_revealed:
			body.get_interaction_data = callable(self, "_get_telescope_interaction_done")
		else:
			body.get_interaction_data = callable(self, "_get_telescope_interaction_puzzle")

func _on_telescope_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_telescope_interaction_puzzle() -> Dictionary:
	return {"action": "use_telescope", "prompt": "Usar telescópio"}

func _get_telescope_interaction_done() -> Dictionary:
	return {"action": "examine", "prompt": "Examinar telescópio"}

func interact_telescope(action: String) -> bool:
	match action:
		"use_telescope":
			_use_telescope()
			return true
		"examine":
			_examine_telescope()
			return true
	return false

func _use_telescope() -> void:
	# Puzzle do telescópio - apontar para posição específica
	UIManager.show_ui("puzzle_telescope")

	# Auto-resolver se tem todos os documentos
	if (GameManager.has_read_document("elias_final_entry") and
		GameManager.has_read_document("house_history") and
		GameManager.has_read_document("entity_origin")):
		_solve_telescope_puzzle()
	else:
		UIManager.show_notification("O telescópio precisa ser calibrado. Preciso de mais informações.", 3.0)

func _solve_telescope_puzzle() -> void:
	master_key_revealed = true
	GameManager.add_flag("master_key_revealed")
	master_key_sprite.visible = true

	var tween = master_key_sprite.create_tween()
	master_key_sprite.scale = Vector2(0.1, 0.1)
	tween.tween_property(master_key_sprite, "scale", Vector2(1.5, 1.5), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	AudioManager.play_sfx("puzzle_solve", 1.0)
	UIManager.show_notification("A Chave Mestra apareceu na base do telescópio!", 4.0, "item")
	puzzle_solved.emit("observatory_telescope")
	ObjectiveManager.complete_objective("find_master_key")

func _examine_telescope() -> void:
	UIManager.show_notification("Telescópio antigo. Apontado para... a casa?", 2.0)

# ===== CHAVE MESTRA =====
func _on_master_key_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_master_key_interaction")

func _on_master_key_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_master_key_interaction() -> Dictionary:
	return {"action": "pickup", "prompt": "Pegar Chave Mestra"}

func interact_master_key(action: String) -> bool:
	if action == "pickup":
		_pickup_master_key()
		return true
	return false

func _pickup_master_key() -> void:
	if GameManager.has_item("master_key"):
		return

	InventoryManager.add_item("master_key")
	GameManager.add_flag("knows_exit_ritual")
	AudioManager.play_sfx("pickup_item", 1.0)
	UIManager.show_notification("CHAVE MESTRA OBTIDA! Todas as portas se abrirão.", 4.0, "item")

	var tween = master_key.create_tween()
	tween.tween_property(master_key, "modulate:a", 0.0, 0.3)
	tween.finished.connect(master_key.queue_free.bind)
	master_key = null

# ===== COMPARTIMENTO ESCONDIDO =====
func _on_compartment_entered(body: Node) -> void:
	if body.is_in_group("player"):
		if compartment_found:
			body.get_interaction_data = callable(self, "_get_compartment_interaction_found")
		else:
			body.get_interaction_data = callable(self, "_get_compartment_interaction_hidden")

func _on_compartment_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_compartment_interaction_hidden() -> Dictionary:
	return {"action": "examine", "prompt": "Examinar parede solta"}

func _get_compartment_interaction_found() -> Dictionary:
	return {"action": "read", "prompt": "Ler fragmento"}

func interact_compartment(action: String) -> bool:
	match action:
		"examine":
			_find_compartment()
			return true
		"read":
			_read_origin()
			return true
	return false

func _find_compartment() -> void:
	compartment_found = true
	GameManager.discover_secret("attic_hidden_compartment")
	entity_origin_sprite.visible = true

	var tween = entity_origin_sprite.create_tween()
	entity_origin_sprite.scale = Vector2(0.1, 0.1)
	tween.tween_property(entity_origin_sprite, "scale", Vector2(1.2, 1.2), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	AudioManager.play_sfx("secret_open", 0.8)
	UIManager.show_notification("Uma tábua solta na parede! Um fragmento de papel atrás.", 3.0, "secret")
	puzzle_solved.emit("attic_hidden_compartment")
	ObjectiveManager.complete_objective("find_attic_key")

# ===== TRIGGERS =====
func _on_hallway1_entered(body: Node) -> void:
	if body.is_in_group("player"):
		HouseManager.teleport_player_to_room("hallway_1")

func _on_hidden_attic_entered(body: Node) -> void:
	if body.is_in_group("player"):
		HouseManager.teleport_player_to_room("attic_hidden")

func _on_observatory_entered(body: Node) -> void:
	if body.is_in_group("player"):
		HouseManager.teleport_player_to_room("observatory")

func is_mechanism() -> bool:
	return true

func is_device() -> bool:
	return true

func is_ritual_spot() -> bool:
	return false
