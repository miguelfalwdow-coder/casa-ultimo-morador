extends Node2D

signal secret_found(secret_id: String)
signal puzzle_solved(puzzle_id: String)

@onready var workbench_interact: Area2D = %WorkbenchInteract
@onready var research_notes: Area2D = %ResearchNotes
@onready var ritual_notes: Area2D = %RitualNotes
@onready var pendant_box: Area2D = %PendantBox
@onready var pendant_box_sprite: AnimatedSprite2D = %PendantBox/Sprite
@onready var storage_interact: Area2D = %StorageInteract
@onready var entity_research: Area2D = %EntityResearch
@onready var furnace_interact: Area2D = %FurnaceInteract
@onready var furnace_sprite: AnimatedSprite2D = %Furniture/Furnace
@onready var ritual_puzzle: Area2D = %RitualPuzzle
@onready var workbench_light: Light2D = %Lighting/WorkbenchLight
@onready var to_kitchen: Area2D = %ToKitchen

var research_collected: bool = false
var ritual_collected: bool = false
var pendant_collected: bool = false
var entity_research_collected: bool = false
var furnace_on: bool = false
var ritual_puzzle_solved: bool = false
var entity_encountered: bool = false

func _ready() -> void:
	_setup_interactables()
	_restore_state()
	_setup_triggers()

func _setup_triggers() -> void:
	to_kitchen.body_entered.connect(_on_kitchen_entered)

func _setup_interactables() -> void:
	workbench_interact.body_entered.connect(_on_workbench_entered)
	workbench_interact.body_exited.connect(_on_workbench_exited)

	research_notes.body_entered.connect(_on_research_entered)
	research_notes.body_exited.connect(_on_research_exited)

	ritual_notes.body_entered.connect(_on_ritual_notes_entered)
	ritual_notes.body_exited.connect(_on_ritual_notes_exited)

	pendant_box.body_entered.connect(_on_pendant_entered)
	pendant_box.body_exited.connect(_on_pendant_exited)

	storage_interact.body_entered.connect(_on_storage_entered)
	storage_interact.body_exited.connect(_on_storage_exited)

	entity_research.body_entered.connect(_on_entity_research_entered)
	entity_research.body_exited.connect(_on_entity_research_exited)

	furnace_interact.body_entered.connect(_on_furnace_entered)
	furnace_interact.body_exited.connect(_on_furnace_exited)

	ritual_puzzle.body_entered.connect(_on_ritual_puzzle_entered)
	ritual_puzzle.body_exited.connect(_on_ritual_puzzle_exited)

func _restore_state() -> void:
	research_collected = GameManager.has_item("entity_research")
	ritual_collected = GameManager.has_item("ritual_notes")
	pendant_collected = GameManager.has_item("elias_pendant")
	entity_research_collected = GameManager.has_read_document("entity_research")
	furnace_on = GameManager.has_flag("basement_furnace_on")
	ritual_puzzle_solved = GameManager.has_flag("basement_ritual_puzzle")
	entity_encountered = GameManager.has_flag("entity_first_sighting")

	if research_collected and research_notes:
		research_notes.queue_free()
		research_notes = null

	if ritual_collected and ritual_notes:
		ritual_notes.queue_free()
		ritual_notes = null

	if pendant_collected and pendant_box:
		pendant_box.queue_free()
		pendant_box = null

	if entity_research_collected and entity_research:
		entity_research.queue_free()
		entity_research = null

	if furnace_on:
		furnace_sprite.play("on")
		workbench_light.enabled = true

	if ritual_puzzle_solved:
		# Puzzle resolvido - área do ritual preparada
		pass

func setup_room(room_name: String) -> void:
	pass

# ===== BANCADA DE TRABALHO =====
func _on_workbench_entered(body: Node) -> void:
	if body.is_in_group("player"):
		if not furnace_on:
			body.get_interaction_data = callable(self, "_get_workbench_interaction_off")
		else:
			body.get_interaction_data = callable(self, "_get_workbench_interaction_on")

