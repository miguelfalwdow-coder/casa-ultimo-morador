extends Node

class_name GameManager

static var instance: GameManager

## Estados do jogo
enum GameState {
	MAIN_MENU,
	PLAYING,
	PAUSED,
	INVENTORY_OPEN,
	JOURNAL_OPEN,
	GAME_OVER,
	ENDING,
	LOADING
}

## Finais possíveis
enum EndingType {
	NONE,
	ESCAPE,           # Final 1 - A Fuga
	ELIAS_SECRET,     # Final 2 - O Segredo de Elias
	LAST_RESIDENT     # Final 3 - O Último Morador
}

## Variáveis de estado
var current_state: GameState = GameState.MAIN_MENU
var previous_state: GameState = GameState.MAIN_MENU

var current_ending: EndingType = EndingType.NONE

# Progresso do jogador
var current_scene_name: String = ""
var player_position: Vector2 = Vector2.ZERO
var player_facing: Vector2 = Vector2.DOWN

# Inventário e colecionáveis
var inventory: Array[Dictionary] = []
var collected_documents: Array[String] = []
var collected_keys: Array[String] = []
var discovered_clues: Array[String] = []

# Objetivos
var active_objectives: Array[Dictionary] = []
var completed_objectives: Array[String] = []

# Flags de progresso para os finais
var escape_route_found: bool = false
var elias_truth_discovered: bool = false
var observer_objective_completed: bool = false

# Configurações
var master_volume: float = 1.0
var music_volume: float = 0.7
var sfx_volume: float = 1.0
var vibration_enabled: bool = true
var language: String = "pt_BR"

# Estatísticas
var playtime: float = 0.0
var deaths: int = 0
var documents_found: int = 0
var secrets_found: int = 0

# Sinais
signal game_state_changed(new_state: GameState, old_state: GameState)
signal objective_added(objective: Dictionary)
signal objective_completed(objective_id: String)
signal document_collected(document_id: String)
signal clue_discovered(clue_id: String)
var _playtime_timer: float = 0.0

func _ready() -> void:
	instance = self
	_load_settings()
	_load_game()

func _process(delta: float) -> void:
	if current_state == GameState.PLAYING:
		playtime += delta
		_playtime_timer += delta
		if _playtime_timer >= 10.0:
			_save_game()
			_playtime_timer = 0.0

func _on_game_state_changed(new_state: GameState, old_state: GameState) -> void:
	if new_state == GameState.PLAYING and old_state != GameState.PLAYING:
		AudioManager.instance.resume_music()
	elif new_state != GameState.PLAYING and old_state == GameState.PLAYING:
		AudioManager.instance.pause_music()

## Gerenciamento de Estado
func set_game_state(new_state: GameState) -> void:
	if new_state == current_state:
		return
	previous_state = current_state
	current_state = new_state
	game_state_changed.emit(new_state, previous_state)
	_on_game_state_changed(new_state, previous_state)

func toggle_pause() -> void:
	if current_state == GameState.PLAYING:
		set_game_state(GameState.PAUSED)
	elif current_state == GameState.PAUSED:
		set_game_state(GameState.PLAYING)

func toggle_inventory() -> void:
	if current_state == GameState.PLAYING:
		set_game_state(GameState.INVENTORY_OPEN)
	elif current_state == GameState.INVENTORY_OPEN:
		set_game_state(GameState.PLAYING)

func toggle_journal() -> void:
	if current_state == GameState.PLAYING:
		set_game_state(GameState.JOURNAL_OPEN)
	elif current_state == GameState.JOURNAL_OPEN:
		set_game_state(GameState.PLAYING)

## Inventário
func add_to_inventory(item: Dictionary) -> bool:
	for inv_item in inventory:
		if inv_item.id == item.id and item.stackable:
			inv_item.amount += item.amount
			return true
	inventory.append(item)
	return true

func remove_from_inventory(item_id: String, amount: int = 1) -> bool:
	for i in range(inventory.size()):
		var item = inventory[i]
		if item.id == item_id:
			if item.amount > amount:
				item.amount -= amount
			else:
				inventory.remove_at(i)
			return true
	return false

func has_item(item_id: String, amount: int = 1) -> bool:
	for item in inventory:
		if item.id == item_id and item.amount >= amount:
			return true
	return false

func use_item(item_id: String) -> bool:
	for i in range(inventory.size()):
		var item = inventory[i]
		if item.id == item_id:
			if item.consumable:
				remove_from_inventory(item_id, 1)
			return true
	return false

