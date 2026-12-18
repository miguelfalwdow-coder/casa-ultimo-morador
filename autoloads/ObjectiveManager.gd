extends Node

class_name ObjectiveManager

static var instance: ObjectiveManager

signal objective_added(objective_id: String)
signal objective_updated(objective_id: String, progress: float)
signal objective_completed(objective_id: String)
signal objective_failed(objective_id: String)
signal all_objectives_completed()
signal hint_shown(hint_text: String)

# Banco de objetivos
var objectives_database: Dictionary = {}
var active_objectives: Dictionary = {}  # objective_id -> progress (0.0 a 1.0)
var completed_objectives: Array[String] = []
var failed_objectives: Array[String] = []
var current_main_objective: String = ""

func _ready() -> void:
	instance = self
	_initialize_objectives()

func _initialize_objectives() -> void:
	objectives_database = {
		# Capítulo 1
		"arrive_at_house": {
			"id": "arrive_at_house",
			"title": "Chegar à Propriedade",
			"description": "Explore a entrada da casa abandonada.",
			"type": "main",
			"chapter": 1,
			"auto_complete": true,
			"condition": "area_visited_entrance",
			"hint": "Caminhe até a porta principal.",
			"rewards": []
		},
		"enter_house": {
			"id": "enter_house",
			"title": "Entrar na Casa",
			"description": "Encontre uma forma de abrir a porta principal.",
			"type": "main",
			"chapter": 1,
			"condition": "has_item_house_key",
			"hint": "Procure a chave perto da entrada ou no jardim.",
			"rewards": ["unlock_living_room"]
		},
		"explore_living_room": {
			"id": "explore_living_room",
			"title": "Investigar a Sala de Estar",
			"description": "Procure pistas na sala de estar.",
			"type": "main",
			"chapter": 1,
			"condition": "area_visited_living_room",
			"hint": "Examine os móveis e a lareira.",
			"rewards": []
		},
		"find_first_diary": {
			"id": "find_first_diary",
			"title": "Encontrar o Primeiro Diário",
			"description": "Localize o diário de Elias na sala de estar.",
			"type": "main",
			"chapter": 2,
			"condition": "has_read_elias_diary_1",
			"hint": "Verifique a estante e a mesa de canto.",
			"rewards": ["unlock_kitchen", "unlock_hallway_2"]
		},

		# Capítulo 2
		"explore_kitchen": {
			"id": "explore_kitchen",
			"title": "Explorar a Cozinha",
			"description": "Investigue a cozinha por pistas.",
			"type": "main",
			"chapter": 2,
			"condition": "area_visited_kitchen",
			"hint": "Olhe dentro dos armários e na geladeira.",
			"rewards": []
		},
		"explore_bathroom": {
			"id": "explore_bathroom",
			"title": "Investigar o Banheiro",
			"description": "O espelho do banheiro esconde algo.",
			"type": "main",
			"chapter": 2,
			"condition": "area_visited_bathroom",
			"hint": "Examine o espelho de perto.",
			"rewards": []
		},
		"find_elias_bedroom": {
			"id": "find_elias_bedroom",
			"title": "Encontrar o Quarto de Elias",
			"description": "Localize o quarto principal no segundo andar.",
			"type": "main",
			"chapter": 2,
			"condition": "area_visited_elias_bedroom",
			"hint": "Suba as escadas no final do corredor.",
			"rewards": ["unlock_master_bedroom"]
		},
		"read_second_diary": {
			"id": "read_second_diary",
			"title": "Ler o Segundo Diário",
			"description": "Encontre e leia a segunda entrada do diário de Elias.",
			"type": "main",
			"chapter": 3,
			"condition": "has_read_elias_diary_2",
			"hint": "Procure na escrivaninha do quarto.",
			"rewards": []
		},

		# Capítulo 3
		"find_third_diary": {
			"id": "find_third_diary",
			"title": "Ler o Terceiro Diário",
			"description": "Encontre a terceira entrada do diário no escritório.",
			"type": "main",
			"chapter": 3,
			"condition": "has_read_elias_diary_3",
			"hint": "O escritório fica ao lado do quarto principal.",
			"rewards": []
		},
		"find_hidden_letter": {
			"id": "find_hidden_letter",
			"title": "Encontrar a Carta Escondida",
			"description": "Descubra a carta que Elias deixou para trás.",
			"type": "main",
			"chapter": 3,
			"condition": "has_read_elias_letter",
			"hint": "Verifique atrás da estante ou debaixo do tapete.",
			"rewards": []
		},
		"find_basement_key": {
			"id": "find_basement_key",
			"title": "Obter a Chave do Porão",
			"description": "Encontre a chave para acessar o porão.",
			"type": "main",
			"chapter": 3,
			"condition": "has_item_basement_key",
			"hint": "Procure no escritório, talvez em uma gaveta trancada.",
			"rewards": ["unlock_basement"]
		},

		# Capítulo 4
		"enter_basement": {
			"id": "enter_basement",
			"title": "Entrar no Porão",
			"description": "Desça ao porão usando a chave encontrada.",
			"type": "main",
			"chapter": 4,
			"condition": "area_visited_basement",
			"hint": "A porta do porão fica na cozinha.",
			"rewards": []
		},
		"find_research_notes": {
			"id": "find_research_notes",
			"title": "Encontrar Anotações de Pesquisa",
			"description": "Localize os estudos de Elias sobre a entidade.",
			"type": "main",
			"chapter": 4,
			"condition": "has_read_entity_research",
			"hint": "Procure na bancada de trabalho do laboratório.",
			"rewards": []
		},
		"discover_ritual": {
			"id": "discover_ritual",
			"title": "Descobrir o Ritual",
			"description": "Encontre as anotações sobre o ritual de banimento.",
			"type": "main",
			"chapter": 4,
			"condition": "has_read_ritual_notes",
			"hint": "Verifique os arquivos metálicos no canto.",
			"rewards": ["knows_ritual"]
		},
		"find_pendant": {
			"id": "find_pendant",
			"title": "Encontrar o Pingente de Elias",
			"description": "Recupere o medalhão de Elias no porão.",
			"type": "main",
			"chapter": 4,
			"condition": "has_item_elias_pendant",
			"hint": "Está em uma caixa trancada na área de armazenamento.",
			"rewards": ["has_pendant"]
		},
		"survive_first_encounter": {
			"id": "survive_first_encounter",
			"title": "Sobreviver ao Primeiro Encontro",
			"description": "Escape do Observador no porão.",
			"type": "main",
			"chapter": 4,
			"condition": "flag_entity_first_sighting",
			"hint": "Corra! Não olhe para trás. Use o sal se tiver.",
			"rewards": []
		},

		# Capítulo 5
		"find_attic_access": {
			"id": "find_attic_access",
			"title": "Encontrar Acesso ao Sótão",
			"description": "Descubra como subir ao sótão.",
			"type": "main",
			"chapter": 5,
			"condition": "area_visited_attic",
			"hint": "Procure uma escada retrátil no corredor do segundo andar.",
			"rewards": []
		},
		"find_attic_key": {
			"id": "find_attic_key",
			"title": "Obter a Chave do Sótão",
			"description": "Encontre a chave que abre a porta do sótão.",
			"type": "main",
			"chapter": 5,
			"condition": "has_item_attic_key",
			"hint": "Pode estar no quarto principal ou no banheiro.",
			"rewards": ["unlock_attic_hidden"]
		},
		"read_final_entry": {
			"id": "read_final_entry",
			"title": "Ler a Última Entrada",
			"description": "Encontre o último registro de Elias no sótão.",
			"type": "main",
			"chapter": 5,
			"condition": "has_read_elias_final_entry",
			"hint": "Está em uma mesa no canto do sótão.",
			"rewards": ["elias_true_nature"]
		},
		"find_house_history": {
			"id": "find_house_history",
			"title": "Descobrir a História da Casa",
			"description": "Leia o documento sobre a origem da propriedade.",
			"type": "main",
			"chapter": 5,
			"condition": "has_read_house_history",
			"hint": "Procure em uma caixa antiga no sótão.",
			"rewards": ["house_origin"]
		},
		"find_entity_origin": {
			"id": "find_entity_origin",
			"title": "Descobrir a Origem da Entidade",
			"description": "Encontre o fragmento que explica de onde veio o Observador.",
			"type": "main",
			"chapter": 5,
			"condition": "has_read_entity_origin",
			"hint": "Está escondido atrás de uma tábua solta.",
			"rewards": []
		},
		"find_master_key": {
			"id": "find_master_key",
			"title": "Obter a Chave Mestra",
			"description": "Encontre a chave que abre todas as portas.",
			"type": "main",
			"chapter": 5,
			"condition": "has_item_master_key",
			"hint": "Está no observatório, no final do sótão.",
			"rewards": ["unlock_final_room"]
		},
		"prepare_final_ritual": {
			"id": "prepare_final_ritual",
			"title": "Preparar o Ritual Final",
			"description": "Reúna os componentes necessários para o ritual.",
			"type": "main",
			"chapter": 5,
			"condition": "flag_ritual_prepared",
			"hint": "Velas, sal, o pingente e as anotações do ritual.",
			"rewards": []
		},

		# Capítulo 6
		"reach_final_room": {
			"id": "reach_final_room",
			"title": "Chegar à Sala Final",
			"description": "Use a chave mestra para acessar a sala de decisão.",
			"type": "main",
			"chapter": 6,
			"condition": "area_visited_final_room",
			"hint": "A porta fica no final do corredor principal, no térreo.",
			"rewards": []
		},
		"make_final_choice": {
			"id": "make_final_choice",
			"title": "Tomar a Decisão Final",
			"description": "Escolha seu destino: fugir, descobrir a verdade ou aceitar seu papel.",
			"type": "main",
			"chapter": 6,
			"condition": "ending_triggered",
			"hint": "Três caminhos se apresentam. Escolha com sabedoria.",
			"rewards": []
		},

		# Objetivos secundários (opcionais)
		"collect_all_diaries": {
			"id": "collect_all_diaries",
			"title": "Colecionador de Memórias",
			"description": "Encontre todas as 4 entradas do diário de Elias.",
			"type": "side",
			"chapter": 0,
			"condition": "all_diaries_read",
			"hint": "Sala de estar, quarto, escritório, sótão.",
			"rewards": ["achievement_diaries"]
		},
		"find_all_secrets": {
			"id": "find_all_secrets",
			"title": "Caçador de Segredos",
			"description": "Descubra todos os segredos escondidos na casa.",
			"type": "side",
			"chapter": 0,
			"condition": "all_secrets_found",
			"hint": "Examine cada canto, atrás de móveis, debaixo de tapetes.",
			"rewards": ["achievement_secrets"]
		},
		"survive_no_damage": {
			"id": "survive_no_damage",
			"title": "Toque de Mestre",
			"description": "Complete o jogo sem perder sanidade para a entidade.",
			"type": "side",
			"chapter": 0,
			"condition": "no_sanity_loss_to_entity",
			"hint": "Evite a entidade a todo custo. Use o sal.",
			"rewards": ["achievement_perfect"]
		},
		"speedrun": {
			"id": "speedrun",
			"title": "Fuga Rápida",
			"description": "Complete o jogo em menos de 30 minutos.",
			"type": "side",
			"chapter": 0,
			"condition": "playtime_under_30min",
			"hint": "Conheça o caminho. Não leia tudo. Corra.",
			"rewards": ["achievement_speed"]
		}
	}

