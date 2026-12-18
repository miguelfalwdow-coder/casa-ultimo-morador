extends Node

class_name InventoryManager

signal item_added(item_id: String, quantity: int)
signal item_removed(item_id: String, quantity: int)
signal item_used(item_id: String)
signal item_selected(item_id: String)
signal inventory_full()
signal inventory_changed()

# Definição dos itens do jogo
var item_database: Dictionary = {}
var inventory: Dictionary = {}  # item_id -> quantity
var max_slots: int = 20
var selected_item: String = ""

func _ready() -> void:
	_initialize_item_database()

func _initialize_item_database() -> void:
	item_database = {
		# Chaves
		"house_key": {
			"id": "house_key",
			"name": "Chave da Casa",
			"description": "Chave antiga de ferro. Abre a porta principal.",
			"type": "key",
			"icon": "res://assets/sprites/items/key_house.png",
			"stackable": false,
			"usable": false,
			"important": true
		},
		"basement_key": {
			"id": "basement_key",
			"name": "Chave do Porão",
			"description": "Chave enferrujada com etiqueta 'Porão'. Encontrada no escritório.",
			"type": "key",
			"icon": "res://assets/sprites/items/key_basement.png",
			"stackable": false,
			"usable": false,
			"important": true
		},
		"attic_key": {
			"id": "attic_key",
			"name": "Chave do Sótão",
			"description": "Chave pequena de latão. Dá acesso ao sótão.",
			"type": "key",
			"icon": "res://assets/sprites/items/key_attic.png",
			"stackable": false,
			"usable": false,
			"important": true
		},
		"master_key": {
			"id": "master_key",
			"name": "Chave Mestra",
			"description": "Chave ornamental que abre todas as portas da casa. Necessária para o final.",
			"type": "key",
			"icon": "res://assets/sprites/items/key_master.png",
			"stackable": false,
			"usable": false,
			"important": true
		},

		# Itens de história
		"elias_pendant": {
			"id": "elias_pendant",
			"name": "Pingente de Elias",
			"description": "Um medalhão de prata com uma foto desbotada dentro. Pertenceu a Elias.",
			"type": "story",
			"icon": "res://assets/sprites/items/pendant.png",
			"stackable": false,
			"usable": true,
			"use_action": "inspect",
			"important": true
		},
		"elias_diary_1": {
			"id": "elias_diary_1",
			"name": "Diário de Elias - Entrada 1",
			"description": "Primeiro diário encontrado. Fala sobre sons estranhos na casa.",
			"type": "document",
			"icon": "res://assets/sprites/items/diary.png",
			"stackable": false,
			"usable": true,
			"use_action": "read",
			"document_id": "elias_diary_1",
			"important": true
		},
		"elias_diary_2": {
			"id": "elias_diary_2",
			"name": "Diário de Elias - Entrada 2",
			"description": "Elias descreve a primeira aparição do Observador.",
			"type": "document",
			"icon": "res://assets/sprites/items/diary.png",
			"stackable": false,
			"usable": true,
			"use_action": "read",
			"document_id": "elias_diary_2",
			"important": true
		},
		"elias_diary_3": {
			"id": "elias_diary_3",
			"name": "Diário de Elias - Entrada 3",
			"description": "Elias detalha seus experimentos para entender a entidade.",
			"type": "document",
			"icon": "res://assets/sprites/items/diary.png",
			"stackable": false,
			"usable": true,
			"use_action": "read",
			"document_id": "elias_diary_3",
			"important": true
		},
		"elias_letter": {
			"id": "elias_letter",
			"name": "Carta de Elias",
			"description": "Carta endereçada a quem encontrar. Revela o verdadeiro propósito de Elias.",
			"type": "document",
			"icon": "res://assets/sprites/items/letter.png",
			"stackable": false,
			"usable": true,
			"use_action": "read",
			"document_id": "elias_letter",
			"important": true
		},
		"entity_research": {
			"id": "entity_research",
			"name": "Pesquisa da Entidade",
			"description": "Anotações técnicas sobre a natureza do Observador. Encontrado no porão.",
			"type": "document",
			"icon": "res://assets/sprites/items/research.png",
			"stackable": false,
			"usable": true,
			"use_action": "read",
			"document_id": "entity_research",
			"important": true
		},
		"ritual_notes": {
			"id": "ritual_notes",
			"name": "Anotações do Ritual",
			"description": "Instruções para um ritual de banimento ou ligação. Parte está ilegível.",
			"type": "document",
			"icon": "res://assets/sprites/items/ritual.png",
			"stackable": false,
			"usable": true,
			"use_action": "read",
			"document_id": "ritual_notes",
			"important": true
		},
		"elias_final_entry": {
			"id": "elias_final_entry",
			"name": "Última Entrada de Elias",
			"description": "O último registro de Elias. A verdade final.",
			"type": "document",
			"icon": "res://assets/sprites/items/diary_final.png",
			"stackable": false,
			"usable": true,
			"use_action": "read",
			"document_id": "elias_final_entry",
			"important": true
		},
		"house_history": {
			"id": "house_history",
			"name": "História da Casa",
			"description": "Documento antigo sobre a origem da propriedade.",
			"type": "document",
			"icon": "res://assets/sprites/items/history.png",
			"stackable": false,
			"usable": true,
			"use_action": "read",
			"document_id": "house_history",
			"important": true
		},
		"entity_origin": {
			"id": "entity_origin",
			"name": "Origem da Entidade",
			"description": "Fragmento de texto descrevendo de onde veio o Observador.",
			"type": "document",
			"icon": "res://assets/sprites/items/origin.png",
			"stackable": false,
			"usable": true,
			"use_action": "read",
			"document_id": "entity_origin",
			"important": true
		},

		# Itens de puzzle
		"crank_handle": {
			"id": "crank_handle",
			"name": "Manivela",
			"description": "Manivela de metal. Parece encaixar em algum mecanismo.",
			"type": "puzzle",
			"icon": "res://assets/sprites/items/crank.png",
			"stackable": false,
			"usable": true,
			"use_action": "use_on_mechanism"
		},
		"gear_small": {
			"id": "gear_small",
			"name": "Engrenagem Pequena",
			"description": "Engrenagem de latão. Parte de um mecanismo maior.",
			"type": "puzzle",
			"icon": "res://assets/sprites/items/gear.png",
			"stackable": true,
			"max_stack": 3,
			"usable": false
		},
		"lens_crystal": {
			"id": "lens_crystal",
			"name": "Lente de Cristal",
			"description": "Cristal lapidado que reflete luz de forma estranha.",
			"type": "puzzle",
			"icon": "res://assets/sprites/items/lens.png",
			"stackable": false,
			"usable": true,
			"use_action": "use_on_device"
		},
		"candle_ritual": {
			"id": "candle_ritual",
			"name": "Vela Ritualística",
			"description": "Vela preta com runas gravadas. Necessária para o ritual.",
			"type": "puzzle",
			"icon": "res://assets/sprites/items/candle.png",
			"stackable": true,
			"max_stack": 5,
			"usable": true,
			"use_action": "light"
		},
		"salt_pouch": {
			"id": "salt_pouch",
			"name": "Saco de Sal",
			"description": "Sal grosso para proteção. Pode criar barreiras temporárias.",
			"type": "consumable",
			"icon": "res://assets/sprites/items/salt.png",
			"stackable": true,
			"max_stack": 3,
			"usable": true,
			"use_action": "create_barrier"
		},

		# Consumíveis
		"sanity_pills": {
			"id": "sanity_pills",
			"name": "Comprimidos Calmantes",
			"description": "Restauram um pouco de sanidade. Uso único.",
			"type": "consumable",
			"icon": "res://assets/sprites/items/pills.png",
			"stackable": true,
			"max_stack": 5,
			"usable": true,
			"use_action": "restore_sanity",
			"effect_value": 20
		},
		"flashlight": {
			"id": "flashlight",
			"name": "Lanterna",
			"description": "Lanterna antiga. Pilhas fracas mas funcionais.",
			"type": "tool",
			"icon": "res://assets/sprites/items/flashlight.png",
			"stackable": false,
			"usable": true,
			"use_action": "toggle_light"
		},
		"matchbox": {
			"id": "matchbox",
			"name": "Caixa de Fósforos",
			"description": "Poucos fósforos restantes. Úteis para velas.",
			"type": "consumable",
			"icon": "res://assets/sprites/items/matches.png",
			"stackable": true,
			"max_stack": 2,
			"usable": true,
			"use_action": "light_source"
		}
	}