## Documentos e Pistas
func collect_document(doc_id: String) -> void:
	if doc_id not in collected_documents:
		collected_documents.append(doc_id)
		documents_found += 1
		document_collected.emit(doc_id)
		_check_ending_conditions()

func discover_clue(clue_id: String) -> void:
	if clue_id not in discovered_clues:
		discovered_clues.append(clue_id)
		secrets_found += 1
		clue_discovered.emit(clue_id)
		_check_ending_conditions()

func collect_key(key_id: String) -> void:
	if key_id not in collected_keys:
		collected_keys.append(key_id)
		add_to_inventory({"id": key_id, "name": "Chave: " + key_id, "type": "key", "stackable": false, "amount": 1})

func has_key(key_id: String) -> bool:
	return key_id in collected_keys

## Objetivos
func add_objective(objective: Dictionary) -> void:
	if not _has_objective(objective.id):
		objective.completed = false
		active_objectives.append(objective)
		objective_added.emit(objective)

func complete_objective(objective_id: String) -> void:
	for obj in active_objectives:
		if obj.id == objective_id and not obj.completed:
			obj.completed = true
			completed_objectives.append(objective_id)
			objective_completed.emit(objective_id)
			_check_ending_conditions()
			break

func _has_objective(objective_id: String) -> bool:
	for obj in active_objectives:
		if obj.id == objective_id:
			return true
	return false

func get_active_objectives() -> Array[Dictionary]:
	var active = []
	for obj in active_objectives:
		if not obj.completed:
			active.append(obj)
	return active

## Verificação de Finais
func _check_ending_conditions() -> void:
	# Final 1: Fuga - precisa encontrar rota de fuga + chave mestra
	if escape_route_found and has_key("master_key") and has_item("escape_vehicle_keys"):
		_unlock_ending(EndingType.ESCAPE)

	# Final 2: Segredo de Elias - precisa coletar todos os documentos principais + diário final
	var required_docs = ["elias_diary_1", "elias_diary_2", "elias_diary_3", "elias_diary_4", "observer_research", "house_blueprints", "final_letter"]
	var all_found = true
	for doc in required_docs:
		if doc not in collected_documents:
			all_found = false
			break
	if all_found and "elias_truth" in discovered_clues:
		_unlock_ending(EndingType.ELIAS_SECRET)

	# Final 3: Último Morador - Observador completa objetivo + jogador falha em impedir
	if observer_objective_completed and not escape_route_found and not elias_truth_discovered:
		_unlock_ending(EndingType.LAST_RESIDENT)

func _unlock_ending(ending: EndingType) -> void:
	if current_ending == EndingType.NONE:
		current_ending = ending
		_trigger_ending_sequence(ending)

func _trigger_ending_sequence(ending: EndingType) -> void:
	set_game_state(GameState.ENDING)
	SceneManager.instance.transition_to_ending(ending)

func get_ending_name(ending: EndingType) -> String:
	match ending:
		EndingType.ESCAPE: return "A Fuga"
		EndingType.ELIAS_SECRET: return "O Segredo de Elias"
		EndingType.LAST_RESIDENT: return "O Último Morador"
		_: return "Desconhecido"

## Salvamento
func _save_game() -> void:
	SaveManager.instance.save_game({
		"current_state": int(current_state),
		"current_scene": current_scene_name,
		"player_position": player_position,
		"player_facing": player_facing,
		"inventory": inventory,
		"collected_documents": collected_documents,
		"collected_keys": collected_keys,
		"discovered_clues": discovered_clues,
		"active_objectives": active_objectives,
		"completed_objectives": completed_objectives,
		"escape_route_found": escape_route_found,
		"elias_truth_discovered": elias_truth_discovered,
		"observer_objective_completed": observer_objective_completed,
		"current_ending": int(current_ending),
		"playtime": playtime,
		"deaths": deaths,
		"documents_found": documents_found,
		"secrets_found": secrets_found,
		"master_volume": master_volume,
		"music_volume": music_volume,
		"sfx_volume": sfx_volume,
		"vibration_enabled": vibration_enabled,
		"language": language
	})