func add_objective(objective_id: String) -> bool:
	if not objectives_database.has(objective_id):
		push_error("Objetivo não existe: ", objective_id)
		return false

	if objective_id in active_objectives or objective_id in completed_objectives:
		return false

	active_objectives[objective_id] = 0.0
	objective_added.emit(objective_id)

	# Se for objetivo principal, definir como atual
	var obj_data = objectives_database[objective_id]
	if obj_data.get("type") == "main":
		_set_current_main_objective(objective_id)

	return true

func update_objective_progress(objective_id: String, progress: float) -> void:
	if not active_objectives.has(objective_id):
		return

	progress = clamp(progress, 0.0, 1.0)
	active_objectives[objective_id] = progress
	objective_updated.emit(objective_id, progress)

	if progress >= 1.0:
		complete_objective(objective_id)

func complete_objective(objective_id: String) -> void:
	if not active_objectives.has(objective_id):
		return

	active_objectives.erase(objective_id)
	completed_objectives.append(objective_id)
	objective_completed.emit(objective_id)

	# Verificar objetivos auto-completos ligados
	var obj_data = objectives_database[objective_id]
	for reward in obj_data.get("rewards", []):
		_grant_reward(reward)

	# Atualizar objetivo principal atual
	_update_current_main_objective()

	# Verificar se todos os principais do capítulo completaram
	_check_chapter_completion(obj_data.get("chapter", 0))

	# Verificar conclusão total
	if _all_main_objectives_completed():
		all_objectives_completed.emit()