func add_item(item_id: String, quantity: int = 1) -> bool:
	if not item_database.has(item_id):
		push_error("Item não existe no banco de dados: ", item_id)
		return false

	var item_data = item_database[item_id]
	var max_stack = item_data.get("max_stack", 1) if item_data.get("stackable", false) else 1
	var current_qty = inventory.get(item_id, 0)

	if current_qty + quantity > max_stack:
		quantity = max_stack - current_qty
		if quantity <= 0:
			inventory_full.emit()
			return false

	inventory[item_id] = current_qty + quantity
	item_added.emit(item_id, quantity)
	inventory_changed.emit()

	# Adicionar ao GameManager para tracking
	GameManager.instance.collect_item(item_id)

	return true

func remove_item(item_id: String, quantity: int = 1) -> bool:
	if not inventory.has(item_id):
		return false

	var current_qty = inventory[item_id]
	if current_qty <= quantity:
		inventory.erase(item_id)
		removed_qty = current_qty
	else:
		inventory[item_id] = current_qty - quantity
		removed_qty = quantity

	item_removed.emit(item_id, removed_qty)
	inventory_changed.emit()

	# Remover do GameManager se quantidade chegar a zero
	if not inventory.has(item_id):
		GameManager.instance.remove_item(item_id)

	return true

func has_item(item_id: String) -> bool:
	return inventory.has(item_id)

func get_item_quantity(item_id: String) -> int:
	return inventory.get(item_id, 0)

