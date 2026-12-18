extends Control

@onready var background: ColorRect = %Background
@onready var vignette: ColorRect = %Vignette
@onready var credits_text: RichTextLabel = %CreditsText
@onready var scroll_container: ScrollContainer = %ScrollContainer
@onready var skip_button: Button = %SkipButton
@onready var music_player: AudioStreamPlayer = %MusicPlayer

var scroll_speed: float = 50.0
var auto_scroll: bool = true
var credits_finished: bool = false

func _ready() -> void:
	_setup_credits_text()
	_setup_signals()
	_start_credits()

func _setup_signals() -> void:
	skip_button.pressed.connect(_skip_credits)
	scroll_container.gui_input.connect(_on_gui_input)

func _setup_credits_text() -> void:
	var credits = """
[center][rainbow font_size=48]A CASA DO ÚLTIMO MORADOR[/rainbow][/center]

[center][font_size=24]Um jogo de terror psicológico isométrico[/font_size][/center]

[br]

[center][color=#aaaaaa]━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━[/color][/center]

[br]

[center][font_size=32][color=#ffaaaa]DESENVOLVIMENTO[/color][/font_size][/center]

[br]

[center]Game Design & Programação[/center]
[center][bb]Claude Opus 5.5[/bb][/center]

[center]Narrativa & Lore[/center]
[center][bb]Claude Opus 5.5[/bb][/center]

[center]Arte Conceitual & Direção Visual[/center]
[center][bb]Claude Opus 5.5[/bb][/center]

[center]Gameplay Systems & Architecture[/center]
[center][bb]Claude Opus 5.5[/bb][/center]

[br]

[center][color=#aaaaaa]━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━[/color][/center]

[br]

[center][font_size=32][color=#aaaaff]ELENCO DE VOZES[/font_size][/center]

[br]

[center]Daniel (Protagonista)[/center]
[center][i]O último morador...[/i][/center]

[center]Elias Vieira[/center]
[center][i]O guardião da casa[/i][/center]

[center]Maria Vieira[/center]
[center][i]A memória eterna[/i][/center]

[center]A Entidade / Mnemosyne[/center]
[center][i]A que lembra[/i][/center]

[br]

[center][color=#aaaaaa]━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━[/color][/center]

[br]

[center][font_size=32][color=#aaffaa]SISTEMAS DO JOGO[/font_size][/center]

[br]

[center]• Sistema de Sanidade Dinâmico[/center]
[center]• IA da Entidade com 7 Estados[/center]
[center]• Streaming Dinâmico de Salas[/center]
[center]• Inventário com Inspeção 3D[/center]
[center]• Sistema de Documentos BBCode[/center]
[center]• 3 Finais com Condições Únicas[/center]
[center]• Controles Touch + Virtual Joystick[/center]
[center]• Save/Load com 3 Slots[/center]

[br]

[center][color=#aaaaaa]━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━[/color][/center]

[br]

[center][font_size=32][color=#ffffaa]LORE - PERSONAGENS[/font_size][/center]

[br]

[center][bb]DANIEL[/bb][/center]
[center]Idade: 34 anos[/center]
[center]Ocupação: Investigador freelancer / Jornalista[/center]
[center]Motivação: Investigar o desaparecimento de Elias Vieira[/center]
[center]Trauma: Culpa por acidente de carro que matou sua noiva[/center]

[br]

[center][bb]ELIAS VIEIRA[/bb][/center]
[center]Idade: 68 anos (aparência)[/center]
[center]Ocupação: Ex-professor de linguística / Pesquisador oculto[/center]
[center]Objetivo: Manter Mnemosyne presa; reencontrar Maria[/center]
[center]Destino: Varia conforme o final[/center]

[br]

[center][bb]MARIA VIEIRA[/bb][/center]
[center]Idade: 65 anos (no momento da "morte")[/center]
[center]Esposa de Elias há 42 anos[/center]
[center]Escolheu ficar com Mnemosyne para não deixar Elias sozinho[/center]
[center]Sua essência sustenta a entidade[/center]

[br]

[center][bb]MNEMESYNE (O OBSERVADOR)[/bb][/center]
[center]Entidade memética antiga[/center]
[center]Alimenta-se de memórias e identidade[/center]
[center]Nome verdadeiro = poder de banimento[/center]
[center]"Eu sou a memória que não morre"[/center]

[br]

[center][color=#aaaaaa]━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━[/color][/center]

[br]

[center][font_size=32][color=#ffaaaa]FINAIS DISPONÍVEIS[/font_size][/center]

[br]

[center][color=#66ff66]▶ FINAL 1: A FUGA[/color][/center]
[center]Use a Chave Mestra na porta principal[/center]
[center]Daniel escapa fisicamente... mas a entidade o segue[/center]

[br]

[center][color=#66aaff]▶ FINAL 2: O SEGREDO DE ELIAS[/color][/center]
[center]Requer: 6 documentos + Pingente de Elias[/center]
[center]Diga o nome verdadeiro: MNEMOSYNE[/center]
[center]Elias descansa; Maria se vai; a casa silencia[/center]

[br]

[center][color=#ff6666]▶ FINAL 3: O ÚLTIMO MORADOR[/color][/center]
[center]Sente na cadeira de Elias; aceite o fardo[/center]
[center]Daniel torna-se a nova âncora da casa[/center]
[center]O ciclo continua...[/center]

[br]

[center][color=#aaaaaa]━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━[/color][/center]

[br]

[center][font_size=32][color=#aaaaff]AGRADECIMENTOS ESPECIAIS[/font_size][/center]

[br]

[center]Godot Engine 4.3 - Engine livre e open source[/center]
[center]Box64 - Permitindo rodar x86_64 no ARM64[/center]
[center]Comunidade Godot Brasil - Suporte e inspiração[/center]
[center]Anthropic - Claude Opus 5.5[/center]

[br]

[center][color=#aaaaaa]━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━[/color][/center]

[br]

[center][font_size=28][rainbow]OBRIGADO POR JOGAR[/rainbow][/font_size][/center]

[br]
[br]

[center][font_size=20][i]\"A casa não esquece.[/i][/center]
[center][i]A casa não perdoa.[/i][/center]
[center][i]A casa apenas... espera.\"[/i][/center]

[br]
[br]
[br]
[br]

[center][font_size=16][color=#666666]A Casa do Último Morador © 2026[/color][/font_size][/center]
[center][font_size=16][color=#666666]Desenvolvido com Godot 4.3[/color][/font_size][/center]
[center][font_size=16][color=#666666]Para Android (APK) e Desktop[/color][/font_size][/center]
"""

	credits_text.text = credits
	credits_text.visible_characters = credits.length()

