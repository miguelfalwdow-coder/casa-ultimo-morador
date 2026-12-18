extends Node

class_name SceneManager

# Referências
var current_scene: Node
var previous_scene_path: String = ""
var transition_type: String = "fade"
var transition_duration: float = 1.0

# Scenes de transição
var _transition_scene: PackedScene
var _transition_instance: Node
var _is_transitioning: bool = false

# Callbacks
var _on_transition_complete: Callable
var _load_callback: Callable

func _ready() -> void:
	# Carregar cena de transição
	_transition_scene = preload("res://scenes/transitions/scene_transition.tscn")

	# Conectar sinal de mudança de cena da árvore
	get_tree().connect("scene_changed", Callable(self, "_on_scene_changed"))

func _on_scene_changed() -> void:
	current_scene = get_tree().current_scene

## Transição de Cena Principal
func change_scene(scene_path: String, transition: String = "fade", duration: float = 1.0) -> void:
	if _is_transitioning:
		push_warning("Transição já em andamento, ignorando...")
		return

	transition_type = transition
	transition_duration = duration
	_is_transitioning = true

	# Criar instância de transição
	_transition_instance = _transition_scene.instantiate()
	get_tree().root.add_child(_transition_instance)
	_transition_instance.z_index = 1000

	# Configurar transição
	_transition_instance.transition_type = transition_type
	_transition_instance.duration = transition_duration

	# Conectar sinais
	_transition_instance.transition_out_finished.connect(_on_transition_out_finished.bind(scene_path))
	_transition_instance.transition_in_finished.connect(_on_transition_in_finished)

	# Iniciar transição de saída
	_transition_instance.start_transition_out()

	# Pausar áudio durante transição
	AudioManager.instance.pause_music()

func _on_transition_out_finished(scene_path: String) -> void:
	# Carregar nova cena
	var error = ResourceLoader.load_threaded_request(scene_path)
	if error != OK:
		push_error("Falha ao solicitar carregamento: %s" % scene_path)
		_transition_instance.start_transition_in()
		_is_transitioning = false
		return

	# Aguardar carregamento (usar call_deferred para próxima frame)
	call_deferred("_load_and_switch_scene", scene_path)

func _load_and_switch_scene(scene_path: String) -> void:
	var error = ResourceLoader.load_threaded_get(scene_path)
	if error != OK:
		push_error("Falha ao carregar cena: %s" % scene_path)
		if _transition_instance and _transition_instance.is_inside_tree():
			_transition_instance.start_transition_in()
		_is_transitioning = false
		AudioManager.instance.resume_music()
		return

	var packed_scene = ResourceLoader.load_threaded_get(scene_path)
	if not packed_scene:
		push_error("Cena não encontrada: %s" % scene_path)
		if _transition_instance and _transition_instance.is_inside_tree():
			_transition_instance.start_transition_in()
		_is_transitioning = false
		AudioManager.instance.resume_music()
		return

	previous_scene_path = current_scene.get_scene_file_path() if current_scene else ""

	# Trocar cena
	get_tree().change_scene_to_packed(packed_scene)

	# Atualizar GameManager
	GameManager.instance.current_scene_name = scene_path

func _on_transition_in_finished() -> void:
	if _transition_instance and _transition_instance.is_inside_tree():
		_transition_instance.queue_free()
		_transition_instance = null

	_is_transitioning = false
	AudioManager.instance.resume_music()

	if _on_transition_complete:
		_on_transition_complete.call()
		_on_transition_complete = null

func set_transition_complete_callback(callback: Callable) -> void:
	_on_transition_complete = callback

## Transição para Finais
func transition_to_ending(ending_type: int) -> void:
	# Parar música atual
	AudioManager.instance.stop_music(true)

	# Carregar cena de final específica
	var ending_scenes = {
		0: "res://scenes/endings/ending_escape.tscn",
		1: "res://scenes/endings/ending_elias_secret.tscn",
		2: "res://scenes/endings/ending_last_resident.tscn"
	}

	var scene_path = ending_scenes.get(ending_type, "res://scenes/endings/ending_escape.tscn")
	change_scene(scene_path, "fade_black", 2.0)

## Game Over
func show_game_over() -> void:
	# Mostrar tela de game over sobre a cena atual
	var game_over_scene = preload("res://scenes/ui/game_over_screen.tscn")
	var instance = game_over_scene.instantiate()
	get_tree().root.add_child(instance)
	instance.z_index = 500

	# Tocar som de game over
	AudioManager.instance.play_sfx("res://assets/audio/sfx/game_over.ogg")
	AudioManager.instance.play_music("res://assets/audio/music/game_over.ogg", false, false)

func retry_from_checkpoint() -> void:
	# Recarregar cena atual
	if current_scene:
		var scene_path = current_scene.get_scene_file_path()
		if scene_path != "":
			change_scene(scene_path, "fade", 0.5)
		else:
			get_tree().reload_current_scene()

func return_to_main_menu() -> void:
	GameManager.instance.set_game_state(GameManager.instance.GameState.MAIN_MENU)
	change_scene("res://scenes/main_menu.tscn", "fade_black", 1.5)

## Utilitários
func get_current_scene_path() -> String:
	return current_scene.get_scene_file_path() if current_scene else ""

func get_previous_scene_path() -> String:
	return previous_scene_path

func is_transitioning() -> bool:
	return _is_transitioning

# Preload de cenas comuns para transições mais rápidas
func preload_common_scenes() -> void:
	var common_scenes = [
		"res://scenes/house/entrance.tscn",
		"res://scenes/house/living_room.tscn",
		"res://scenes/house/kitchen.tscn",
		"res://scenes/house/hallway.tscn",
		"res://scenes/house/bedroom.tscn",
		"res://scenes/house/bathroom.tscn",
		"res://scenes/house/basement.tscn",
		"res://scenes/house/attic.tscn"
	]
	for scene_path in common_scenes:
		ResourceLoader.load_threaded_request(scene_path)