func get_item_data(item_id: String) -> Dictionary:
	return item_database.get(item_id, {}).duplicate()

func use_item(item_id: String) -> bool:
	if not inventory.has(item_id):
		return false

	var item_data = item_database[item_id]
	if not item_data.get("usable", false):
		return false

	var use_action = item_data.get("use_action", "")
	var success = false

	match use_action:
		"read":
			success = _use_read_document(item_id, item_data)
		"inspect":
			success = _use_inspect(item_id, item_data)
		"restore_sanity":
			success = _use_restore_sanity(item_id, item_data)
		"create_barrier":
			success = _use_create_barrier(item_id, item_data)
		"toggle_light":
			success = _use_toggle_light(item_id, item_data)
		"use_on_mechanism":
			success = _use_on_mechanism(item_id, item_data)
		"use_on_device":
			success = _use_on_device(item_id, item_data)
		"light":
			success = _use_light(item_id, item_data)
		"light_source":
			success = _use_light_source(item_id, item_data)

	if success:
		item_used.emit(item_id)
		# Consumíveis são removidos após uso
		if item_data.get("type") == "consumable":
			remove_item(item_id, 1)

	return success

func _use_read_document(item_id: String, item_data: Dictionary) -> bool:
	var doc_id = item_data.get("document_id", "")
	if doc_id:
		GameManager.instance.read_document(doc_id)
		UIManager.instance.show_document(doc_id)
	return true

func _use_inspect(item_id: String, item_data: Dictionary) -> bool:
	UIManager.instance.show_item_inspection(item_id, item_data)
	return true

func _use_restore_sanity(item_id: String, item_data: Dictionary) -> bool:
	var value = item_data.get("effect_value", 10)
	GameManager.instance.change_sanity(value)
	AudioManager.instance.play_sfx("ui_success", 0.7)
	return true

func _use_create_barrier(item_id: String, item_data: Dictionary) -> bool:
	# Criar barreira de sal temporária
	EntityManager.banish_temporarily(15.0)
	AudioManager.instance.play_sfx("puzzle_solve", 0.8)
	UIManager.instance.show_notification("Barreira de sal criada. A entidade recua temporariamente.")
	return true

func _use_toggle_light(item_id: String, item_data: Dictionary) -> bool:
	# Toggle lanterna no jogador
	PlayerController.toggle_flashlight()
	AudioManager.instance.play_sfx("switch_click", 0.5)
	return true

func _use_on_mechanism(item_id: String, item_data: Dictionary) -> bool:
	# Verificar se está perto de mecanismo compatível
	var player = PlayerController.get_instance()
	if player and player.is_near_mechanism():
		player.activate_mechanism(item_id)
		return true
	UIManager.instance.show_notification("Nenhum mecanismo compatível por perto.")
	return false

func _use_on_device(item_id: String, item_data: Dictionary) -> bool:
	var player = PlayerController.get_instance()
	if player and player.is_near_device():
		player.activate_device(item_id)
		return true
	UIManager.instance.show_notification("Nenhum dispositivo compatível por perto.")
	return false

func _use_light(item_id: String, item_data: Dictionary) -> bool:
	var player = PlayerController.get_instance()
	if player and player.is_at_ritual_spot():
		player.light_ritual_candle()
		return true
	UIManager.instance.show_notification("Não há onde acender esta vela agora.")
	return false

func _use_light_source(item_id: String, item_data: Dictionary) -> bool:
	PlayerController.light_temp_source()
	AudioManager.instance.play_sfx("switch_click", 0.5)
	return true

func select_item(item_id: String) -> void:
	if inventory.has(item_id):
		selected_item = item_id
		item_selected.emit(item_id)

func get_selected_item() -> String:
	return selected_item

func get_inventory_items() -> Array[Dictionary]:
	var items = []
	for item_id in inventory:
		var data = item_database[item_id].duplicate()
		data["quantity"] = inventory[item_id]
		items.append(data)
	return items

func get_items_by_type(type: String) -> Array[Dictionary]:
	var items = []
	for item_id in inventory:
		var data = item_database[item_id]
		if data.get("type") == type:
			var d = data.duplicate()
			d["quantity"] = inventory[item_id]
			items.append(d)
	return items

func get_all_item_ids() -> Array[String]:
	return inventory.keys()

func is_full() -> bool:
	var used_slots = 0
	for item_id in inventory:
		var data = item_database[item_id]
		if data.get("stackable", false):
			used_slots += 1
		else:
			used_slots += inventory[item_id]
	return used_slots >= max_slots

func get_free_slots() -> int:
	var used = 0
	for item_id in inventory:
		var data = item_database[item_id]
		if data.get("stackable", false):
			used += 1
		else:
			used += inventory[item_id]
	return max_slots - used

func clear_inventory() -> void:
	inventory.clear()
	selected_item = ""
	inventory_changed.emit()

func save_inventory() -> Dictionary:
	return inventory.duplicate()

func load_inventory(data: Dictionary) -> void:
	inventory = data.duplicate()
	inventory_changed.emit()
