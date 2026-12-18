extends Control

@onready var background: ColorRect = %Background
@onready var vignette: ColorRect = %Vignette
@onready var item_name: Label = %CenterContainer/Panel/Content/ItemName
@onready var model_view: SubViewportContainer = %CenterContainer/Panel/Content/ItemContainer/ModelView
@onready var item_scene_3d: Node3D = %CenterContainer/Panel/Content/ItemContainer/ModelView/SubViewport/ItemScene3D
@onready var rotator: Node3D = %CenterContainer/Panel/Content/ItemContainer/ModelView/SubViewport/ItemScene3D/Camera3D/SPRING_ARM/ItemModel/ROTATOR
@onready var description: RichTextLabel = %CenterContainer/Panel/Content/ItemContainer/DescriptionPanel/Description
@onready var lore: RichTextLabel = %CenterContainer/Panel/Content/ItemContainer/DescriptionPanel/Lore
@onready var clue: RichTextLabel = %CenterContainer/Panel/Content/ItemContainer/DescriptionPanel/Clue
@onready var use_hint: Label = %CenterContainer/Panel/Content/ItemContainer/DescriptionPanel/UseHint
@onready var close_btn: Button = %CenterContainer/Panel/Content/CloseBtn
@onready var use_btn: Button = %CenterContainer/Panel/Content/UseBtn
@onready var combine_btn: Button = %CenterContainer/Panel/Content/CombineBtn

var current_item_id: String = ""
var current_item_data: Dictionary = {}
var rotation_speed: float = 0.5
var auto_rotate: bool = true

func _ready() -> void:
	_setup_signals()
	_setup_3d_view()
	visible = false

func _setup_signals() -> void:
	close_btn.pressed.connect(_on_close_pressed)
	use_btn.pressed.connect(_on_use_pressed)
	combine_btn.pressed.connect(_on_combine_pressed)

	if vignette.material:
		var tween = vignette.create_tween()
		tween.set_loops()
		tween.tween_method(callable(self, "_update_vignette").bind(vignette), 0.0, 100.0, 50.0)

func _setup_3d_view() -> void:
	# Configurar viewport para renderizar 3D
	var viewport = model_view.get_node("SubViewport")
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.size = Vector2i(300, 300)

	# Configurar câmera
	var camera = item_scene_3d.get_node("Camera3D")
	camera.position = Vector3(0, 0, 2.5)
	camera.look_at(Vector3(0, 0, 0))

	# Luz
	var light = item_scene_3d.get_node("DirectionalLight3D")
	light.light_energy = 2.0
	light.light_color = Color(1, 0.95, 0.9)

	# Environment
	var env = item_scene_3d.get_node("WorldEnvironment")
	env.environment.background_mode = WorldEnvironment.BG_CANVAS
	env.environment.background_color = Color(0.05, 0.02, 0.05, 0)

func _update_vignette(material: ShaderMaterial, value: float) -> void:
	if material:
		material.set_shader_parameter("time", value)

func show_item(item_id: String) -> void:
	current_item_id = item_id
	current_item_data = InventoryManager.get_item_data(item_id)

	if current_item_data.empty():
		return

	visible = true
	_populate_ui()
	_start_animation()

func _populate_ui() -> void:
	item_name.text = current_item_data.get("display_name", current_item_id)

	description.text = current_item_data.get("description", "")
	description.visible = not description.text.is_empty()

	var lore_text = current_item_data.get("lore", "")
	lore.text = lore_text
	lore.visible = not lore_text.is_empty()

	var clue_text = current_item_data.get("clue", "")
	clue.text = clue_text
	clue.visible = not clue_text.is_empty()

	# Mostrar botão de usar se o item for usável
	var usable = current_item_data.get("usable", false)
	use_btn.visible = usable
	use_hint.visible = usable

	# Mostrar botão combinar se o item puder ser combinado
	var combinable = current_item_data.get("combinable", false)
	combine_btn.visible = combinable

	# Carregar modelo 3D se existir
	_load_3d_model()

func _load_3d_model() -> void:
	var model_path = current_item_data.get("model_3d", "")
	if model_path != "" and ResourceLoader.exists(model_path):
		var model_scene = load(model_path)
		if model_scene:
			# Limpar modelo anterior
			for child in rotator.get_children():
				child.queue_free()

			# Instanciar novo modelo
			var instance = model_scene.instantiate()
			rotator.add_child(instance)
	else:
		# Modelo padrão (cubo placeholder)
		_create_placeholder_model()

func _create_placeholder_model() -> void:
	for child in rotator.get_children():
		child.queue_free()

	var mesh_instance = MeshInstance3D.new()
	var box_mesh = BoxMesh.new()
	box_mesh.size = Vector3(0.8, 0.8, 0.8)
	mesh_instance.mesh = box_mesh

	var material = StandardMaterial3D.new()
	material.albedo_color = Color(0.4, 0.3, 0.5)
	material.roughness = 0.7
	material.metallic = 0.2
	mesh_instance.material_override = material

	rotator.add_child(mesh_instance)

func _start_animation() -> void:
	modulate = Color(1, 1, 1, 0)
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Animação do painel
	var panel = %CenterContainer/Panel
	panel.scale = Vector2(0.9, 0.9)
	var panel_tween = panel.create_tween()
	panel_tween.tween_property(panel, "scale", Vector2(1.0, 1.0), 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	AudioManager.play_sfx("item_inspect_open", 0.7)

	# Iniciar rotação automática
	auto_rotate = true

func _process(delta: float) -> void:
	if visible and auto_rotate and rotator:
		rotator.rotate_y(rotation_speed * delta)

func _on_close_pressed() -> void:
	AudioManager.play_sfx("ui_click", 0.8)
	hide_inspection()

func _on_use_pressed() -> void:
	AudioManager.play_sfx("ui_click", 0.8)
	InventoryManager.use_item(current_item_id)
	hide_inspection()

func _on_combine_pressed() -> void:
	AudioManager.play_sfx("ui_click", 0.8)
	UIManager.show_combine_menu(current_item_id)
	hide_inspection()

func hide_inspection() -> void:
	auto_rotate = false
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(_on_hide_finished.bind())

func _on_hide_finished() -> void:
	visible = false
	current_item_id = ""
	current_item_data = {}

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_on_close_pressed()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			# Clique direito = usar item
			if use_btn.visible:
				_on_use_pressed()
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			# Clique do meio = combinar
			if combine_btn.visible:
				_on_combine_pressed()