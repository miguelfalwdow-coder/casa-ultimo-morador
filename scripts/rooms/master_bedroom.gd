extends Node2D

signal secret_found(secret_id: String)
signal puzzle_solved(puzzle_id: String)

@onready var vanity_interact: Area2D = %VanityInteract
@onready var chest_interact: Area2D = %ChestInteract
@onready var bed_interact: Area2D = %BedInteract
@onready var to_hallway1: Area2D = %ToHallway1

var vanity_searched: bool = false
var chest_opened: bool = false
var bed_examined: bool = false

func _ready() -> void:
	_setup_interactables()
	_restore_state()
	_setup_triggers()

func _setup_triggers() -> void:
	to_hallway1.body_entered.connect(_on_hallway1_entered)

func _setup_interactables() -> void:
	vanity_interact.body_entered.connect(_on_vanity_entered)
	vanity_interact.body_exited.connect(_on_vanity_exited)

	chest_interact.body_entered.connect(_on_chest_entered)
	chest_interact.body_exited.connect(_on_chest_exited)

	bed_interact.body_entered.connect(_on_bed_entered)
	bed_interact.body_exited.connect(_on_bed_exited)

func _restore_state() -> void:
	vanity_searched = GameManager.has_flag("master_vanity_searched")
	chest_opened = GameManager.has_flag("master_chest_opened")
	bed_examined = GameManager.has_flag("master_bed_examined")

func setup_room(room_name: String) -> void:
	pass

# ===== PENTEADORA =====
func _on_vanity_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_vanity_interaction")

func _on_vanity_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_vanity_interaction() -> Dictionary:
	if vanity_searched:
		return {"action": "examine", "prompt": "Examinar penteadeira"}
	else:
		return {"action": "search", "prompt": "Revistar penteadeira"}

func interact_vanity(action: String) -> bool:
	match action:
		"search":
			_search_vanity()
			return true
		"examine":
			_examine_vanity()
			return true
	return false

func _search_vanity() -> void:
	vanity_searched = true
	GameManager.add_flag("master_vanity_searched")

	# Encontrar espelho de mão ou perfume
	if not GameManager.has_item("sanity_pills") and randf() < 0.4:
		InventoryManager.add_item("sanity_pills", 3)
		UIManager.show_notification("Frasco de remédios na penteadeira. (x3)", 3.0, "item")
		AudioManager.play_sfx("pickup_item", 0.7)
	else:
		UIManager.show_notification("Perfumes vazios, pente quebrado.", 2.0)
		AudioManager.play_sfx("object_move", 0.4)

func _examine_vanity() -> void:
	UIManager.show_notification("Penteadeira com espelho trincado. Reflexo distorcido.", 2.0)
	GameManager.change_sanity(-2)

# ===== BAÚ =====
func _on_chest_entered(body: Node) -> void:
	if body.is_in_group("player"):
		if chest_opened:
			body.get_interaction_data = callable(self, "_get_chest_interaction_open")
		else:
			body.get_interaction_data = callable(self, "_get_chest_interaction_closed")

func _on_chest_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_chest_interaction_closed() -> Dictionary:
	return {"action": "open", "prompt": "Abrir baú"}

func _get_chest_interaction_open() -> Dictionary:
	return {"action": "examine", "prompt": "Examinar baú"}

func interact_chest(action: String) -> bool:
	match action:
		"open":
			_open_chest()
			return true
		"examine":
			_examine_chest()
			return true
	return false

func _open_chest() -> void:
	chest_opened = true
	GameManager.add_flag("master_chest_opened")
	AudioManager.play_sfx("secret_open", 0.8)

	# Encontrar chave do sótão ou item importante
	if not GameManager.has_item("attic_key") and randf() < 0.6:
		InventoryManager.add_item("attic_key")
		UIManager.show_notification("Chave do Sótão no fundo do baú!", 3.0, "item")
		AudioManager.play_sfx("puzzle_solve", 0.7)
		ObjectiveManager.complete_objective("find_attic_key")
	elif not GameManager.has_item("candle_ritual"):
		InventoryManager.add_item("candle_ritual", 3)
		UIManager.show_notification("Velas ritualísticas no baú! (x3)", 3.0, "item")
		AudioManager.play_sfx("pickup_item", 0.7)
	else:
		UIManager.show_notification("Roupas de cama antigas.", 2.0)
		AudioManager.play_sfx("object_move", 0.4)

func _examine_chest() -> void:
	UIManager.show_notification("Baú de cedro. Cheira a lavanda e tempo.", 2.0)

# ===== CAMA =====
func _on_bed_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_bed_interaction")

func _on_bed_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_bed_interaction() -> Dictionary:
	return {"action": "examine", "prompt": "Examinar cama"}

func interact_bed(action: String) -> bool:
	if action == "examine":
		_examine_bed()
		return true
	return false

func _examine_bed() -> void:
	if not bed_examined:
		bed_examined = true
		GameManager.add_flag("master_bed_examined")
		# Segredo: algo sob o colchão
		GameManager.discover_secret("master_bed_secret")
		UIManager.show_notification("Sob o colchão, uma depressão no formato de um corpo. Alguém dormiu aqui recentemente.", 4.0, "secret")
		AudioManager.play_sfx("entity_whisper", 0.4)
		secret_found.emit("master_bed_secret")
	else:
		UIManager.show_notification("Cama grande. Lençóis amarrotados de um lado só.", 2.0)

# ===== TRIGGERS =====
func _on_hallway1_entered(body: Node) -> void:
	if body.is_in_group("player"):
		HouseManager.teleport_player_to_room("hallway_1")

func is_mechanism() -> bool:
	return false

func is_device() -> bool:
	return false

func is_ritual_spot() -> bool:
	return false
