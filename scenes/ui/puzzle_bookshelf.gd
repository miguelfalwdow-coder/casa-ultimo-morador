extends Control

@onready var background: ColorRect = %Background
@onready var vignette: ColorRect = %Vignette
@onready var shelf_left: VBoxContainer = %CenterContainer/Panel/Content/BookshelfContainer/ShelfLeft
@onready var shelf_right: VBoxContainer = %CenterContainer/Panel/Content/BookshelfContainer/ShelfRight
@onready var clue_display: RichTextLabel = %CenterContainer/Panel/Content/ClueDisplay
@onready var reset_btn: Button = %CenterContainer/Panel/Content/Buttons/ResetBtn
@onready var close_btn: Button = %CenterContainer/Panel/Content/Buttons/CloseBtn

var books: Array[Dictionary] = []
var pulled_books: Array[int] = []
var correct_sequence: Array[int] = [2, 5, 1, 4, 3]  # Índices dos livros (0-based)
var puzzle_solved: bool = false
var puzzle_id: String = ""

func _ready() -> void:
	_setup_signals()
	visible = false

func _setup_signals() -> void:
	reset_btn.pressed.connect(_on_reset_pressed)
	close_btn.pressed.connect(_on_close_pressed)

	if vignette.material:
		var tween = vignette.create_tween()
		tween.set_loops()
		tween.tween_method(callable(self, "_update_vignette").bind(vignette), 0.0, 100.0, 50.0)

func _update_vignette(material: ShaderMaterial, value: float) -> void:
	if material:
		material.set_shader_parameter("time", value)

func setup_puzzle(puzzle_id_param: String, book_data: Array[Dictionary], sequence: Array[int] = null) -> void:
	puzzle_id = puzzle_id_param
	books = book_data
	correct_sequence = sequence if sequence else correct_sequence
	pulled_books.clear()
	puzzle_solved = false

	_populate_shelves()
	_update_clue_display()
	visible = true
	_animate_in()

func _populate_shelves() -> void:
	# Limpar prateleiras
	for child in shelf_left.get_children():
		child.queue_free()
	for child in shelf_right.get_children():
		child.queue_free()

	# Distribuir livros entre as duas prateleiras
	for i in range(books.size()):
		var book = books[i]
		var book_btn = _create_book_button(i, book)
		if i < books.size() / 2:
			shelf_left.add_child(book_btn)
		else:
			shelf_right.add_child(book_btn)

func _create_book_button(index: int, book: Dictionary) -> Button:
	var btn = Button.new()
	btn.text = book.get("title", "Livro %d" % (index + 1))
	btn.tooltip_text = book.get("description", "")
	btn.focus_mode = 2
	btn.size = Vector2(340, 50)
	btn.custom_styles.normal = _get_book_style(false)
	btn.custom_styles.hover = _get_book_style(true)
	btn.custom_styles.pressed = _get_book_style(true, true)
	btn.pressed.connect(_on_book_pressed.bind(index))

	# Cor baseada no tipo
	var book_type = book.get("type", "normal")
	match book_type:
		"clue":
			btn.custom_styles.normal.border_color = Color(0.5, 0.8, 0.5, 0.7)
		"trap":
			btn.custom_styles.normal.border_color = Color(0.8, 0.4, 0.4, 0.7)
		_:
			btn.custom_styles.normal.border_color = Color(0.4, 0.3, 0.5, 0.7)

	return btn

func _get_book_style(hover: bool, pressed: bool = false) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	style.border_width_bottom = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_left = 2

	if pressed:
		style.bg_color = Color(0.2, 0.1, 0.2, 1)
		style.border_color = Color(0.6, 0.4, 0.7, 1)
	elif hover:
		style.bg_color = Color(0.15, 0.08, 0.15, 0.95)
		style.border_color = Color(0.6, 0.4, 0.7, 0.9)
	else:
		style.bg_color = Color(0.1, 0.05, 0.1, 0.9)
		style.border_color = Color(0.4, 0.3, 0.5, 0.7)

	return style

func _animate_in() -> void:
	modulate = Color(1, 1, 1, 0)
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	var panel = %CenterContainer/Panel
	panel.scale = Vector2(0.95, 0.95)
	var panel_tween = panel.create_tween()
	panel_tween.tween_property(panel, "scale", Vector2(1.0, 1.0), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	AudioManager.play_sfx("puzzle_open", 0.6)

func _on_book_pressed(index: int) -> void:
	if puzzle_solved:
		return

	AudioManager.play_sfx("book_pull", 0.7)

	if index in pulled_books:
		# Já puxado, empurrar de volta
		pulled_books.erase(index)
		_update_book_visual(index, false)
	else:
		# Puxar livro
		pulled_books.append(index)
		_update_book_visual(index, true)

	_check_sequence()

func _update_book_visual(index: int, pulled: bool) -> void:
	# Encontrar o botão correspondente
	var target_shelf = shelf_left if index < books.size() / 2 else shelf_right
	var local_index = index if index < books.size() / 2 else index - books.size() / 2

	if local_index < target_shelf.get_child_count():
		var btn = target_shelf.get_child(local_index)
		if btn is Button:
			if pulled:
				btn.custom_styles.normal = _get_book_style(false, true)
				btn.custom_styles.hover = _get_book_style(false, true)
			else:
				btn.custom_styles.normal = _get_book_style(false)
				btn.custom_styles.hover = _get_book_style(true)

func _check_sequence() -> void:
	# Verificar se a sequência atual corresponde à correta (ordem importa)
	if pulled_books.size() == correct_sequence.size():
		var match = true
		for i in range(correct_sequence.size()):
			if pulled_books[i] != correct_sequence[i]:
				match = false
				break

		if match:
			_solve_puzzle()

func _solve_puzzle() -> void:
	puzzle_solved = true
	AudioManager.play_sfx("puzzle_solve", 1.0)

	# Efeito visual
	var panel = %CenterContainer/Panel
	var tween = panel.create_tween()
	tween.tween_property(panel, "modulate", Color(0.3, 1, 0.3, 1), 0.2)
	tween.tween_property(panel, "modulate", Color(1, 1, 1, 1), 0.2)
	tween.set_loops(3)

	clue_display.text = "[center][color=#66ff66][bb]PUZZLE RESOLVIDO![/bb][/color][/center]\n[center]Um compartimento secreto se abre...[/center]"
	clue_display.visible = true

	# Dar recompensa
	if puzzle_id != "":
		PuzzleManager.solve_puzzle(puzzle_id)

	# Fechar após delay
	var close_tween = create_tween()
	close_tween.set_delay(3.0)
	close_tween.tween_callback(_on_close_pressed.bind())

func _update_clue_display() -> void:
	# Mostrar pista se o jogador tiver o documento relevante
	if GameManager.has_read_document("bookshelf_clue"):
		clue_display.text = "[center][color=#aaaaff]Pista encontrada no diário:[/color][/center]\n[center][i]\"A ordem está nas cores: vermelho, azul, verde, amarelo, roxo...\"[/i][/center]"
		clue_display.visible = true
	else:
		clue_display.visible = false

func _on_reset_pressed() -> void:
	AudioManager.play_sfx("ui_click", 0.8)
	pulled_books.clear()
	for i in range(books.size()):
		_update_book_visual(i, false)
	clue_display.visible = false

func _on_close_pressed() -> void:
	AudioManager.play_sfx("ui_click", 0.8)
	hide_puzzle()

func hide_puzzle() -> void:
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(_on_hide_finished.bind())

func _on_hide_finished() -> void:
	visible = false

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_on_close_pressed()