func fail_objective(objective_id: String) -> void:
	if not active_objectives.has(objective_id):
		return

	active_objectives.erase(objective_id)
	failed_objectives.append(objective_id)
	objective_failed.emit(objective_id)

func _grant_reward(reward: String) -> void:
	match reward:
		"unlock_living_room":
			GameManager.instance.add_flag("area_unlocked_living_room")
		"unlock_kitchen":
			GameManager.instance.add_flag("area_unlocked_kitchen")
		"unlock_hallway_2":
			GameManager.instance.add_flag("area_unlocked_hallway_2")
		"unlock_master_bedroom":
			GameManager.instance.add_flag("area_unlocked_master_bedroom")
		"unlock_basement":
			GameManager.instance.add_flag("area_unlocked_basement")
		"unlock_attic_hidden":
			GameManager.instance.add_flag("area_unlocked_attic_hidden")
		"unlock_final_room":
			GameManager.instance.add_flag("area_unlocked_final_room")
		"knows_ritual":
			GameManager.instance.add_flag("knows_ritual")
		"has_pendant":
			GameManager.instance.add_flag("has_pendant")
		"elias_true_nature":
			GameManager.instance.discover_secret("elias_true_nature")
		"house_origin":
			GameManager.instance.discover_secret("house_origin")
		"achievement_diaries":
			GameManager.instance.add_flag("achievement_diaries")
		"achievement_secrets":
			GameManager.instance.add_flag("achievement_secrets")
		"achievement_perfect":
			GameManager.instance.add_flag("achievement_perfect")
		"achievement_speed":
			GameManager.instance.add_flag("achievement_speed")