func _on_workbench_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_workbench_interaction_off() -> Dictionary:
	return {"action": "turn_on", "prompt": "Acender lampada da bancada"}

func _get_workbench_interaction_on() -> Dictionary:
	return {"action": "examine", "prompt": "Examinar bancada"}

func interact_workbench(action: String) -> bool:
	match action:
		"turn_on":
			_turn_on_workbench()
			return true
		"examine":
			_examine_workbench()
			return true
	return false

func _turn_on_workbench() -> void:
	furnace_on = true
	GameManager.add_flag("basement_furnace_on")
	furnace_sprite.play("on")
	workbench_light.enabled = true
	AudioManager.play_sfx("switch_click", 0.5)
	UIManager.show_notification("A luz fraca da bancada ilumina os papéis.", 2.0)

func _examine_workbench() -> void:
	UIManager.show_notification("Ferramentas enferrujadas, frascos vazios, anotações técnicas.", 2.0)

# ===== ANOTAÇÕES DE PESQUISA =====
func _on_research_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_research_interaction")

func _on_research_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_research_interaction() -> Dictionary:
	return {"action": "read", "prompt": "Ler anotações de pesquisa"}

func interact_research(action: String) -> bool:
	if action == "read":
		_read_research()
		return true
	return false

func _read_research() -> void:
	if research_collected:
		return

	research_collected = true
	InventoryManager.add_item("entity_research")
	AudioManager.play_sfx("read_paper", 0.6)
	UIManager.show_notification("Anotações de Pesquisa da Entidade obtidas!", 3.0, "item")

	var tween = research_notes.create_tween()
	tween.tween_property(research_notes, "modulate:a", 0.0, 0.3)
	tween.finished.connect(research_notes.queue_free.bind)
	research_notes = null

	ObjectiveManager.complete_objective("find_research_notes")
	NarrativeManager.trigger_custom_event("elias_voice")

# ===== ANOTAÇÕES DO RITUAL =====
func _on_ritual_notes_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_ritual_notes_interaction")

func _on_ritual_notes_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_ritual_notes_interaction() -> Dictionary:
	return {"action": "read", "prompt": "Ler anotações do ritual"}

func interact_ritual_notes(action: String) -> bool:
	if action == "read":
		_read_ritual_notes()
		return true
	return false

func _read_ritual_notes() -> void:
	if ritual_collected:
		return

	ritual_collected = true
	InventoryManager.add_item("ritual_notes")
	AudioManager.play_sfx("read_paper", 0.6)
	UIManager.show_notification("Anotações do Ritual obtidas!", 3.0, "item")

	var tween = ritual_notes.create_tween()
	tween.tween_property(ritual_notes, "modulate:a", 0.0, 0.3)
	tween.finished.connect(ritual_notes.queue_free.bind)
	ritual_notes = null

	ObjectiveManager.complete_objective("discover_ritual")
	NarrativeManager.trigger_custom_event("ritual_discovery")
	GameManager.add_flag("knows_ritual")

# ===== CAIXA DO PINGENTE =====
func _on_pendant_entered(body: Node) -> void:
	if body.is_in_group("player"):
		if pendant_collected:
			body.get_interaction_data = callable(self, "_get_pendant_interaction_empty")
		else:
			body.get_interaction_data = callable(self, "_get_pendant_interaction_closed")

func _on_pendant_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_pendant_interaction_closed() -> Dictionary:
	return {"action": "open", "prompt": "Abrir caixa"}

func _get_pendant_interaction_empty() -> Dictionary:
	return {"action": "examine", "prompt": "Examinar caixa vazia"}

func interact_pendant(action: String) -> bool:
	match action:
		"open":
			_open_pendant_box()
			return true
		"examine":
			_examine_pendant_box()
			return true
	return false