func _load_game() -> void:
	var data = SaveManager.instance.load_game()
	if data:
		current_state = int(data.get("current_state", 0))
		current_scene_name = data.get("current_scene", "")
		player_position = data.get("player_position", Vector2.ZERO)
		player_facing = data.get("player_facing", Vector2.DOWN)
		inventory = data.get("inventory", [])
		collected_documents = data.get("collected_documents", [])
		collected_keys = data.get("collected_keys", [])
		discovered_clues = data.get("discovered_clues", [])
		active_objectives = data.get("active_objectives", [])
		completed_objectives = data.get("completed_objectives", [])
		escape_route_found = data.get("escape_route_found", false)
		elias_truth_discovered = data.get("elias_truth_discovered", false)
		observer_objective_completed = data.get("observer_objective_completed", false)
		current_ending = int(data.get("current_ending", 0))
		playtime = data.get("playtime", 0.0)
		deaths = data.get("deaths", 0)
		documents_found = data.get("documents_found", 0)
		secrets_found = data.get("secrets_found", 0)
		master_volume = data.get("master_volume", 1.0)
		music_volume = data.get("music_volume", 0.7)
		sfx_volume = data.get("sfx_volume", 1.0)
		vibration_enabled = data.get("vibration_enabled", true)
		language = data.get("language", "pt_BR")
		AudioManager.instance.set_master_volume(master_volume)
		AudioManager.instance.set_music_volume(music_volume)
		AudioManager.instance.set_sfx_volume(sfx_volume)

func _load_settings() -> void:
	var config = ConfigFile.new()
	if config.load("user://settings.cfg") == OK:
		master_volume = config.get_value("audio", "master_volume", 1.0)
		music_volume = config.get_value("audio", "music_volume", 0.7)
		sfx_volume = config.get_value("audio", "sfx_volume", 1.0)
		vibration_enabled = config.get_value("gameplay", "vibration", true)
		language = config.get_value("gameplay", "language", "pt_BR")

func save_settings() -> void:
	var config = ConfigFile.new()
	config.set_value("audio", "master_volume", master_volume)
	config.set_value("audio", "music_volume", music_volume)
	config.set_value("audio", "sfx_volume", sfx_volume)
	config.set_value("gameplay", "vibration", vibration_enabled)
	config.set_value("gameplay", "language", language)
	config.save("user://settings.cfg")

## Utilitários
func new_game() -> void:
	inventory.clear()
	collected_documents.clear()
	collected_keys.clear()
	discovered_clues.clear()
	active_objectives.clear()
	completed_objectives.clear()
	escape_route_found = false
	elias_truth_discovered = false
	observer_objective_completed = false
	current_ending = EndingType.NONE
	playtime = 0.0
	deaths = 0
	documents_found = 0
	secrets_found = 0
	player_position = Vector2(640, 360)
	player_facing = Vector2.DOWN
	set_game_state(GameState.PLAYING)
	SceneManager.instance.change_scene("res://scenes/house/entrance.tscn")

func register_death() -> void:
	deaths += 1
	set_game_state(GameState.GAME_OVER)

## Sistema de Sanidade
var sanity: float = 100.0
var max_sanity: float = 100.0
signal sanity_changed(new_sanity: float, old_sanity: float)

func change_sanity(amount: float) -> void:
	var old_sanity = sanity
	sanity = clamp(sanity + amount, 0.0, max_sanity)
	sanity_changed.emit(sanity, old_sanity)

func get_sanity() -> float:
	return sanity

func set_sanity(value: float) -> void:
	sanity = clamp(value, 0.0, max_sanity)
	sanity_changed.emit(sanity, sanity)

## Encontros com a Entidade
signal entity_encounter(encounter_type: String)
var entity_encounters: Array[String] = []

func register_entity_encounter(encounter_type: String) -> void:
	if encounter_type not in entity_encounters:
		entity_encounters.append(encounter_type)
	entity_encounter.emit(encounter_type)

func get_entity_encounters() -> Array[String]:
	return entity_encounters

## Finais
func trigger_ending(ending: EndingType) -> void:
	if current_ending == EndingType.NONE:
		current_ending = ending
		_trigger_ending_sequence(ending)

func get_completion_percentage() -> float:
	var total_docs = 15
	var total_secrets = 10
	var doc_pct = (documents_found / total_docs) * 50
	var secret_pct = (secrets_found / total_secrets) * 50
	return doc_pct + secret_pct

func format_playtime() -> String:
	var hours = int(playtime / 3600)
	var minutes = int(fmod(playtime, 3600.0) / 60.0)
	var seconds = int(fmod(playtime, 60.0))
	return "%02d:%02d:%02d" % [hours, minutes, seconds]