func _set_current_main_objective(objective_id: String) -> void:
	current_main_objective = objective_id
	UIManager.instance.update_main_objective(objective_id)

func _update_current_main_objective() -> void:
	# Encontrar próximo objetivo principal não completado do capítulo atual
	var current_chapter = GameManager.instance.current_chapter
	for obj_id in objectives_database:
		var data = objectives_database[obj_id]
		if data.get("type") == "main" and data.get("chapter") == current_chapter:
			if obj_id not in completed_objectives and obj_id not in active_objectives:
				add_objective(obj_id)
				break
			elif obj_id in active_objectives:
				_set_current_main_objective(obj_id)
				break

func _check_chapter_completion(chapter: int) -> void:
	if chapter == 0:
		return

	var all_complete = true
	for obj_id in objectives_database:
		var data = objectives_database[obj_id]
		if data.get("type") == "main" and data.get("chapter") == chapter:
			if obj_id not in completed_objectives:
				all_complete = false
				break

	if all_complete and chapter < 6:
		NarrativeManager.instance.complete_chapter(chapter)

func _all_main_objectives_completed() -> bool:
	for obj_id in objectives_database:
		var data = objectives_database[obj_id]
		if data.get("type") == "main" and obj_id not in completed_objectives:
			return false
	return true

func check_condition(condition: String) -> bool:
	match condition:
		"area_visited_entrance":
			return GameManager.instance.has_flag("area_visited_entrance")
		"has_item_house_key":
			return GameManager.instance.has_item("house_key")
		"area_visited_living_room":
			return GameManager.instance.has_flag("area_visited_living_room")
		"has_read_elias_diary_1":
			return GameManager.instance.has_read_document("elias_diary_1")
		"area_visited_kitchen":
			return GameManager.instance.has_flag("area_visited_kitchen")
		"area_visited_bathroom":
			return GameManager.instance.has_flag("area_visited_bathroom")
		"area_visited_elias_bedroom":
			return GameManager.instance.has_flag("area_visited_elias_bedroom")
		"has_read_elias_diary_2":
			return GameManager.instance.has_read_document("elias_diary_2")
		"has_read_elias_diary_3":
			return GameManager.instance.has_read_document("elias_diary_3")
		"has_read_elias_letter":
			return GameManager.instance.has_read_document("elias_letter")
		"has_item_basement_key":
			return GameManager.instance.has_item("basement_key")
		"area_visited_basement":
			return GameManager.instance.has_flag("area_visited_basement")
		"has_read_entity_research":
			return GameManager.instance.has_read_document("entity_research")
		"has_read_ritual_notes":
			return GameManager.instance.has_read_document("ritual_notes")
		"has_item_elias_pendant":
			return GameManager.instance.has_item("elias_pendant")
		"flag_entity_first_sighting":
			return GameManager.instance.has_flag("entity_first_sighting")
		"area_visited_attic":
			return GameManager.instance.has_flag("area_visited_attic")
		"has_item_attic_key":
			return GameManager.instance.has_item("attic_key")
		"has_read_elias_final_entry":
			return GameManager.instance.has_read_document("elias_final_entry")
		"has_read_house_history":
			return GameManager.instance.has_read_document("house_history")
		"has_read_entity_origin":
			return GameManager.instance.has_read_document("entity_origin")
		"has_item_master_key":
			return GameManager.instance.has_item("master_key")
		"flag_ritual_prepared":
			return GameManager.instance.has_flag("ritual_prepared")
		"area_visited_final_room":
			return GameManager.instance.has_flag("area_visited_final_room")
		"ending_triggered":
			return GameManager.instance.current_ending != GameManager.instance.EndingType.NONE
		"all_diaries_read":
			return (GameManager.instance.has_read_document("elias_diary_1") and
					GameManager.instance.has_read_document("elias_diary_2") and
					GameManager.instance.has_read_document("elias_diary_3") and
					GameManager.instance.has_read_document("elias_final_entry"))
		"all_secrets_found":
			return GameManager.instance.stats.secrets_discovered >= 8
		"no_sanity_loss_to_entity":
			return GameManager.instance.get_flag("no_entity_sanity_loss", true)
		"playtime_under_30min":
			return GameManager.instance.playtime < 1800
		_:
			return false