func _open_pendant_box() -> void:
	pendant_collected = true
	InventoryManager.add_item("elias_pendant")
	GameManager.add_flag("has_pendant")
	pendant_box_sprite.play("open")
	AudioManager.play_sfx("secret_open", 0.8)
	UIManager.show_notification("Pingente de Elias obtido! Uma foto desbotada dentro.", 4.0, "item")
	NarrativeManager.trigger_custom_event("pendant_found")
	ObjectiveManager.complete_objective("find_pendant")

	var tween = pendant_box.create_tween()
	tween.tween_callback(pendant_box.queue_free.bind).set_delay(2.0)
	pendant_box = null

func _examine_pendant_box() -> void:
	UIManager.show_notification("Caixa de madeira vazia. O pingente já foi levado.", 2.0)

# ===== ARMAZENAMENTO =====
func _on_storage_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_storage_interaction")

func _on_storage_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_storage_interaction() -> Dictionary:
	return {"action": "search", "prompt": "Revistar caixas"}

func interact_storage(action: String) -> bool:
	if action == "search":
		_search_storage()
		return true
	return false

func _search_storage() -> void:
	# Chance de encontrar velas ritualísticas ou sal
	if not GameManager.has_item("candle_ritual") and randf() < 0.4:
		InventoryManager.add_item("candle_ritual", 3)
		UIManager.show_notification("Encontrou velas ritualísticas! (x3)", 3.0, "item")
		AudioManager.play_sfx("pickup_item", 0.7)
	elif not GameManager.has_item("salt_pouch") and randf() < 0.3:
		InventoryManager.add_item("salt_pouch")
		UIManager.show_notification("Encontrou um saco de sal grosso!", 3.0, "item")
		AudioManager.play_sfx("pickup_item", 0.7)
	else:
		UIManager.show_notification("Apenas caixas vazias e poeira.", 2.0)
		AudioManager.play_sfx("object_move", 0.4)

# ===== PESQUISA DA ENTIDADE (ARQUIVO) =====
func _on_entity_research_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_entity_research_interaction")

func _on_entity_research_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_entity_research_interaction() -> Dictionary:
	return {"action": "read", "prompt": "Ler pesquisa da entidade"}

func interact_entity_research(action: String) -> bool:
	if action == "read":
		_read_entity_research()
		return true
	return false

func _read_entity_research() -> void:
	if entity_research_collected:
		return

	entity_research_collected = true
	GameManager.read_document("entity_research")
	UIManager.show_document("entity_research")
	AudioManager.play_sfx("read_paper", 0.6)

	var tween = entity_research.create_tween()
	tween.tween_property(entity_research, "modulate:a", 0.0, 0.3)
	tween.finished.connect(entity_research.queue_free.bind)
	entity_research = null

