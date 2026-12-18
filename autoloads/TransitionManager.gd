extends Node

class_name TransitionManager

signal transition_started(transition_type: String)
signal transition_finished()
signal transition_progress(progress: float)

var current_transition: String = ""
var transition_duration: float = 1.0
var transition_color: Color = Color(0, 0, 0, 1)
var is_transitioning: bool = false

# Tipos de transição
const TRANSITION_TYPES = ["fade", "crossfade", "iris", "slide", "pixelate", "dissolve", "static"]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func fade_out(duration: float = 1.0, color: Color = Color(0, 0, 0, 1), callback: Variant = null) -> void:
	_start_transition("fade_out", duration, color, callback)

func fade_in(duration: float = 1.0, color: Color = Color(0, 0, 0, 1), callback: Variant = null) -> void:
	_start_transition("fade_in", duration, color, callback)

func fade_to_scene(target_scene: String, duration: float = 1.0, color: Color = Color(0, 0, 0, 1)) -> void:
	_start_transition("fade_to_scene", duration, color, Callable(self, "_on_fade_midpoint").bind(target_scene))

func crossfade(duration: float = 1.5, callback: Variant = null) -> void:
	_start_transition("crossfade", duration, Color(0, 0, 0, 0), callback)

func iris_out(duration: float = 1.0, center: Vector2 = Vector2(640, 360), callback: Variant = null) -> void:
	_start_transition("iris_out", duration, Color(0, 0, 0, 1), callback)

func iris_in(duration: float = 1.0, center: Vector2 = Vector2(640, 360), callback: Variant = null) -> void:
	_start_transition("iris_in", duration, Color(0, 0, 0, 1), callback)

func slide_transition(direction: String = "left", duration: float = 0.8, callback: Variant = null) -> void:
	_start_transition("slide_%s" % direction, duration, Color(0, 0, 0, 1), callback)

func pixelate_transition(duration: float = 1.0, max_block_size: int = 64, callback: Variant = null) -> void:
	_start_transition("pixelate", duration, Color(0, 0, 0, 1), callback)

func dissolve_transition(duration: float = 1.5, noise_texture: Texture2D = null, callback: Variant = null) -> void:
	_start_transition("dissolve", duration, Color(0, 0, 0, 1), callback)

func static_transition(duration: float = 0.5, callback: Variant = null) -> void:
	_start_transition("static", duration, Color(0.1, 0.1, 0.1, 1), callback)

func _start_transition(type: String, duration: float, color: Color, callback: Variant) -> void:
	if is_transitioning:
		return

	current_transition = type
	transition_duration = duration
	transition_color = color
	is_transitioning = true

	transition_started.emit(type)

	var canvas = _create_transition_canvas(type, color)
	if canvas:
		get_tree().root.add_child(canvas)
		_play_transition_animation(canvas, type, duration, callback)
	else:
		if callback and callback is Callable:
			callback.call()
		_finish_transition()

func _create_transition_canvas(type: String, color: Color) -> Control:
	var canvas = ColorRect.new()
	canvas.color = Color(0, 0, 0, 0)
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.name = "TransitionCanvas"
	canvas.z_index = 1000

	# Adicionar shader material para transições complexas
	if type in ["iris_out", "iris_in", "pixelate", "dissolve", "static"]:
		var shader_material = _create_transition_shader(type)
		if shader_material:
			canvas.material = shader_material

	return canvas

func _create_transition_shader(type: String) -> ShaderMaterial:
	var shader_code = ""
	match type:
		"iris_out", "iris_in":
			shader_code = """
			shader_type canvas_item;
			uniform float progress : hint_range(0, 1);
			uniform vec2 center;
			uniform vec4 transition_color;

			void fragment() {
				vec2 uv = FRAGCOORD.xy / vec2(1280.0, 720.0);
				vec2 c = center / vec2(1280.0, 720.0);
				float dist = distance(uv, c);
				float radius = mix(1.5, 0.0, progress);
				float alpha = smoothstep(radius - 0.02, radius, dist);
				COLOR = mix(COLOR, transition_color, alpha);
			}
			"""
		"pixelate":
			shader_code = """
			shader_type canvas_item;
			uniform float progress : hint_range(0, 1);
			uniform int max_block_size;
			uniform vec4 transition_color;

			void fragment() {
				vec2 uv = FRAGCOORD.xy;
				float block = float(max_block_size) * progress;
				vec2 block_uv = floor(uv / block) * block / vec2(1280.0, 720.0);
				COLOR = texture(TEXTURE, block_uv);
				COLOR = mix(COLOR, transition_color, progress * 0.5);
			}
			"""
		"dissolve":
			shader_code = """
			shader_type canvas_item;
			uniform float progress : hint_range(0, 1);
			uniform sampler2D noise_texture;
			uniform vec4 transition_color;

			void fragment() {
				vec2 uv = FRAGCOORD.xy / vec2(1280.0, 720.0);
				float noise = texture(noise_texture, uv * 10.0).r;
				float threshold = progress;
				float alpha = step(noise, threshold);
				COLOR = mix(COLOR, transition_color, alpha);
			}
			"""
		"static":
			shader_code = """
			shader_type canvas_item;
			uniform float progress : hint_range(0, 1);
			uniform float time;

			void fragment() {
				vec2 uv = FRAGCOORD.xy / vec2(1280.0, 720.0);
				float static_noise = fract(sin(dot(uv.xy + time * 10.0, vec2(12.9898, 78.233))) * 43758.5453);
				COLOR = vec4(vec3(static_noise) * progress, progress);
			}
			"""

	if shader_code == "":
		return null

	var shader = Shader.new()
	shader.code = shader_code
	var material = ShaderMaterial.new()
	material.shader = shader

	# Definir uniforms padrão
	if type in ["iris_out", "iris_in"]:
		material.set_shader_parameter("center", Vector2(640, 360))
	if type == "pixelate":
		material.set_shader_parameter("max_block_size", 64)
	if type == "dissolve":
		# Carregar textura de ruído se disponível
		pass

	material.set_shader_parameter("transition_color", transition_color)
	material.set_shader_parameter("progress", 0.0)

	return material