func evaluate_all_conditions() -> void:
	for obj_id in active_objectives:
		var data = objectives_database[obj_id]
		var condition = data.get("condition", "")
		if condition and check_condition(condition):
			complete_objective(obj_id)

func get_active_objectives() -> Array[Dictionary]:
	var result = []
	for obj_id in active_objectives:
		var data = objectives_database[obj_id].duplicate()
		data["progress"] = active_objectives[obj_id]
		result.append(data)
	return result

func get_completed_objectives() -> Array[String]:
	return completed_objectives.duplicate()

func get_current_main_objective() -> Dictionary:
	if current_main_objective != "" and objectives_database.has(current_main_objective):
		var data = objectives_database[current_main_objective].duplicate()
		data["progress"] = active_objectives.get(current_main_objective, 0.0)
		return data
	return {}

func get_objective_data(objective_id: String) -> Dictionary:
	return objectives_database.get(objective_id, {}).duplicate()

func show_hint(objective_id: String) -> void:
	if objectives_database.has(objective_id):
		var hint = objectives_database[objective_id].get("hint", "")
		if hint:
			hint_shown.emit(hint)
			UIManager.instance.show_hint(hint)

func reset_objectives() -> void:
	active_objectives.clear()
	completed_objectives.clear()
	failed_objectives.clear()
	current_main_objective = ""
	# Re-adicionar objetivo inicial
	add_objective("arrive_at_house")

func save_objectives() -> Dictionary:
	return {
		"active": active_objectives,
		"completed": completed_objectives,
		"failed": failed_objectives,
		"current_main": current_main_objective
	}

func load_objectives(data: Dictionary) -> void:
	active_objectives = data.get("active", {})
	completed_objectives = data.get("completed", [])
	failed_objectives = data.get("failed", [])
	current_main_objective = data.get("current_main", "")
	if current_main_objective != "":
		UIManager.instance.update_main_objective(current_main_objective)