func _start_credits() -> void:
	AudioManager.stop_music(1.0)
	AudioManager.play_music("credits", 2.0)

	# Scroll automático
	var tween = create_tween()
	tween.set_loops()
	tween.tween_method(_scroll_credits.bind(), 0.0, 1000.0, 40.0)

	# Vignette animation
	if vignette.material:
		var vtween = vignette.create_tween()
		vtween.set_loops()
		vtween.tween_method(callable(self, "_update_vignette_time").bind(vignette), 0.0, 100.0, 50.0)

func _scroll_credits(value: float) -> void:
	if auto_scroll and not credits_finished:
		scroll_container.scroll_vertical = value
		if value >= 950.0:
			credits_finished = true
			_return_to_menu()

func _update_vignette_time(material: ShaderMaterial, value: float) -> void:
	if material:
		material.set_shader_parameter("time", value)

func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_WHEEL_UP:
		auto_scroll = false
		scroll_container.scroll_vertical -= 30
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		auto_scroll = false
		scroll_container.scroll_vertical += 30
	elif event is InputEventKey and event.pressed and event.keycode == KEY_DOWN:
		auto_scroll = false
		scroll_container.scroll_vertical += 50
	elif event is InputEventKey and event.pressed and event.keycode == KEY_UP:
		auto_scroll = false
		scroll_container.scroll_vertical -= 50

func _skip_credits() -> void:
	_return_to_menu()

func _return_to_menu() -> void:
	AudioManager.stop_music(1.0)
	SceneManager.change_scene("res://scenes/main_menu.tscn", "fade", 1.5)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_return_to_menu()