# ===== FORNALHA =====
func _on_furnace_entered(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = callable(self, "_get_furnace_interaction")

func _on_furnace_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_furnace_interaction() -> Dictionary:
	return {"action": "examine", "prompt": "Examinar fornalha"}

func interact_furnace(action: String) -> bool:
	if action == "examine":
		_examine_furnace()
		return true
	return false

func _examine_furnace() -> void:
	UIManager.show_notification("Fornalha antiga. Cinzas frias. Algo foi queimado aqui recentemente.", 3.0)
	GameManager.change_sanity(-3)

	# Trigger primeiro encontro se ainda não aconteceu
	if not entity_encountered and GameManager.current_chapter >= 4:
		callable(self, "_trigger_first_encounter").call_deferred()

# ===== PUZZLE DO RITUAL =====
func _on_ritual_puzzle_entered(body: Node) -> void:
	if body.is_in_group("player"):
		if ritual_puzzle_solved:
			body.get_interaction_data = callable(self, "_get_ritual_puzzle_interaction_done")
		else:
			body.get_interaction_data = callable(self, "_get_ritual_puzzle_interaction")

func _on_ritual_puzzle_exited(body: Node) -> void:
	if body.is_in_group("player"):
		body.get_interaction_data = null

func _get_ritual_puzzle_interaction() -> Dictionary:
	# Verificar se tem itens necessários
	var has_candles = GameManager.has_item("candle_ritual")
	var has_salt = GameManager.has_item("salt_pouch")
	var has_pendant = GameManager.has_item("elias_pendant")
	var has_notes = GameManager.has_item("ritual_notes")

	if has_candles and has_salt and has_pendant and has_notes:
		return {"action": "perform_ritual", "prompt": "Realizar ritual"}
	else:
		var missing = []
		if not has_candles: missing.append("velas")
		if not has_salt: missing.append("sal")
		if not has_pendant: missing.append("pingente")
		if not has_notes: missing.append("anotações")
		return {"action": "check_ritual", "prompt": "Verificar ritual (falta: " + ", ".join(missing) + ")"}

func _get_ritual_puzzle_interaction_done() -> Dictionary:
	return {"action": "examine", "prompt": "Examinar círculo de ritual"}

func interact_ritual_puzzle(action: String) -> bool:
	match action:
		"perform_ritual":
			_perform_ritual()
			return true
		"check_ritual":
			_check_ritual()
			return true
		"examine":
			_examine_ritual_circle()
			return true
	return false

func _perform_ritual() -> void:
	ritual_puzzle_solved = true
	GameManager.add_flag("basement_ritual_puzzle")
	GameManager.add_flag("ritual_prepared")
	GameManager.solve_puzzle("basement_ritual_puzzle")

	# Consumir itens
	InventoryManager.remove_item("candle_ritual", 3)
	InventoryManager.remove_item("salt_pouch")
	# Pendente e notas ficam

	AudioManager.play_sfx("puzzle_solve", 1.0)
	AudioManager.play_music("revelation", 2.0)
	UIManager.show_notification("O ritual foi preparado. O ar fica pesado... algo mudou.", 5.0, "important")
	puzzle_solved.emit("basement_ritual_puzzle")

	# Trigger narrativa
	NarrativeManager.trigger_custom_event("ritual_preparation_complete")

func _check_ritual() -> void:
	UIManager.show_notification("Preciso reunir todos os componentes primeiro.", 2.0)

func _examine_ritual_circle() -> void:
	UIManager.show_notification("Um círculo de sal com runas. Velas nos pontos cardeais. O pingente no centro.", 3.0)

# ===== PRIMEIRO ENCONTRO COM A ENTIDADE =====
func _trigger_first_encounter() -> void:
	entity_encountered = true
	GameManager.add_flag("entity_first_sighting")

	# Forçar estado de caça na entidade
	ObserverAI.force_hunt()
	ObserverAI.set_aggression(3)

	# Jumpscare cinemático
	AudioManager.play_entity_sfx("entity_appear", 1.0)
	AudioManager.play_music("entity_encounter", 0.5)
	UIManager.apply_screen_effect("jumpscare_flash", 1.0)
	UIManager.apply_screen_effect("screen_shake", 1.0)
	GameManager.change_sanity(-25)
	GameManager.register_entity_encounter("first_sighting")

	UIManager.show_notification("VOCÊ NÃO DEVERIA TER DESCIDO AQUI", 3.0, "important")

	# Após 3 segundos, banir temporariamente
	var tween = create_tween()
	tween.tween_callback(ObserverAI.banish.bind(20.0)).set_delay(3.0)

	ObjectiveManager.complete_objective("survive_first_encounter")

# ===== TRIGGERS =====
func _on_kitchen_entered(body: Node) -> void:
	if body.is_in_group("player"):
		HouseManager.teleport_player_to_room("kitchen")

func is_mechanism() -> bool:
	return true

func is_device() -> bool:
	return false

func is_ritual_spot() -> bool:
	return ritual_puzzle_solved
