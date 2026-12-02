extends Node
## Autoload "AudioManager": música e efeitos sonoros do jogo inteiro.
## Fica vivo entre cenas, então sons e músicas não são cortados na troca de cena.

const SETTINGS_PATH := "user://settings.cfg"
const MUSIC_BUS := &"Music"
const SFX_BUS := &"SFX"
const DEFAULT_MENU_MUSIC_VOLUME := 0.25   # baixinho por padrão
const DEFAULT_GAME_MUSIC_VOLUME := 0.2
const DEFAULT_SFX_VOLUME := 0.75

const MUSIC_MENU_PATH := "res://assets/audio/music/musica_menu.mp3"
const MUSIC_GAME_PATH := "res://assets/audio/music/musica_jogo.mp3"   # Man Down - Kevin MacLeod (CC BY 4.0)
const SFX_ENTRAR_PATH := "res://assets/audio/sfx/buttonclick_entrar.wav"
const SFX_SAIR_PATH := "res://assets/audio/sfx/buttonclick_sair.wav"

var _music_player: AudioStreamPlayer
var _attack_streams: Dictionary = {}
var _active_attack_sounds := 0
var _music_tween: Tween
var _menu_volume := DEFAULT_MENU_MUSIC_VOLUME
var _game_volume := DEFAULT_GAME_MUSIC_VOLUME
var _sfx_volume := DEFAULT_SFX_VOLUME
var _context := "menu"   # qual música está tocando: "menu" ou "game"


func _ready() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = MUSIC_BUS
	add_child(_music_player)
	_load_volumes()


# ---------- Música ----------

func play_music_menu() -> void:
	play_music(load(MUSIC_MENU_PATH), 1.0, "menu")


func play_music_game() -> void:
	play_music(load(MUSIC_GAME_PATH), 3.0, "game")


func play_music(stream: AudioStream, fade_in: float = 1.0, context: String = "menu") -> void:
	if stream == null:
		return
	# Já está tocando essa música: não reinicia
	if _music_player.playing and _music_player.stream == stream:
		return
	if stream is AudioStreamMP3:
		stream.loop = true
	if _music_tween:
		_music_tween.kill()
	_music_tween = create_tween()
	# Se já tem outra música tocando, ela some num fade-out curto antes da nova entrar
	if _music_player.playing:
		_music_tween.tween_property(_music_player, "volume_db", -40.0, 0.5)
	_music_tween.tween_callback(_start_stream.bind(stream, context))
	_music_tween.tween_property(_music_player, "volume_db", _target_db(context), fade_in)


func _start_stream(stream: AudioStream, context: String) -> void:
	_context = context
	_music_player.stream = stream
	_music_player.volume_db = -40.0
	_music_player.play()


func stop_music(fade_out: float = 0.6) -> void:
	if not _music_player.playing:
		return
	if _music_tween:
		_music_tween.kill()
	_music_tween = create_tween()
	_music_tween.tween_property(_music_player, "volume_db", -40.0, fade_out)
	_music_tween.tween_callback(_music_player.stop)


func _target_db(context: String) -> float:
	var linear := _menu_volume if context == "menu" else _game_volume
	return -80.0 if linear <= 0.001 else linear_to_db(linear)


# Volume vai direto no player: os sliders mexem em cada música separadamente.
func set_menu_music_volume(linear: float) -> void:
	_menu_volume = linear
	_apply_live_volume("menu")


func set_game_music_volume(linear: float) -> void:
	_game_volume = linear
	_apply_live_volume("game")


func _apply_live_volume(context: String) -> void:
	if _context == context and _music_player.playing:
		if _music_tween:
			_music_tween.kill()
		_music_player.volume_db = _target_db(context)


# ---------- Efeitos sonoros ----------

func play_sfx(stream: AudioStream, volume_db: float = 0.0, pitch_variation: float = 0.0) -> AudioStreamPlayer:
	if stream == null:
		return null
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	if pitch_variation > 0.0:
		player.pitch_scale = randf_range(1.0 - pitch_variation, 1.0 + pitch_variation)
	player.bus = SFX_BUS
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
	return player


func play_entrar() -> AudioStreamPlayer:
	return play_sfx(load(SFX_ENTRAR_PATH))


func play_sair() -> AudioStreamPlayer:
	return play_sfx(load(SFX_SAIR_PATH))

func play_hero_attack(kind: String) -> void:
	# Keep a busy wave from piling up dozens of overlapping effects.
	if _active_attack_sounds >= 12:
		return
	if not _attack_streams.has(kind):
		_attack_streams[kind] = load("res://assets/audio/attacks/%s.wav" % kind)
	var player := play_sfx(_attack_streams[kind], -9.0, 0.04)
	if player != null:
		_active_attack_sounds += 1
		player.finished.connect(func(): _active_attack_sounds -= 1)


# ---------- Volumes (valores de 0.0 a 1.0) ----------

func get_menu_music_volume() -> float:
	return _menu_volume


func get_game_music_volume() -> float:
	return _game_volume


func get_sfx_volume() -> float:
	return _sfx_volume


# Grava os três volumes no arquivo de configurações (usado pelo menu de pausa do jogo).
func save_volumes() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value("audio", "music_volume", _menu_volume)
	config.set_value("audio", "game_music_volume", _game_volume)
	config.set_value("audio", "sfx_volume", _sfx_volume)
	config.save(SETTINGS_PATH)


func set_sfx_volume(linear: float) -> void:
	_sfx_volume = linear
	_set_bus_volume(SFX_BUS, linear)


func _set_bus_volume(bus_name: StringName, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	AudioServer.set_bus_mute(idx, linear <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear, 0.0001)))


func _load_volumes() -> void:
	var config := ConfigFile.new()
	var sfx := DEFAULT_SFX_VOLUME
	if config.load(SETTINGS_PATH) == OK:
		_menu_volume = float(config.get_value("audio", "music_volume", DEFAULT_MENU_MUSIC_VOLUME))
		_game_volume = float(config.get_value("audio", "game_music_volume", DEFAULT_GAME_MUSIC_VOLUME))
		sfx = float(config.get_value("audio", "sfx_volume", DEFAULT_SFX_VOLUME))
	# O bus de música fica em 0 dB; o volume de cada música é aplicado no player
	var idx := AudioServer.get_bus_index(MUSIC_BUS)
	if idx != -1:
		AudioServer.set_bus_mute(idx, false)
		AudioServer.set_bus_volume_db(idx, 0.0)
	set_sfx_volume(sfx)
