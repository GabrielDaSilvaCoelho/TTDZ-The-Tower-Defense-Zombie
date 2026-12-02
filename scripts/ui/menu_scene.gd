extends Control

const GAME_SCENE := "res://scenes/main.tscn"
const SETTINGS_PATH := "user://settings.cfg"

# Menu principal
@onready var main_center: CenterContainer = %MainCenter
@onready var play_button: Button = %PlayButton
@onready var how_to_button: Button = %HowToButton
@onready var settings_button: Button = %SettingsButton
@onready var credits_button: Button = %CreditsButton
@onready var quit_button: Button = %QuitButton

# Configurações
@onready var settings_center: CenterContainer = %SettingsCenter
@onready var music_slider: HSlider = %MusicSlider
@onready var game_music_slider: HSlider = %GameMusicSlider
@onready var sfx_slider: HSlider = %SFXSlider
@onready var settings_back_button: Button = %SettingsBackButton

# Como jogar
@onready var how_to_center: CenterContainer = %HowToCenter
@onready var how_to_label: Label = %HowToLabel
@onready var how_to_back_button: Button = %HowToBackButton

# Créditos
@onready var credits_center: CenterContainer = %CreditsCenter
@onready var credits_back_button: Button = %CreditsBackButton

# Evita duplo clique durante a saída do menu
var _leaving := false


func _ready() -> void:
	play_button.pressed.connect(_on_play_pressed)
	how_to_button.pressed.connect(_on_how_to_pressed)
	how_to_back_button.pressed.connect(_on_back_pressed)
	how_to_label.text = GameInstructions.TEXT
	settings_button.pressed.connect(_on_settings_pressed)
	credits_button.pressed.connect(_on_credits_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	settings_back_button.pressed.connect(_on_back_pressed)
	credits_back_button.pressed.connect(_on_back_pressed)

	load_settings()

	# Ajusta o volume na hora enquanto arrasta o slider
	music_slider.value_changed.connect(func(v: float) -> void: AudioManager.set_menu_music_volume(v / 100.0))
	game_music_slider.value_changed.connect(func(v: float) -> void: AudioManager.set_game_music_volume(v / 100.0))
	sfx_slider.value_changed.connect(func(v: float) -> void: AudioManager.set_sfx_volume(v / 100.0))
	# Ao soltar o slider de efeitos, toca um clique pra você ouvir o volume
	sfx_slider.drag_ended.connect(func(_changed: bool) -> void: AudioManager.play_entrar())

	_show_main_menu()
	AudioManager.play_music_menu()


func _unhandled_input(event: InputEvent) -> void:
	# ESC (ui_cancel) fecha configurações/créditos
	if event.is_action_pressed("ui_cancel") and not main_center.visible and not _leaving:
		_on_back_pressed()
		get_viewport().set_input_as_handled()


func _show_main_menu() -> void:
	# Salva ao sair da tela de configurações (não faz mal salvar a mais)
	if settings_center.visible:
		save_settings()
	settings_center.hide()
	credits_center.hide()
	how_to_center.hide()
	main_center.show()
	play_button.grab_focus()


func _on_play_pressed() -> void:
	if _leaving:
		return
	_leaving = true
	save_settings()
	AudioManager.play_entrar()
	AudioManager.stop_music(0.6)
	# O som e o fade vivem no AudioManager (autoload), então continuam após a troca de cena
	get_tree().change_scene_to_file(GAME_SCENE)


func _on_how_to_pressed() -> void:
	AudioManager.play_entrar()
	main_center.hide()
	how_to_center.show()
	how_to_back_button.grab_focus()


func _on_settings_pressed() -> void:
	AudioManager.play_entrar()
	main_center.hide()
	settings_center.show()
	music_slider.grab_focus()


func _on_credits_pressed() -> void:
	AudioManager.play_entrar()
	main_center.hide()
	credits_center.show()
	credits_back_button.grab_focus()


func _on_back_pressed() -> void:
	AudioManager.play_sair()
	_show_main_menu()


func _on_quit_pressed() -> void:
	if _leaving:
		return
	_leaving = true
	save_settings()
	var sfx := AudioManager.play_sair()
	AudioManager.stop_music(0.3)
	# Espera o som terminar antes de fechar o jogo
	if sfx:
		await sfx.finished
	get_tree().quit()


func load_settings() -> void:
	var config := ConfigFile.new()
	music_slider.value = AudioManager.DEFAULT_MENU_MUSIC_VOLUME * 100.0
	game_music_slider.value = AudioManager.DEFAULT_GAME_MUSIC_VOLUME * 100.0
	if config.load(SETTINGS_PATH) == OK:
		music_slider.value = float(config.get_value("audio", "music_volume", AudioManager.DEFAULT_MENU_MUSIC_VOLUME)) * 100.0
		game_music_slider.value = float(config.get_value("audio", "game_music_volume", AudioManager.DEFAULT_GAME_MUSIC_VOLUME)) * 100.0
		sfx_slider.value = float(config.get_value("audio", "sfx_volume", 0.75)) * 100.0


func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "music_volume", music_slider.value / 100.0)
	config.set_value("audio", "game_music_volume", game_music_slider.value / 100.0)
	config.set_value("audio", "sfx_volume", sfx_slider.value / 100.0)
	config.save(SETTINGS_PATH)
