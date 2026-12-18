extends Node

class_name SceneManager

static var instance: SceneManager

signal scene_changed(new_scene: String, previous_scene: String)
signal transition_started(transition_type: String)
signal transition_finished()

var current_scene: String = ""
var previous_scene: String = ""
var transition_type: String = "fade"
var transition_duration: float = 1.0

# Cache de cenas carregadas
var scene_cache: Dictionary = {}
var preload_scenes: Array[String] = [
	"res://scenes/main_menu.tscn",
	"res://scenes/house_main.tscn",
	"res://scenes/ending_escape.tscn",
	"res://scenes/ending_elias_secret.tscn",
	"res://scenes/ending_last_resident.tscn",
	"res://scenes/game_over.tscn"
]

func _ready() -> void:
	instance = self
	_preload_scenes()

func _preload_scenes() -> void:
	for path in preload_scenes:
		if ResourceLoader.exists(path):
			var scene = ResourceLoader.load(path)
			if scene:
				scene_cache[path] = scene

func change_scene(scene_path: String, transition: String = "fade", duration: float = 1.0) -> void:
	if not ResourceLoader.exists(scene_path):
		push_error("Cena não encontrada: ", scene_path)
		return

	previous_scene = current_scene
	current_scene = scene_path
	transition_type = transition
	transition_duration = duration

	transition_started.emit(transition)

	# Executar transição
	Callable(self, "_perform_transition").bind(scene_path).call_deferred()

func _perform_transition(scene_path: String) -> void:
	var transition_scene = _create_transition_scene(transition_type)
	if transition_scene:
		get_tree().root.add_child(transition_scene)
		transition_scene.play_transition(Callable(self, "_on_transition_midpoint").bind(scene_path))
	else:
		_on_transition_midpoint(scene_path)

func _create_transition_scene(type: String) -> Node:
	match type:
		"fade":
			var canvas = ColorRect.new()
			canvas.color = Color(0, 0, 0, 0)
			canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
			canvas.name = "FadeTransition"

			var tween = canvas.create_tween()
			tween.tween_property(canvas, "color:a", 1.0, transition_duration / 2)
			tween.tween_callback(Callable(self, "_on_transition_midpoint").bind(current_scene))
			tween.tween_property(canvas, "color:a", 0.0, transition_duration / 2)
			tween.tween_callback(canvas.queue_free.bind())
			tween.finished.connect(transition_finished.emit)

			return canvas
		"crossfade":
			# Implementar crossfade se necessário
			return null
		"instant":
			return null
		_:
			return null

func _on_transition_midpoint(scene_path: String) -> void:
	var scene = _get_cached_scene(scene_path)
	if not scene:
		push_error("Falha ao carregar cena: ", scene_path)
		return

	# Remover cena anterior
	if get_tree().current_scene:
		get_tree().current_scene.queue_free()

	# Instanciar nova cena
	var instance = scene.instantiate()
	get_tree().current_scene = instance
	get_tree().root.add_child(instance)

	# Notificar GameManager se necessário
	if GameManager.instance:
		GameManager.instance.set_game_state(GameManager.GameState.PLAYING)

	scene_changed.emit(scene_path, previous_scene)

func _get_cached_scene(path: String) -> PackedScene:
	if scene_cache.has(path):
		return scene_cache[path]

	var scene = ResourceLoader.load(path)
	if scene:
		scene_cache[path] = scene
	return scene

func reload_current_scene() -> void:
	if current_scene != "":
		change_scene(current_scene, "fade", 0.5)

func go_to_main_menu() -> void:
	change_scene("res://scenes/main_menu.tscn", "fade", 1.5)

func go_to_house() -> void:
	change_scene("res://scenes/house_main.tscn", "fade", 1.0)

func go_to_ending(ending_type: int) -> void:
	match ending_type:
		1: change_scene("res://scenes/ending_escape.tscn", "fade", 2.0)
		2: change_scene("res://scenes/ending_elias_secret.tscn", "fade", 2.0)
		3: change_scene("res://scenes/ending_last_resident.tscn", "fade", 2.0)
		_: change_scene("res://scenes/ending_escape.tscn", "fade", 2.0)

func go_to_game_over() -> void:
	change_scene("res://scenes/game_over.tscn", "fade", 1.0)

func get_current_scene_path() -> String:
	return current_scene

func get_previous_scene_path() -> String:
	return previous_scene

func preload_scene(path: String) -> void:
	if not scene_cache.has(path) and ResourceLoader.exists(path):
		var scene = ResourceLoader.load(path)
		if scene:
			scene_cache[path] = scene

func clear_cache() -> void:
	scene_cache.clear()
	_preload_scenes()
