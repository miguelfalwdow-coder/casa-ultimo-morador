extends Control

@onready var background: ColorRect = %Background
@onready var vignette: ColorRect = %Vignette
@onready var title: Label = %CenterContainer/Panel/Content/Title
@onready var doc_type: Label = %CenterContainer/Panel/Content/DocumentType
@onready var text_container: ScrollContainer = %CenterContainer/Panel/Content/TextContainer
@onready var narrative_text: RichTextLabel = %CenterContainer/Panel/Content/TextContainer/NarrativeText
@onready var page_info: Label = %CenterContainer/Panel/Content/PageInfo
@onready var prev_btn: Button = %CenterContainer/Panel/Content/Buttons/PrevPageBtn
@onready var close_btn: Button = %CenterContainer/Panel/Content/Buttons/CloseBtn
@onready var next_btn: Button = %CenterContainer/Panel/Content/Buttons/NextPageBtn

var current_doc_id: String = ""
var current_doc_data: Dictionary = {}
var pages: Array[String] = []
var current_page: int = 0

func _ready() -> void:
	_setup_signals()
	visible = false

func _setup_signals() -> void:
	close_btn.pressed.connect(_on_close_pressed)
	prev_btn.pressed.connect(_on_prev_page)
	next_btn.pressed.connect(_on_next_page)

	if vignette.material:
		var tween = vignette.create_tween()
		tween.set_loops()
		tween.tween_method(callable(self, "_update_vignette").bind(vignette), 0.0, 100.0, 50.0)

func _update_vignette(material: ShaderMaterial, value: float) -> void:
	if material:
		material.set_shader_parameter("time", value)

func show_document(doc_id: String) -> void:
	current_doc_id = doc_id
	current_doc_data = NarrativeManager.get_document_data(doc_id)

	if current_doc_data.empty():
		return

	visible = true
	_populate_document()

func _populate_document() -> void:
	title.text = current_doc_data.get("title", "Documento")
	doc_type.text = current_doc_data.get("type", "Desconhecido")

	# Processar texto com quebras de página
	var full_text = current_doc_data.get("content", "")
	pages = _split_into_pages(full_text)
	current_page = 0

	_show_current_page()
	_start_animation()

func _split_into_pages(text: String) -> Array[String]:
	# Dividir por marcador de página [page] ou a cada ~2000 caracteres
	var result = text.split("[page]")
	if result.size() == 1:
		# Se não tem marcadores, dividir por tamanho
		var chars_per_page = 2000
		result = []
		for i in range(0, text.length(), chars_per_page):
			result.append(text.substr(i, chars_per_page))
	return result

func _show_current_page() -> void:
	if pages.empty():
		narrative_text.text = ""
		page_info.text = "Página 1/1"
		prev_btn.disabled = true
		next_btn.disabled = true
		return

	narrative_text.text = pages[current_page]
	page_info.text = "Página %d/%d" % [current_page + 1, pages.size()]

	prev_btn.disabled = current_page == 0
	next_btn.disabled = current_page >= pages.size() - 1

	# Scroll para o topo
	text_container.scroll_vertical = 0

	# Animação de digitação
	narrative_text.visible_characters = 0
	var tween = narrative_text.create_tween()
	tween.tween_property(narrative_text, "visible_characters", pages[current_page].length(), 1.0)

func _start_animation() -> void:
	modulate = Color(1, 1, 1, 0)
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	var panel = %CenterContainer/Panel
	panel.scale = Vector2(0.95, 0.95)
	var panel_tween = panel.create_tween()
	panel_tween.tween_property(panel, "scale", Vector2(1.0, 1.0), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	AudioManager.play_sfx("document_open", 0.7)

	# Marcar como lido
	NarrativeManager.mark_document_read(current_doc_id)

func _on_close_pressed() -> void:
	AudioManager.play_sfx("ui_click", 0.8)
	hide_document()

func _on_prev_page() -> void:
	if current_page > 0:
		AudioManager.play_sfx("ui_page_turn", 0.5)
		current_page -= 1
		_show_current_page()

func _on_next_page() -> void:
	if current_page < pages.size() - 1:
		AudioManager.play_sfx("ui_page_turn", 0.5)
		current_page += 1
		_show_current_page()

func hide_document() -> void:
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(_on_hide_finished.bind())

func _on_hide_finished() -> void:
	visible = false
	current_doc_id = ""
	current_doc_data = {}
	pages = []
	current_page = 0

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE:
			_on_close_pressed()
		elif event.keycode == KEY_LEFT:
			_on_prev_page()
		elif event.keycode == KEY_RIGHT:
			_on_next_page()