func _play_transition_animation(canvas: Control, type: String, duration: float, callback: Variant) -> void:
	var tween = canvas.create_tween()
	tween.set_parallel(false)

	match type:
		"fade_out":
			tween.tween_property(canvas, "color:a", 1.0, duration)
		"fade_in":
			canvas.color = Color(0, 0, 0, 1)
			tween.tween_property(canvas, "color:a", 0.0, duration)
		"fade_to_scene":
			tween.tween_property(canvas, "color:a", 1.0, duration / 2)
			if callback and callback is Callable:
				tween.tween_callback(callback)
			tween.tween_property(canvas, "color:a", 0.0, duration / 2)
		"crossfade":
			# Requer duas cenas - implementação simplificada
			tween.tween_property(canvas, "color:a", 1.0, duration / 2)
			if callback and callback is Callable:
				tween.tween_callback(callback)
			tween.tween_property(canvas, "color:a", 0.0, duration / 2)
		"slide_left", "slide_right", "slide_up", "slide_down":
			var start_pos = Vector2.ZERO
			var end_pos = Vector2.ZERO
			match type:
				"slide_left":
					start_pos = Vector2(1280, 0)
					end_pos = Vector2(0, 0)
				"slide_right":
					start_pos = Vector2(-1280, 0)
					end_pos = Vector2(0, 0)
				"slide_up":
					start_pos = Vector2(0, 720)
					end_pos = Vector2(0, 0)
				"slide_down":
					start_pos = Vector2(0, -720)
					end_pos = Vector2(0, 0)
			canvas.position = start_pos
			tween.tween_property(canvas, "position", end_pos, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		"iris_out", "iris_in", "pixelate", "dissolve":
			if canvas.material:
				var progress_start = 0.0 if type.ends_with("_out") or type in ["pixelate", "dissolve"] else 1.0
				var progress_end = 1.0 if type.ends_with("_out") or type in ["pixelate", "dissolve"] else 0.0
				canvas.material.set_shader_parameter("progress", progress_start)
				tween.tween_method(Callable(self, "_set_shader_progress").bind(canvas), progress_start, progress_end, duration)
		"static":
			if canvas.material:
				canvas.material.set_shader_parameter("progress", 0.0)
				tween.tween_method(Callable(self, "_set_shader_progress").bind(canvas), 0.0, 1.0, duration)
				tween.tween_method(Callable(self, "_set_shader_time").bind(canvas), 0.0, 10.0, duration)

	tween.tween_callback(canvas.queue_free.bind())
	tween.finished.connect(_finish_transition.bind(callback))

func _set_shader_progress(canvas: Control, value: float) -> void:
	if canvas.material:
		canvas.material.set_shader_parameter("progress", value)

func _set_shader_time(canvas: Control, value: float) -> void:
	if canvas.material:
		canvas.material.set_shader_parameter("time", value)

func _on_fade_midpoint(target_scene: String) -> void:
	SceneManager.instance.change_scene(target_scene, "instant", 0.0)

func _finish_transition(callback: Variant = null) -> void:
	is_transitioning = false
	current_transition = ""
	transition_finished.emit()
	if callback and callback is Callable:
		callback.call()

func instant_scene_change(target_scene: String) -> void:
	SceneManager.instance.change_scene(target_scene, "instant", 0.0)

func get_transition_progress() -> float:
	# Retornar progresso da transição atual se houver
	return 0.0

func is_active() -> bool:
	return is_transitioning

func set_default_duration(duration: float) -> void:
	transition_duration = duration

func set_default_color(color: Color) -> void:
	transition_color = color
