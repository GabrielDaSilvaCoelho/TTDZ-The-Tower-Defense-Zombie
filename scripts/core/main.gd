extends Node2D

const MAP = preload("res://assets/environment/mapa.png")
const SLOTS = [Vector2(400,172), Vector2(345,340), Vector2(355,474), Vector2(665,485), Vector2(1080,680), Vector2(1020,555)]
const RECRUIT_POINTS = [Vector2(400,117), Vector2(345,285), Vector2(355,419), Vector2(665,425), SLOTS[4], SLOTS[5]]
var heroes: Array = []
var enemies: Array = []
var shots: Array = []
var corpses: Array = []
var zombie_textures: Dictionary = {}
var soldier_textures: Dictionary = {}
const SOLDIER_TYPES = [1, 2, 3, 1]
const SHOT_DURATION := 0.4
const CHARACTER_SCALE := 1.18
const ZOMBIE_MOVE_SPEED := 1.4
const HERO_ATTACK_SPEED := 1.15
# Frames 0–7 of Gangster 3 prepare the weapon; 8–11 contain the shot.
const SHOT_START = {"soldier_1":0, "soldier_2":0, "soldier_3":0, "gangster_1":0, "gangster_3":8}
const AIM_FRAME = {"soldier_1":0, "soldier_2":0, "soldier_3":0, "gangster_1":0, "gangster_3":5}
# Muzzle positions in the original square sprite cells, before foot anchoring.
const MUZZLES = {
	"soldier_1": [Vector2(77,92),Vector2(77,92),Vector2(77,92),Vector2(77,92)],
	"soldier_2": [Vector2(80,97),Vector2(80,97),Vector2(80,97),Vector2(80,97)],
	"soldier_3": [Vector2(81,77),Vector2(81,77),Vector2(81,77),Vector2(81,77)],
	"gangster_1": [Vector2(79,90),Vector2(79,90),Vector2(79,90),Vector2(79,90)],
	"gangster_3": [Vector2(99,76),Vector2(90,66),Vector2(90,66),Vector2(99,76)]
}
const FLASH_DELAY_FRAMES = {"soldier_1":1, "soldier_2":2, "soldier_3":2, "gangster_1":1, "gangster_3":0}
const MELEE_HEALTH := 120.0
const MELEE_HEALTH_PER_LEVEL := 40.0
const ENEMY_MELEE_DAMAGE := 12.0
const GUNNERS = ["soldier_1", "soldier_2", "soldier_3", "gangster_1", "gangster_3"]
const SPECIAL_RANGED = ["fire_wizard", "lightning_mage", "wanderer", "kitsune", "samurai_archer"]
const RANGED = GUNNERS + SPECIAL_RANGED
const CASTS = {
	"fire_wizard": {"start":4,"count":4,"aim":7,"release":1,"origin":Vector2(86,80),"cell":Vector2(64,64),"travel_frames":7,"impact_frames":5},
	"lightning_mage": {"start":2,"count":5,"aim":6,"release":0,"origin":Vector2(84,78),"cell":Vector2(64,64),"travel_frames":6,"impact_frames":4},
	"wanderer": {"start":11,"count":5,"aim":15,"release":1,"origin":Vector2(99,82),"cell":Vector2(64,128),"travel_frames":5,"impact_frames":4},
	"kitsune": {"start":3,"count":7,"aim":9,"release":0,"origin":Vector2(86,81),"cell":Vector2(64,64),"travel_frames":6,"impact_frames":5},
	"samurai_archer": {"start":6,"count":4,"aim":4,"release":0,"origin":Vector2(94,78),"cell":Vector2(64,64),"travel_frames":1,"impact_frames":0}
}
const MELEE = ["knight", "samurai", "brawler"]
const ZOMBIES = ["zombie_1", "zombie_2", "zombie_3", "zombie_4", "wild", "zombie_man", "zombie_woman"]
const BOSS_KIND := "shield_reaper"
const BEAST_KIND := "feral_beast"
const SERPENT_KIND := "serpent_queen"
const MINOTAUR_KIND := "minotaur"
const HERO_NAMES = ["Soldado 1", "Soldado 2", "Soldado 3", "Gangster 1", "Gangster 3", "Mago de Fogo", "Mago de Raios", "Mago Errante", "Kitsune", "Arqueiro Samurai", "Cavaleiro", "Samurai", "Lutador"]
var actor_textures: Dictionary = {}
var projectile_textures: Dictionary = {}
var actor_anchors: Dictionary = {}
var enemy_bar_heights: Dictionary = {}
var recruit_panel: PanelContainer
var recruit_choices: VBoxContainer
var selected_slot := -1
const LANE_MELEE_SLOTS = [4, 5]
const LANE_STARTS = [Vector2(1900,695), Vector2(1900,550)]
const LANE_ENDS = [Vector2(1040,680), Vector2(980,555)]
var spawn_rng := RandomNumberGenerator.new()
var boss_roster: Array[String] = []
var wave_lanes: Array[int] = []
# ---- Loja / economia (ajuste aqui) ----
const STARTING_MONEY := 55
const INCOME_AMOUNT := 1            # moedas ganhas por tick de renda
const INCOME_INTERVAL := 1.0        # segundos entre cada tick (1 moeda por segundo)
# ---- Tabela de personagens: custo, dano (x nível), alcance e vida (só corpo a corpo) ----
# Quanto mais forte o atirador, mais caro e MENOR o alcance (em pixels, a partir da posição dele).
# Referência: da posição 1 a rota de cima fica a ~730 px e a de baixo a ~850 px;
# da posição 4 as duas ficam a menos de 460 px.
# A melhoria custa 80% do preço (arredondado de 5 em 5).
const HERO_STATS = {
	"soldier_1":      {"cost": 50,  "damage": 10, "range": 1500},
	"soldier_2":      {"cost": 75,  "damage": 12, "range": 1350},
	"soldier_3":      {"cost": 100, "damage": 14, "range": 1200},
	"gangster_1":     {"cost": 130, "damage": 16, "range": 1050},
	"gangster_3":     {"cost": 160, "damage": 18, "range": 950},
	"fire_wizard":    {"cost": 195, "damage": 20, "range": 880},
	"lightning_mage": {"cost": 235, "damage": 22, "range": 830},
	"wanderer":       {"cost": 285, "damage": 24, "range": 790},
	"kitsune":        {"cost": 340, "damage": 27, "range": 760},
	"samurai_archer": {"cost": 400, "damage": 30, "range": 740},
	"brawler":        {"cost": 50,  "damage": 18, "hp": 120},
	"knight":         {"cost": 120, "damage": 22, "hp": 180},
	"samurai":        {"cost": 200, "damage": 28, "hp": 140}
}
const SELL_REFUND_RATIO := 0.7      # vender devolve 70% de tudo que foi gasto no defensor
const UPGRADE_COST_MULTIPLIER := 2
const WAVE_BONUS := 45
const DEFAULT_REWARD := 12
# ---- Ondas (ajuste aqui) ----
const WAVE_BASE_ZOMBIES := 3        # zumbis na onda 1
const WAVE_EXTRA_ZOMBIES := 2       # zumbis a mais a cada onda nova
const FIRST_SPAWN_DELAY := 2.0      # segundos até o primeiro zumbi da onda
const SPAWN_INTERVAL_BASE := 3.5    # segundos entre zumbis na onda 1
const SPAWN_INTERVAL_DROP := 0.15   # quanto o intervalo diminui por onda
const SPAWN_INTERVAL_MIN := 1.2     # menor intervalo possível
const ZOMBIE_HP_BASE := 36.3       # +10% sobre o valor anterior (33)
const ZOMBIE_HP_GROWTH := 1.22     # vida x1,22 a cada onda
const ZOMBIE_SPEED_BASE := 29.04    # velocidade de caminhada na onda 1 (+10% sobre 26,4)
const ZOMBIE_SPEED_GROWTH := 1.10   # velocidade x1,10 a cada onda
const ZOMBIE_SPEED_MAX := 96.8      # limite de velocidade
# ---- Boss (ajuste aqui) ----
const BOSS_EVERY_WAVES := 2         # um boss a cada 2 ondas (2, 4, 6...)
const BOSS_HP_MULT := 10.0          # vida = vida de um zumbi da onda x 10
const BOSS_SPEED_MULT := 0.55       # anda bem mais devagar
const BOSS_DAMAGE_MULT := 2.5       # dano em defensor e na base
const BOSS_SCALE := 1.7             # tamanho na tela
const BOSS_TINT := Color(1.0, 0.6, 0.55)
const BOSS_REWARD := 120
const REAPER_HP_MULT := 7.0
const REAPER_SPEED_MULT := 0.72
const REAPER_DAMAGE_MULT := 1.8
const REAPER_SCALE := 2.0
const BEAST_HP_MULT := 8.0
const BEAST_SPEED_MULT := 1.15
const BEAST_DAMAGE_MULT := 1.65
const BEAST_SCALE := 1.9
const SERPENT_HP_MULT := 7.5
const SERPENT_SPEED_MULT := 0.7
const SERPENT_DAMAGE_MULT := 1.6
const SERPENT_SCALE := 1.85
const MINOTAUR_HP_MULT := 12.0
const MINOTAUR_SPEED_MULT := 0.42
const MINOTAUR_DAMAGE_MULT := 3.5
const MINOTAUR_SCALE := 2.2
# ---- Zumbis tanque: aparecem aleatoriamente, piscam em branco, aguentam mais e são lentos ----
const TANK_CHANCE_BASE := 0.15      # chance de um zumbi comum nascer tanque (onda 1)
const TANK_CHANCE_PER_WAVE := 0.03  # aumenta a cada onda
const TANK_CHANCE_MAX := 0.40
const TANK_HP_MULT := 2.5
const TANK_SPEED_MULT := 0.6
const TANK_SCALE := 1.15
const TANK_REWARD_MULT := 2.0
const TANK_BLINK_HZ := 1.0          # pulsos de brilho por segundo (fade lento)
const TANK_FLASH_MAX := 0.5         # brilho máximo: 50% de branco
# ---- Ícones em cima dos zumbis (assets/ui/icons: 1 = tanque, 2 = rápido, 3 = boss; os outros ficam guardados) ----
const FAST_MIN_FACTOR := 1.08       # zumbi comum com sorteio de velocidade >= 1,08 ganha o ícone de rápido
const ICON_PX := 44
var icon_tank: Texture2D
var icon_fast: Texture2D
var icon_boss: Texture2D
var boss_pending := false
var white_textures: Dictionary = {}
const NEXT_WAVE_DELAY := 5.0        # segundos de contagem entre ondas
# Dinheiro que cada tipo de zumbi solta ao morrer.
const ZOMBIE_REWARDS = {"zombie_1": 10, "zombie_2": 10, "zombie_3": 12, "zombie_4": 12, "wild": 16, "zombie_man": 14, "zombie_woman": 14}
var money := STARTING_MONEY
var health := 100
var wave := 0
var monsters_killed := 0
var remaining := 0
var spawn_clock := 0.0
var active := false
var ended := false
var intro_layer: Control
var game_over_layer: Control
var tutorial_panel: PanelContainer
var tutorial_portrait: TextureRect
var tutorial_message: Label
var tutorial_step := -1
var status_label: Label
var wave_button: Button
var message: Label
var base_health_bar: Node2D
var wave_indicator: Node2D
var enemy_health_empty: ImageTexture
var enemy_health_fill: ImageTexture
var melee_health_textures: Array = []
var recruit_icon: AtlasTexture
var merchant

func _ready() -> void:
	var ambient_background := preload("res://scripts/environment/ambient_background.gd").new()
	ambient_background.name = "AmbientBackground"
	add_child(ambient_background)
	build_pause_menu()
	AudioManager.play_music_game()
	spawn_rng.randomize()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var recruit_art: Texture2D = load("res://assets/ui/recruit.png")
	recruit_icon = AtlasTexture.new()
	recruit_icon.atlas = recruit_art
	recruit_icon.region = recruit_art.get_image().get_used_rect()
	prepare_enemy_health_bar()
	melee_health_textures = prepare_actor_health_bar("res://assets/ui/melee_health.png", true)
	for animation in ["Walk", "Attack", "Dead"]:
		zombie_textures[animation] = load("res://assets/enemies/zombies/zombie_1/%s.png" % animation)
	for i in range(SLOTS.size()):
		heroes.append({"invested": 0, "level": 0, "cooldown": 0.0, "animation": "Idle", "anim_time": 0.0, "aimed": false, "hp": MELEE_HEALTH, "max_hp": MELEE_HEALTH, "upgrades": {"attack": 0, "health": 0, "resistance": 0, "range": 0, "fire_rate": 0}})
	for soldier in range(1, 4):
		soldier_textures[soldier] = {}
		for animation in ["Idle", "Shot"]:
			soldier_textures[soldier][animation] = load("res://assets/defenders/ranged/soldier_%d/%s.png" % [soldier, animation])
	for kind in RANGED + MELEE + ZOMBIES + [BOSS_KIND, BEAST_KIND, SERPENT_KIND, MINOTAUR_KIND]:
		if kind in SPECIAL_RANGED:
			projectile_textures[kind] = load("%s/Projectile.png" % actor_asset_folder(kind))
		actor_textures[kind] = {}
		var animations: Array = ["Idle", "Shot"] if kind in RANGED else ["Idle", "Attack_1", "Attack_2", "Attack_3"]
		if kind in ZOMBIES:
			animations = ["Walk", "Dead", "Attack"] if kind.begins_with("zombie_") and kind not in ["zombie_man", "zombie_woman"] else ["Walk", "Dead", "Attack_1", "Attack_2", "Attack_3"]
		elif kind == BOSS_KIND:
			animations = ["Idle", "Walk", "Run", "Run_attack", "Protect", "Hurt", "Dead", "Attack_1", "Attack_2", "Attack_3"]
		elif kind == BEAST_KIND:
			animations = ["Idle", "Walk", "Run", "Run_attack", "Jump", "Hurt", "Dead", "Attack_1", "Attack_2", "Attack_3"]
		elif kind == SERPENT_KIND:
			animations = ["Idle", "Idle_2", "Walk", "Run", "Special", "Hurt", "Dead", "Attack_1", "Attack_2", "Attack_3"]
		elif kind == MINOTAUR_KIND:
			animations = ["Idle", "Walk", "Attack", "Hurt", "Dead"]
		elif kind in MELEE:
			animations.append("Dead")
		for animation in animations:
			var asset_animation: String = "Shot" if kind == "gangster_3" and animation == "Idle" else animation
			actor_textures[kind][animation] = load("%s/%s.png" % [actor_asset_folder(kind), asset_animation])
		var reference: Texture2D = actor_textures[kind]["Walk" if kind in ZOMBIES else "Idle"]
		var pixels := reference.get_image()
		var cell := reference.get_height()
		var left := cell
		var right := 0
		var bottom := cell - 1
		while bottom > 0:
			var found := false
			for x in range(cell):
				if pixels.get_pixel(x,bottom).a > 0.1:
					found = true
			if found:
				break
			bottom -= 1
		for y in range(maxi(0,bottom-7),bottom+1):
			for x in range(cell):
				if pixels.get_pixel(x,y).a > 0.1:
					left = mini(left,x)
					right = maxi(right,x)
		# Keep one foot anchor across every animation, including attacks and death.
		actor_anchors[kind] = Vector2((left+right)/2.0,bottom+1)
		if kind in ZOMBIES or kind in [BOSS_KIND, BEAST_KIND, SERPENT_KIND, MINOTAUR_KIND]:
			var top := cell
			for animation in actor_textures[kind]:
				if animation == "Dead":
					continue
				var sheet: Texture2D = actor_textures[kind][animation]
				top = mini(top,sheet.get_image().get_used_rect().position.y)
			# Clear every walking/attack frame without making the bar bounce.
			enemy_bar_heights[kind] = (bottom+1-top) * 192.0/cell + 17.0
	for i in range(heroes.size()):
		heroes[i]["kind"] = RANGED[SOLDIER_TYPES[i]-1] if i < 4 else MELEE[i-4]
	var bar := ColorRect.new()
	bar.position = Vector2(0,846)
	bar.size = Vector2(1860,114)
	bar.color = Color("1c130b")
	add_child(bar)
	status_label = Label.new()
	status_label.position = Vector2(24,856)
	status_label.add_theme_font_size_override("font_size",26)
	add_child(status_label)
	message = Label.new()
	message.position = Vector2(24,902)
	message.add_theme_font_size_override("font_size",21)
	message.text = "Clique no mercador para recrutar e evoluir • escolha uma posição para colocar o defensor"
	add_child(message)
	wave_button = Button.new()
	wave_button.text = "Iniciar onda [Espaço]"
	wave_button.position = Vector2(1330,868)
	wave_button.size = Vector2(300,64)
	style_button(wave_button)
	wave_button.pressed.connect(play_click)
	wave_button.pressed.connect(start_wave)
	add_child(wave_button)
	var restart := Button.new()
	restart.text = "Reiniciar"
	restart.position = Vector2(1650,868)
	restart.size = Vector2(180,64)
	style_button(restart)
	restart.pressed.connect(play_click)
	restart.pressed.connect(func(): get_tree().reload_current_scene())
	add_child(restart)
	recruit_panel = PanelContainer.new()
	recruit_panel.position = Vector2(740,220)
	recruit_panel.custom_minimum_size = Vector2(380,0)
	recruit_panel.hide()
	add_child(recruit_panel)
	recruit_choices = VBoxContainer.new()
	recruit_panel.add_child(recruit_choices)
	base_health_bar = preload("res://scripts/ui/base_health_bar.gd").new()
	base_health_bar.position = Vector2(1215,45)
	add_child(base_health_bar)
	var base_title := Label.new()
	base_title.text = "VIDA DA BASE"
	base_title.position = Vector2(1215, 8)
	base_title.size = Vector2(610, 34)
	base_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	base_title.add_theme_font_size_override("font_size", 26)
	base_title.add_theme_color_override("font_color", Color("ffd35a"))
	base_title.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	base_title.add_theme_constant_override("outline_size", 8)
	add_child(base_title)
	wave_indicator = preload("res://scripts/ui/wave_indicator.gd").new()
	wave_indicator.position = Vector2(1645,675)
	add_child(wave_indicator)
	build_roster_bar()
	merchant = preload("res://scripts/ui/merchant.gd").new()
	merchant.game = self
	add_child(merchant)
	build_money_panel()
	build_overlays()
	load_enemy_icons()
	update_hud()
	build_game_flow_screens()

# Coluna de personagens no canto esquerdo: 6 caixinhas visíveis + setas para rolar.
# Clique numa caixinha para selecionar e depois numa posição vazia para recrutar.
const ROSTER_VISIBLE := 6
var roster_kinds: Array = []
var roster_offset := 0
var roster_boxes: Array = []
var roster_icons: Dictionary = {}
var roster_up: Button
var roster_down: Button
var selected_kind := ""

func build_roster_bar() -> void:
	roster_kinds = RANGED + MELEE
	var panel := PanelContainer.new()
	panel.position = Vector2(12, 150)
	panel.add_theme_stylebox_override("panel", make_box_style(Color(0.09, 0.06, 0.04, 0.88), Color("6b4a26"), 3, 8, 6))
	panel.hide()
	panel.gui_input.connect(on_roster_scroll)
	add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	panel.add_child(column)
	roster_up = make_arrow_button(-1, scroll_roster.bind(-1))
	column.add_child(roster_up)
	for n in range(ROSTER_VISIBLE):
		var box := make_roster_box()
		roster_boxes.append(box)
		column.add_child(box)
	roster_down = make_arrow_button(1, scroll_roster.bind(1))
	column.add_child(roster_down)
	refresh_roster()

func make_box_style(fill: Color, border: Color, border_width: int, radius: int, margin: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(margin)
	return style

# ================= Aviso na tela + hud de hover =================
const HOVER_DELAY := 0.35
const HERO_ATTACK_TYPE = {
	"soldier_1": "Arma de fogo", "soldier_2": "Arma de fogo", "soldier_3": "Arma de fogo",
	"gangster_1": "Arma de fogo", "gangster_3": "Arma de fogo",
	"fire_wizard": "Magia", "lightning_mage": "Magia", "wanderer": "Magia", "kitsune": "Magia",
	"samurai_archer": "Arco e flecha",
	"knight": "Corpo a corpo", "samurai": "Corpo a corpo", "brawler": "Corpo a corpo"
}
var warning_panel: PanelContainer
var warning_label: Label
var warning_tween: Tween
var hover_card: PanelContainer
var hover_title: Label
var hover_body: Label
var hover_key := ""
var hover_hero_slot := -1
var hover_time := 0.0
var hover_last_mouse := Vector2(-1, -1)
var next_wave_timer := -1.0
var countdown_label: Label

func build_overlays() -> void:
	warning_panel = PanelContainer.new()
	warning_panel.z_index = 200
	warning_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	warning_panel.add_theme_stylebox_override("panel", make_box_style(Color(0.33, 0.06, 0.04, 0.95), Color("ff6b5a"), 3, 8, 14))
	warning_label = Label.new()
	warning_label.add_theme_font_size_override("font_size", 26)
	warning_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	warning_panel.add_child(warning_label)
	warning_panel.hide()
	add_child(warning_panel)
	hover_card = PanelContainer.new()
	hover_card.z_index = 150
	hover_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hover_card.add_theme_stylebox_override("panel", make_box_style(Color(0.09, 0.06, 0.04, 0.96), Color("c9964a"), 3, 8, 10))
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 4)
	hover_card.add_child(box)
	hover_title = Label.new()
	hover_title.add_theme_font_size_override("font_size", 22)
	hover_title.add_theme_color_override("font_color", Color("ffd35a"))
	hover_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(hover_title)
	hover_body = Label.new()
	hover_body.add_theme_font_size_override("font_size", 17)
	hover_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(hover_body)
	hover_card.hide()
	add_child(hover_card)
	countdown_label = Label.new()
	countdown_label.z_index = 120
	countdown_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	countdown_label.add_theme_font_size_override("font_size", 44)
	countdown_label.add_theme_color_override("font_color", Color("ffd35a"))
	countdown_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	countdown_label.add_theme_constant_override("outline_size", 10)
	countdown_label.hide()
	add_child(countdown_label)

# Depois de cada onda: contagem de 5 s e a próxima onda começa sozinha
# (o botão "Iniciar onda" pula a espera).
func update_countdown(delta: float) -> void:
	if countdown_label == null:
		return
	if next_wave_timer < 0.0 or ended or active:
		countdown_label.hide()
		return
	next_wave_timer = maxf(0.0, next_wave_timer - delta)
	if next_wave_timer > 0.0:
		countdown_label.text = "Onda %d começa em %d..." % [wave + 1, ceili(next_wave_timer)]
	elif heroes.any(func(h): return h.level > 0):
		countdown_label.hide()
		start_wave()
		return
	else:
		countdown_label.text = "Recrute um defensor para continuar"
	countdown_label.show()
	var view := get_viewport_rect().size
	countdown_label.position = Vector2((view.x - countdown_label.get_combined_minimum_size().x) / 2.0, 150.0)

func show_warning(text: String, y_pos: float = 330.0) -> void:
	warning_label.text = text
	warning_panel.reset_size()
	var view := get_viewport_rect().size
	warning_panel.position = Vector2((view.x - warning_panel.get_combined_minimum_size().x) / 2.0, y_pos)
	warning_panel.modulate.a = 1.0
	warning_panel.show()
	if warning_tween:
		warning_tween.kill()
	warning_tween = create_tween()
	warning_tween.tween_interval(1.5)
	warning_tween.tween_property(warning_panel, "modulate:a", 0.0, 0.5)
	warning_tween.tween_callback(warning_panel.hide)

# Textos seguem a documentação do grupo: atiradores cobrem as duas rotas,
# melee bloqueia apenas a sua rota. Dano: atirador 10 x nível, melee 18 x nível.
func hero_info_text(kind: String, level: int, slot: int) -> String:
	var ranged := kind in RANGED
	var lines: Array = []
	lines.append("Função: " + ("Atirador (à distância)" if ranged else "Corpo a corpo"))
	lines.append("Ataque: " + HERO_ATTACK_TYPE.get(kind, "—"))
	lines.append("Cobertura: " + ("as duas rotas (dentro do alcance)" if ranged else "bloqueia apenas a sua rota"))
	lines.append("Alcance: " + range_label(kind))
	lines.append("Dano: %d por golpe" % (hero_damage(kind) * (1 + (heroes[slot].upgrades.attack if slot >= 0 and level > 0 else 0))))
	if not ranged:
		if slot >= 0 and level > 0:
			lines.append("Vida: %d/%d" % [ceili(heroes[slot].hp), ceili(heroes[slot].max_hp)])
		else:
			lines.append("Vida: %d" % int(hero_max_hp(kind)))
	lines.append("Posições: " + ("1 a 4" if ranged else "5 e 6"))
	if level > 0:
		var upgrades: Dictionary = heroes[slot].upgrades if slot >= 0 else {"attack": 0, "health": 0, "resistance": 0, "range": 0, "fire_rate": 0}
		lines.append("Ataque: nível %d" % upgrades.attack)
		if ranged:
			lines.append("Alcance: nível %d" % upgrades.range)
			lines.append("Velocidade de tiro: nível %d" % upgrades.fire_rate)
		else:
			lines.append("Vida: nível %d • Resistência: nível %d" % [upgrades.health, upgrades.resistance])
		if slot >= 0:
			lines.append("Botão direito: vender por $%d" % sell_value(slot))
	else:
		lines.append("Custo: $%d" % hero_cost(kind))
	return "\n".join(lines)

func update_hover(delta: float) -> void:
	if hover_card == null:
		return
	var key := ""
	var title := ""
	var body := ""
	var new_slot := -1
	var hovered := get_viewport().gui_get_hovered_control()
	if hovered != null:
		if hovered.has_meta("kind"):
			var kind: String = hovered.get_meta("kind")
			key = "ui:" + kind
			title = HERO_NAMES[roster_kinds.find(kind)]
			body = hero_info_text(kind, 0, -1)
	else:
		var mouse := get_global_mouse_position()
		for i in range(SLOTS.size()):
			var depth := defender_scale(i)
			var actor_hitbox := Rect2(SLOTS[i] - Vector2(45, 110) * depth, Vector2(100, 115) * depth)
			if heroes[i].level > 0 and (actor_hitbox.has_point(mouse) or mouse.distance_to(SLOTS[i]) < 48):
				key = "slot:%d" % i
				new_slot = i
				title = HERO_NAMES[roster_kinds.find(heroes[i].kind)]
				body = hero_info_text(heroes[i].kind, heroes[i].level, i)
				break
			if heroes[i].level == 0 and mouse.distance_to(RECRUIT_POINTS[i]) < 40:
				key = "empty:%d" % i
				title = "Posição %d (livre)" % (i + 1)
				body = "Aceita: %s\nClique para recrutar" % ("atiradores" if i < 4 else "corpo a corpo")
				break
	var mouse_screen := get_viewport().get_mouse_position()
	if key == "" or key != hover_key or mouse_screen.distance_to(hover_last_mouse) > 3.0:
		hover_time = 0.0
		hover_card.hide()
	else:
		hover_time += delta
		if hover_time >= HOVER_DELAY and not hover_card.visible:
			hover_title.text = title
			hover_body.text = body
			hover_card.reset_size()
			var size := hover_card.get_combined_minimum_size()
			var view := get_viewport_rect().size
			var pos := get_global_mouse_position() + Vector2(22, 26)
			pos.x = minf(pos.x, view.x - size.x - 8.0)
			pos.y = minf(pos.y, view.y - size.y - 8.0)
			hover_card.position = pos
			hover_card.show()
	if new_slot != hover_hero_slot:
		hover_hero_slot = new_slot
		queue_redraw()
	hover_key = key
	hover_last_mouse = mouse_screen

func hero_cost(kind: String) -> int:
	return HERO_STATS[kind]["cost"]

func hero_damage(kind: String) -> int:
	return HERO_STATS[kind]["damage"]

func hero_range(kind: String) -> float:
	return float(HERO_STATS[kind].get("range", 125))

func range_label(kind: String) -> String:
	if kind in MELEE:
		return "curto (corpo a corpo)"
	var reach := hero_range(kind)
	if reach >= 1300:
		return "muito longo"
	if reach >= 1000:
		return "longo"
	if reach >= 800:
		return "médio"
	return "curto"

func hero_max_hp(kind: String) -> float:
	return float(HERO_STATS[kind].get("hp", MELEE_HEALTH))

# ================= Menu de pausa (ESC) =================
var pause_layer: Control
var pause_main: VBoxContainer
var pause_howto: VBoxContainer
var pause_confirm: VBoxContainer
var pause_settings: VBoxContainer

func build_pause_menu() -> void:
	pause_layer = Control.new()
	pause_layer.position = Vector2.ZERO
	pause_layer.size = Vector2(1860, 960)
	pause_layer.z_index = 100
	pause_layer.mouse_filter = Control.MOUSE_FILTER_STOP  # bloqueia cliques no jogo
	pause_layer.hide()
	add_child(pause_layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.65)
	dim.size = pause_layer.size
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pause_layer.add_child(dim)
	var center := CenterContainer.new()
	center.size = pause_layer.size
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pause_layer.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", make_box_style(Color(0.09, 0.06, 0.04, 0.97), Color("c9964a"), 4, 10, 26))
	center.add_child(panel)

	pause_main = VBoxContainer.new()
	pause_main.add_theme_constant_override("separation", 12)
	panel.add_child(pause_main)
	var title := Label.new()
	title.text = "PAUSADO"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 38)
	title.add_theme_color_override("font_color", Color("ffd35a"))
	pause_main.add_child(title)
	add_pause_button(pause_main, "Continuar", toggle_pause)
	add_pause_button(pause_main, "Como jogar", show_pause_page.bind(true))
	add_pause_button(pause_main, "Configurações de som", show_pause_page.bind(false, false, true))
	add_pause_button(pause_main, "Reiniciar", func(): get_tree().reload_current_scene())
	add_pause_button(pause_main, "Menu principal", show_pause_page.bind(false, true))

	pause_howto = VBoxContainer.new()
	pause_howto.add_theme_constant_override("separation", 12)
	pause_howto.hide()
	panel.add_child(pause_howto)
	var how_title := Label.new()
	how_title.text = "COMO JOGAR"
	how_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	how_title.add_theme_font_size_override("font_size", 34)
	how_title.add_theme_color_override("font_color", Color("ffd35a"))
	pause_howto.add_child(how_title)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(900, 560)
	pause_howto.add_child(scroll)
	var body := Label.new()
	body.text = GameInstructions.TEXT
	body.custom_minimum_size = Vector2(860, 0)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 20)
	scroll.add_child(body)
	add_pause_button(pause_howto, "Voltar", show_pause_page.bind(false))
	build_pause_confirm(panel)
	build_pause_settings(panel)

func build_pause_settings(panel: PanelContainer) -> void:
	pause_settings = VBoxContainer.new()
	pause_settings.add_theme_constant_override("separation", 12)
	pause_settings.hide()
	panel.add_child(pause_settings)
	var title := Label.new()
	title.text = "CONFIGURAÇÕES DE SOM"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color("ffd35a"))
	pause_settings.add_child(title)
	pause_settings.add_child(make_volume_row("Música do jogo", AudioManager.get_game_music_volume(), AudioManager.set_game_music_volume, false))
	pause_settings.add_child(make_volume_row("Efeitos sonoros", AudioManager.get_sfx_volume(), AudioManager.set_sfx_volume, true))
	add_pause_button(pause_settings, "Voltar", show_pause_page.bind(false))

func make_volume_row(label_text: String, value: float, setter: Callable, click_on_release: bool) -> VBoxContainer:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var label := Label.new()
	label.text = "%s: %d%%" % [label_text, int(round(value * 100.0))]
	label.add_theme_font_size_override("font_size", 20)
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.value = value * 100.0
	slider.custom_minimum_size = Vector2(420, 26)
	slider.focus_mode = Control.FOCUS_NONE
	slider.value_changed.connect(func(v: float) -> void:
		setter.call(v / 100.0)
		label.text = "%s: %d%%" % [label_text, int(round(v))])
	slider.drag_ended.connect(func(_changed: bool) -> void:
		AudioManager.save_volumes()
		if click_on_release:
			AudioManager.play_entrar())
	row.add_child(slider)
	return row

func build_pause_confirm(panel: PanelContainer) -> void:
	pause_confirm = VBoxContainer.new()
	pause_confirm.add_theme_constant_override("separation", 14)
	pause_confirm.hide()
	panel.add_child(pause_confirm)
	var title := Label.new()
	title.text = "Voltar ao menu principal?"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color("ffd35a"))
	pause_confirm.add_child(title)
	var warning := Label.new()
	warning.text = "Você vai perder todo o progresso desta partida
(ondas, defensores e dinheiro)."
	warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warning.add_theme_font_size_override("font_size", 20)
	pause_confirm.add_child(warning)
	add_pause_button(pause_confirm, "Sim, sair e perder o progresso", func(): get_tree().change_scene_to_file("res://scenes/menu_scene.tscn"))
	add_pause_button(pause_confirm, "Não, continuar jogando", show_pause_page.bind(false))

func add_pause_button(parent: Control, text: String, on_press: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(340, 56)
	style_button(button)
	button.add_theme_font_size_override("font_size", 24)
	button.pressed.connect(play_click)
	button.pressed.connect(on_press)
	parent.add_child(button)

func toggle_pause() -> void:
	var opening := not pause_layer.visible
	if opening:
		recruit_panel.hide()
		show_pause_page(false)
	pause_layer.visible = opening

func show_pause_page(howto: bool, confirm: bool = false, settings: bool = false) -> void:
	pause_main.visible = not howto and not confirm and not settings
	pause_howto.visible = howto
	pause_confirm.visible = confirm
	pause_settings.visible = settings

# Fora de uma onda (antes de começar ou no intervalo) o reembolso é 100%: dá para reposicionar sem perder dinheiro.
func sell_value(slot: int) -> int:
	return heroes[slot].invested if not active else int(round(heroes[slot].invested * SELL_REFUND_RATIO))

# Pede confirmação antes de vender o defensor da posição.
func ask_sell(slot: int) -> void:
	var hero: Dictionary = heroes[slot]
	if hero.animation == "Dead":
		show_warning("Aguarde a animação de morte para vender.")
		return
	var kind: String = hero.kind
	for child in recruit_choices.get_children():
		recruit_choices.remove_child(child)
		child.queue_free()
	recruit_panel.add_theme_stylebox_override("panel", make_box_style(Color(0.09, 0.06, 0.04, 0.96), Color("6b4a26"), 3, 8, 12))
	recruit_choices.add_theme_constant_override("separation", 10)
	var title := Label.new()
	title.text = "Vender %s (posição %d)?" % [HERO_NAMES[(RANGED + MELEE).find(kind)], slot + 1]
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	recruit_choices.add_child(title)
	var info := Label.new()
	info.text = "Você recebe $%d de volta." % sell_value(slot)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	recruit_choices.add_child(info)
	var sell := Button.new()
	sell.text = "Vender por $%d" % sell_value(slot)
	sell.custom_minimum_size = Vector2(0, 44)
	sell.focus_mode = Control.FOCUS_NONE
	sell.pressed.connect(sell_hero.bind(slot))
	recruit_choices.add_child(sell)
	var cancel := Button.new()
	cancel.text = "Cancelar"
	cancel.custom_minimum_size = Vector2(0, 44)
	cancel.focus_mode = Control.FOCUS_NONE
	cancel.pressed.connect(play_click)
	cancel.pressed.connect(recruit_panel.hide)
	recruit_choices.add_child(cancel)
	recruit_panel.reset_size()
	recruit_panel.show()

func sell_hero(slot: int) -> void:
	play_click()
	recruit_panel.hide()
	if ended or heroes[slot].level == 0 or heroes[slot].animation == "Dead":
		return
	var value := sell_value(slot)
	money += value
	heroes[slot].level = 0
	heroes[slot].upgrades = {"attack": 0, "health": 0, "resistance": 0, "range": 0, "fire_rate": 0}
	heroes[slot].invested = 0
	heroes[slot].animation = "Idle"
	heroes[slot].cooldown = 0.0
	message.text = "Defensor da posição %d vendido por $%d." % [slot + 1, value]
	show_warning("Vendido! +$%d" % value)
	update_hud()
	queue_redraw()

func upgrade_cost(kind: String, attribute_level: int) -> int:
	return int(minf(float(hero_cost(kind)) * pow(2.0, attribute_level + 1), 9000000000000000.0))

# Botões no padrão marrom + dourado do jogo.
func style_button(button: Button) -> void:
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 20)
	button.add_theme_stylebox_override("normal", make_box_style(Color("3a2815"), Color("c9964a"), 3, 6, 6))
	button.add_theme_stylebox_override("hover", make_box_style(Color("5a3f1f"), Color("ffe08a"), 3, 6, 6))
	button.add_theme_stylebox_override("pressed", make_box_style(Color("2a1c0e"), Color("ffe08a"), 3, 6, 6))
	button.add_theme_stylebox_override("disabled", make_box_style(Color("251a0f"), Color("6b4a26"), 3, 6, 6))

# ================= Moedas: renda por tempo + contador no canto =================
var income_clock := 0.0
var money_label: Label
var income_label: Label

func tick_income(delta: float) -> void:
	if wave < 1:
		return  # a renda só começa depois que a onda 1 for iniciada
	income_clock += delta
	while income_clock >= INCOME_INTERVAL:
		income_clock -= INCOME_INTERVAL
		money += INCOME_AMOUNT

# Contador de moedas no canto superior esquerdo, acima da coluna de personagens.
func build_money_panel() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(12, 52)
	panel.add_theme_stylebox_override("panel", make_box_style(Color(0.09, 0.06, 0.04, 0.9), Color("6b4a26"), 3, 8, 8))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(column)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(row)
	var coin := Panel.new()
	coin.custom_minimum_size = Vector2(28, 28)
	coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin.add_theme_stylebox_override("panel", make_box_style(Color("ffd35a"), Color("a8741f"), 3, 14, 0))
	row.add_child(coin)
	money_label = Label.new()
	money_label.text = "%d" % money
	money_label.custom_minimum_size = Vector2(64, 0)
	money_label.add_theme_font_size_override("font_size", 30)
	money_label.add_theme_color_override("font_color", Color("ffd35a"))
	money_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	money_label.add_theme_constant_override("outline_size", 6)
	money_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(money_label)
	var income := Label.new()
	income_label = income
	income.text = "renda começa na onda 1"
	income.add_theme_font_size_override("font_size", 14)
	income.add_theme_color_override("font_color", Color("c9964a"))
	income.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(income)

func play_click() -> void:
	AudioManager.play_entrar()

func make_arrow_button(direction: int, on_press: Callable) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(74, 28)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(play_click)
	button.pressed.connect(on_press)
	button.draw.connect(draw_arrow.bind(button, direction))
	return button

func draw_arrow(button: Button, direction: int) -> void:
	var center := button.size / 2.0
	var tip := 7.0 * direction
	var color := Color("e8c27a") if not button.disabled else Color(0.35, 0.27, 0.18)
	button.draw_colored_polygon(PackedVector2Array([center + Vector2(0, tip), center + Vector2(-10, -tip), center + Vector2(10, -tip)]), color)

func make_roster_box() -> PanelContainer:
	var box := PanelContainer.new()
	var picture := TextureRect.new()
	picture.custom_minimum_size = Vector2(64, 64)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(picture)
	box.gui_input.connect(on_roster_box_input.bind(box))
	return box

func roster_icon(kind: String) -> AtlasTexture:
	if not roster_icons.has(kind):
		# Recorta o espaço vazio do primeiro quadro para o personagem preencher a caixinha.
		var sheet: Texture2D = actor_textures[kind]["Idle"]
		var cell := sheet.get_height()
		var first_frame := sheet.get_image().get_region(Rect2i(0, 0, cell, cell))
		var icon := AtlasTexture.new()
		icon.atlas = sheet
		icon.region = Rect2(first_frame.get_used_rect())
		roster_icons[kind] = icon
	return roster_icons[kind]

func refresh_roster() -> void:
	for n in range(ROSTER_VISIBLE):
		var kind: String = roster_kinds[roster_offset + n]
		var box: PanelContainer = roster_boxes[n]
		var chosen := kind == selected_kind
		box.set_meta("kind", kind)
		(box.get_child(0) as TextureRect).texture = roster_icon(kind)
		box.add_theme_stylebox_override("panel", make_box_style(Color("5a3f1f") if chosen else Color("3a2815"), Color("ffe08a") if chosen else Color("c9964a"), 3, 6, 5))
	roster_up.disabled = roster_offset == 0
	roster_down.disabled = roster_offset >= roster_kinds.size() - ROSTER_VISIBLE
	roster_up.queue_redraw()
	roster_down.queue_redraw()

func scroll_roster(direction: int) -> void:
	roster_offset = clampi(roster_offset + direction, 0, roster_kinds.size() - ROSTER_VISIBLE)
	refresh_roster()

func on_roster_scroll(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			scroll_roster(-1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			scroll_roster(1)

func on_roster_box_input(event: InputEvent, box: PanelContainer) -> void:
	on_roster_scroll(event)
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		play_click()
		var kind: String = box.get_meta("kind")
		if selected_kind == kind:
			selected_kind = ""
			message.text = "Seleção cancelada."
		else:
			selected_kind = kind
			message.text = "%s selecionado — clique numa posição vazia (%s)." % [HERO_NAMES[roster_kinds.find(kind)], roster_positions_text(kind)]
			if money < hero_cost(kind):
				show_warning("Sem dinheiro! Recrutar custa $%d (você tem $%d)." % [hero_cost(kind), money])
		refresh_roster()

func roster_positions_text(kind: String) -> String:
	return "posições 1 a 4" if kind in RANGED else "posições 5 e 6"

func place_selected(slot: int) -> void:
	var kind := selected_kind
	var options: Array = RANGED if slot < 4 else MELEE
	if kind not in options:
		message.text = "%s só pode ficar nas %s." % [HERO_NAMES[roster_kinds.find(kind)], roster_positions_text(kind)]
		show_warning("%s só pode ficar nas %s." % [HERO_NAMES[roster_kinds.find(kind)], roster_positions_text(kind)])
		return
	recruit(slot, kind)
	if heroes[slot].level > 0:
		selected_kind = ""
		refresh_roster()

const POPUP_VISIBLE := 4
var popup_slot := -1
var popup_kinds: Array = []
var popup_offset := 0
var popup_list: VBoxContainer
var popup_up: Button
var popup_down: Button

func show_recruitment(slot: int) -> void:
	selected_slot = slot
	popup_slot = slot
	popup_kinds = (RANGED if slot < 4 else MELEE).duplicate()
	popup_offset = 0
	for child in recruit_choices.get_children():
		recruit_choices.remove_child(child)
		child.queue_free()
	recruit_panel.add_theme_stylebox_override("panel", make_box_style(Color(0.09, 0.06, 0.04, 0.96), Color("6b4a26"), 3, 8, 12))
	recruit_choices.add_theme_constant_override("separation", 8)
	if not recruit_panel.gui_input.is_connected(on_popup_scroll):
		recruit_panel.gui_input.connect(on_popup_scroll)
	var title := Label.new()
	title.text = "Posição %d — escolha um personagem" % (slot + 1)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	recruit_choices.add_child(title)
	popup_up = make_arrow_button(-1, scroll_popup.bind(-1))
	recruit_choices.add_child(popup_up)
	popup_list = VBoxContainer.new()
	popup_list.add_theme_constant_override("separation", 8)
	recruit_choices.add_child(popup_list)
	popup_down = make_arrow_button(1, scroll_popup.bind(1))
	recruit_choices.add_child(popup_down)
	var cancel := Button.new()
	cancel.text = "Cancelar"
	cancel.custom_minimum_size = Vector2(0, 44)
	cancel.focus_mode = Control.FOCUS_NONE
	cancel.pressed.connect(play_click)
	cancel.pressed.connect(recruit_panel.hide)
	recruit_choices.add_child(cancel)
	refresh_popup()
	recruit_panel.reset_size()
	recruit_panel.show()

func refresh_popup() -> void:
	for child in popup_list.get_children():
		popup_list.remove_child(child)
		child.queue_free()
	for n in range(mini(POPUP_VISIBLE, popup_kinds.size())):
		popup_list.add_child(make_recruit_card(popup_slot, popup_kinds[popup_offset + n]))
	var max_offset := maxi(0, popup_kinds.size() - POPUP_VISIBLE)
	popup_up.disabled = popup_offset == 0
	popup_down.disabled = popup_offset >= max_offset
	popup_up.queue_redraw()
	popup_down.queue_redraw()

func scroll_popup(direction: int) -> void:
	var max_offset := maxi(0, popup_kinds.size() - POPUP_VISIBLE)
	popup_offset = clampi(popup_offset + direction, 0, max_offset)
	refresh_popup()

func on_popup_scroll(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			scroll_popup(-1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			scroll_popup(1)

func make_recruit_card(slot: int, kind: String) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(300, 72)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_stylebox_override("normal", make_box_style(Color("3a2815"), Color("c9964a"), 3, 6, 6))
	button.add_theme_stylebox_override("hover", make_box_style(Color("5a3f1f"), Color("ffe08a"), 3, 6, 6))
	button.add_theme_stylebox_override("pressed", make_box_style(Color("2a1c0e"), Color("ffe08a"), 3, 6, 6))
	button.set_meta("kind", kind)
	button.pressed.connect(play_click)
	button.pressed.connect(recruit.bind(slot, kind))
	button.gui_input.connect(on_popup_scroll)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	button.add_child(row)
	row.add_child(make_kind_icon(kind, 56))
	var info := VBoxContainer.new()
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(info)
	var name_label := Label.new()
	name_label.text = HERO_NAMES[roster_kinds.find(kind)]
	name_label.add_theme_font_size_override("font_size", 18)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(name_label)
	var price := Label.new()
	price.text = "$%d" % hero_cost(kind)
	price.add_theme_font_size_override("font_size", 16)
	price.add_theme_color_override("font_color", Color("ffd35a") if money >= hero_cost(kind) else Color("ff6b5a"))
	price.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(price)
	return button

func make_kind_icon(kind: String, px: int) -> PanelContainer:
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_stylebox_override("panel", make_box_style(Color("2a1c0e"), Color("c9964a"), 3, 6, 4))
	var picture := TextureRect.new()
	picture.texture = roster_icon(kind)
	picture.custom_minimum_size = Vector2(px, px)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(picture)
	return box

func recruit(slot: int, kind: String) -> void:
	if ended or slot < 0 or slot >= heroes.size():
		return
	var options: Array = RANGED if slot < 4 else MELEE
	if kind not in options or heroes[slot].level > 0:
		return
	if money < hero_cost(kind):
		message.text = "Recursos insuficientes para recrutar."
		show_warning("Sem dinheiro! Recrutar custa $%d (você tem $%d)." % [hero_cost(kind), money])
		return
	money -= hero_cost(kind)
	heroes[slot].invested = hero_cost(kind)
	heroes[slot].kind = kind
	heroes[slot].level = 1
	heroes[slot].upgrades = {"attack": 0, "health": 0, "resistance": 0, "range": 0, "fire_rate": 0}
	heroes[slot].hp = hero_max_hp(kind)
	heroes[slot].max_hp = hero_max_hp(kind)
	heroes[slot].animation = "Idle"
	heroes[slot].aimed = false
	heroes[slot].anim_time = 0.0
	heroes[slot].cooldown = 0.0
	recruit_panel.hide()
	tutorial_event("place")
	message.text = "%s recrutado na posição %d." % [HERO_NAMES[(RANGED + MELEE).find(kind)], slot+1]
	update_hud()
	queue_redraw()

func damage_melee(slot: int, amount: float) -> void:
	var hero: Dictionary = heroes[slot]
	if hero.level == 0 or hero.hp <= 0:
		return
	hero.hp = maxf(0.0, hero.hp - amount * pow(0.85, hero.upgrades.resistance))
	if hero.hp == 0:
		hero.animation = "Dead"
		hero.anim_time = 0.0
		message.text = "O defensor da posição %d caiu! Os zumbis avançam para atacar a torre." % (slot+1)

func actor_asset_folder(kind: String) -> String:
	if kind in RANGED:
		return "res://assets/defenders/ranged/%s" % kind
	if kind in MELEE:
		return "res://assets/defenders/melee/%s" % kind
	if kind in ZOMBIES:
		return "res://assets/enemies/zombies/%s" % kind
	return "res://assets/enemies/bosses/%s" % kind

func damage_enemy(enemy: Dictionary, amount: float) -> void:
	if enemy.hp <= 0:
		return
	var protected: bool = enemy.get("kind", "") == BOSS_KIND and enemy.get("protect_time", 0.0) > 0.0
	if protected:
		return
	enemy.hp -= amount
	if enemy.get("kind", "") in [BOSS_KIND, BEAST_KIND, SERPENT_KIND, MINOTAUR_KIND] and enemy.hp > 0 and enemy.get("hurt_cooldown", 0.0) <= 0.0 and enemy.animation in ["Idle", "Idle_2", "Walk", "Run"]:
		enemy.hurt_time = 0.18
		enemy.hurt_cooldown = 1.2
		enemy.animation = "Hurt"
		enemy.anim_time = 0.0

func update_special_boss(enemy: Dictionary, delta: float, stop_x: float, melee_present: bool, melee_slot: int, lane: int) -> void:
	var beast: bool = enemy.kind == BEAST_KIND
	enemy.protect_time = maxf(0.0, enemy.protect_time - delta)
	enemy.jump_time = maxf(0.0, enemy.jump_time - delta)
	enemy.hurt_time = maxf(0.0, enemy.hurt_time - delta)
	enemy.hurt_cooldown = maxf(0.0, enemy.hurt_cooldown - delta)
	enemy.run_time = maxf(0.0, enemy.run_time - delta)
	enemy.charge_time = maxf(0.0, enemy.charge_time - delta)
	enemy.ability_clock += delta
	enemy.run_clock += delta
	if enemy.hurt_time > 0.0:
		return
	if enemy.protect_time > 0.0:
		if enemy.animation != "Protect":
			enemy.animation = "Protect"
			enemy.anim_time = 0.0
		return
	if enemy.pos.x > stop_x:
		if beast and enemy.ability_clock >= 7.0:
			enemy.jump_time = 1.1
			enemy.ability_clock = 0.0
		elif not beast and enemy.hp < enemy.max_hp * 0.7 and enemy.ability_clock >= 7.0:
			enemy.protect_time = 0.8
			enemy.ability_clock = 0.0
			enemy.animation = "Protect"
			enemy.anim_time = 0.0
			return
		if enemy.run_clock >= (5.0 if beast else 6.0):
			enemy.run_time = 1.2
			enemy.run_clock = 0.0
		if enemy.pos.x < stop_x + 170.0 and not enemy.did_charge:
			enemy.charge_time = 1.0
			enemy.did_charge = true
		var running: bool = enemy.run_time > 0.0
		var next_animation := "Run_attack" if enemy.charge_time > 0.0 else ("Jump" if beast and enemy.jump_time > 0.0 else ("Run" if running else "Walk"))
		if enemy.animation != next_animation:
			enemy.animation = next_animation
			enemy.anim_time = 0.0
		if next_animation in ["Run_attack", "Jump"] and enemy.pos.x < stop_x + 170.0:
			enemy.charge_ready = true
		var previous_x: float = enemy.pos.x
		enemy.pos.x = maxf(stop_x, enemy.pos.x - enemy.speed * ZOMBIE_MOVE_SPEED * (1.8 if beast and enemy.jump_time > 0.0 else (1.6 if running or enemy.charge_time > 0.0 else 1.0)) * delta)
		var progress := (previous_x - float(enemy.pos.x)) / (previous_x - stop_x)
		enemy.pos.y = lerpf(float(enemy.pos.y), LANE_ENDS[lane].y, progress)
		return
	if enemy.get("charge_ready", false) and not enemy.strike_pending:
		enemy.animation = "Run_attack"
		enemy.anim_time = 0.0
		enemy.attack = 0.33
		enemy.strike_pending = true
		enemy.charge_ready = false
	elif enemy.attack <= 0.0 and not enemy.strike_pending:
		enemy.animation = attack_animation(enemy.kind)
		enemy.anim_time = 0.0
		enemy.attack = 0.4
		enemy.strike_pending = true
	if enemy.strike_pending:
		enemy.attack -= delta
		if enemy.attack <= 0.0:
			if melee_present:
				damage_melee(melee_slot, ENEMY_MELEE_DAMAGE * (BEAST_DAMAGE_MULT if beast else REAPER_DAMAGE_MULT))
			else:
				health -= int(8 * (BEAST_DAMAGE_MULT if beast else REAPER_DAMAGE_MULT))
			enemy.strike_pending = false
			enemy.attack = 1.15
	else:
		enemy.attack -= delta
		if enemy.animation != "Idle" and enemy.anim_time >= animation_duration(enemy.kind, enemy.animation, 8.0):
			enemy.animation = "Idle"
			enemy.anim_time = 0.0

func update_serpent(enemy: Dictionary, delta: float, stop_x: float, melee_present: bool, melee_slot: int, lane: int) -> void:
	enemy.hurt_time = maxf(0.0, enemy.hurt_time - delta)
	enemy.hurt_cooldown = maxf(0.0, enemy.hurt_cooldown - delta)
	enemy.run_time = maxf(0.0, enemy.run_time - delta)
	enemy.run_clock += delta
	enemy.special_clock += delta
	if enemy.hurt_time > 0.0:
		return
	if enemy.special_time > 0.0:
		enemy.special_time -= delta
		if enemy.special_time <= 0.3 and not enemy.special_hit:
			for hero in heroes:
				if hero.level > 0 and hero.hp > 0:
					hero.slow_time = maxf(float(hero.get("slow_time", 0.0)), 3.0)
			message.text = "A Rainha Serpente desacelerou os defensores por 3 segundos!"
			enemy.special_hit = true
		if enemy.special_time <= 0.0:
			enemy.animation = "Idle_2"
			enemy.anim_time = 0.0
		return
	if enemy.pos.x > stop_x:
		if enemy.pos.x < stop_x + 300.0 and enemy.special_clock >= 7.0:
			enemy.special_time = 0.7
			enemy.special_clock = 0.0
			enemy.special_hit = false
			enemy.animation = "Special"
			enemy.anim_time = 0.0
			return
		if enemy.run_clock >= 5.5:
			enemy.run_time = 1.1
			enemy.run_clock = 0.0
		var next_animation := "Run" if enemy.run_time > 0.0 else "Walk"
		if enemy.animation != next_animation:
			enemy.animation = next_animation
			enemy.anim_time = 0.0
		var previous_x: float = enemy.pos.x
		enemy.pos.x = maxf(stop_x, enemy.pos.x - enemy.speed * ZOMBIE_MOVE_SPEED * (1.45 if enemy.run_time > 0.0 else 1.0) * delta)
		var progress := (previous_x - float(enemy.pos.x)) / (previous_x - stop_x)
		enemy.pos.y = lerpf(float(enemy.pos.y), LANE_ENDS[lane].y, progress)
		return
	if enemy.attack <= 0.0 and not enemy.strike_pending:
		enemy.animation = attack_animation(SERPENT_KIND)
		enemy.anim_time = 0.0
		enemy.attack = 0.42
		enemy.strike_pending = true
	if enemy.strike_pending:
		enemy.attack -= delta
		if enemy.attack <= 0.0:
			if melee_present:
				damage_melee(melee_slot, ENEMY_MELEE_DAMAGE * SERPENT_DAMAGE_MULT)
			else:
				health -= int(8 * SERPENT_DAMAGE_MULT)
			enemy.strike_pending = false
			enemy.attack = 1.25
	else:
		enemy.attack -= delta
		if enemy.animation != "Idle_2" and enemy.anim_time >= animation_duration(SERPENT_KIND, enemy.animation, 8.0):
			enemy.animation = "Idle_2"
			enemy.anim_time = 0.0

func update_minotaur(enemy: Dictionary, delta: float, stop_x: float, melee_present: bool, melee_slot: int, lane: int) -> void:
	enemy.hurt_time = maxf(0.0, enemy.hurt_time - delta)
	enemy.hurt_cooldown = maxf(0.0, enemy.hurt_cooldown - delta)
	if enemy.hurt_time > 0.0:
		return
	if enemy.pos.x > stop_x:
		if enemy.animation != "Walk":
			enemy.animation = "Walk"
			enemy.anim_time = 0.0
		var previous_x: float = enemy.pos.x
		enemy.pos.x = maxf(stop_x, enemy.pos.x - enemy.speed * ZOMBIE_MOVE_SPEED * delta)
		var progress := (previous_x - float(enemy.pos.x)) / (previous_x - stop_x)
		enemy.pos.y = lerpf(float(enemy.pos.y), LANE_ENDS[lane].y, progress)
		return
	if enemy.attack <= 0.0 and not enemy.strike_pending:
		enemy.animation = "Attack"
		enemy.anim_time = 0.0
		enemy.attack = 0.5
		enemy.strike_pending = true
	if enemy.strike_pending:
		enemy.attack -= delta
		if enemy.attack <= 0.0:
			if melee_present:
				damage_melee(melee_slot, ENEMY_MELEE_DAMAGE * MINOTAUR_DAMAGE_MULT)
			else:
				health -= int(8 * MINOTAUR_DAMAGE_MULT)
			enemy.strike_pending = false
			enemy.attack = 1.8
	else:
		enemy.attack -= delta
		if enemy.animation != "Idle" and enemy.anim_time >= animation_duration(MINOTAUR_KIND, enemy.animation, 8.0):
			enemy.animation = "Idle"
			enemy.anim_time = 0.0

func next_boss_kind() -> String:
	if boss_roster.is_empty():
		boss_roster.assign([BOSS_KIND, BEAST_KIND, SERPENT_KIND, MINOTAUR_KIND])
		for i in range(boss_roster.size() - 1, 0, -1):
			var other := spawn_rng.randi_range(0, i)
			var saved := boss_roster[i]
			boss_roster[i] = boss_roster[other]
			boss_roster[other] = saved
	return boss_roster.pop_back()

func attack_animation(kind: String) -> String:
	if kind in RANGED:
		return "Shot"
	if actor_textures[kind].has("Attack"):
		return "Attack"
	return "Attack_%d" % spawn_rng.randi_range(1,3)

func animation_duration(kind: String, animation: String, fps: float = 10.0) -> float:
	var texture: Texture2D = actor_textures[kind][animation]
	if kind in RANGED + MELEE and animation not in ["Idle", "Dead"]:
		fps *= HERO_ATTACK_SPEED
	if kind in RANGED and animation == "Shot":
		return float(CASTS[kind].count if kind in SPECIAL_RANGED else 4) / fps
	return float(texture.get_width()) / texture.get_height() / fps

func ranged_shot_frame(kind: String, time: float) -> int:
	var step := int(time * 10.0 * HERO_ATTACK_SPEED)
	if kind in SPECIAL_RANGED:
		return int(CASTS[kind].start)+step if step < CASTS[kind].count else int(CASTS[kind].aim)
	return int(SHOT_START[kind]) + step if step < 4 else int(AIM_FRAME[kind])

func muzzle_position(index: int, animation_time: float = -1.0) -> Vector2:
	var hero: Dictionary = heroes[index]
	var time: float = hero.anim_time if animation_time < 0.0 else animation_time
	var pixel: Vector2
	if hero.kind in SPECIAL_RANGED:
		pixel = CASTS[hero.kind].origin
	else:
		var step := clampi(ranged_shot_frame(hero.kind,time)-int(SHOT_START[hero.kind]),0,3)
		pixel = MUZZLES[hero.kind][step]
	var sheet: Texture2D = actor_textures[hero.kind].Shot
	return SLOTS[index] + (pixel-Vector2(actor_anchors[hero.kind])) * (192.0/sheet.get_height()) * defender_scale(index)

func start_wave() -> void:
	if active or ended:
		return
	if not heroes.any(func(h): return h.level > 0):
		message.text = "Recrute pelo menos um defensor clicando em uma posição."
		show_warning("Recrute pelo menos um defensor antes de iniciar a onda.")
		return
	recruit_panel.hide()
	wave += 1
	tutorial_event("wave")
	remaining = WAVE_BASE_ZOMBIES + (wave - 1) * WAVE_EXTRA_ZOMBIES
	boss_pending = wave % BOSS_EVERY_WAVES == 0
	if boss_pending:
		remaining += 1  # o boss entra como o último inimigo da onda
		show_warning("Onda %d: um CHEFE está vindo!" % wave, 110.0)
	wave_lanes.clear()
	active = true
	next_wave_timer = -1.0
	spawn_clock = FIRST_SPAWN_DELAY
	message.text = "Onda %d: defenda a base! Você pode recrutar e melhorar durante o ataque." % wave
	update_hud()

func next_spawn_lane() -> int:
	if wave_lanes.is_empty():
		# Balance the whole wave, then shuffle its arrival order.
		var first := spawn_rng.randi_range(0,1)
		for n in range(remaining):
			wave_lanes.append((n+first)%2)
		for n in range(wave_lanes.size()-1,0,-1):
			var other := spawn_rng.randi_range(0,n)
			var saved := wave_lanes[n]
			wave_lanes[n] = wave_lanes[other]
			wave_lanes[other] = saved
	return wave_lanes.pop_back()

func build_game_flow_screens() -> void:
	intro_layer = make_screen_overlay("TREINAMENTO", "Vou ajudar você a proteger a base. Vamos recrutar um defensor e iniciar a primeira onda. As regras completas continuam no menu Como jogar.", "Começar tutorial", start_tutorial, 120)
	build_tutorial_panel()
	game_over_layer = make_screen_overlay("GAME OVER", "A base foi destruída.", "Tentar novamente", func(): get_tree().reload_current_scene(), 130)
	var box: VBoxContainer = game_over_layer.get_meta("content")
	var menu_button := Button.new()
	menu_button.text = "Menu principal"
	style_button(menu_button)
	menu_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/menu_scene.tscn"))
	box.add_child(menu_button)
	game_over_layer.hide()

func build_tutorial_panel() -> void:
	tutorial_panel = PanelContainer.new()
	tutorial_panel.position = Vector2(1300, 120)
	tutorial_panel.custom_minimum_size = Vector2(535, 0)
	tutorial_panel.z_index = 90
	tutorial_panel.add_theme_stylebox_override("panel", make_box_style(Color("1c130b"), Color("c9964a"), 3, 8, 15))
	add_child(tutorial_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	tutorial_panel.add_child(column)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	column.add_child(row)
	tutorial_portrait = TextureRect.new()
	tutorial_portrait.custom_minimum_size = Vector2(136, 136)
	tutorial_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tutorial_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tutorial_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	row.add_child(tutorial_portrait)
	tutorial_message = Label.new()
	tutorial_message.custom_minimum_size.x = 320
	tutorial_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tutorial_message.add_theme_font_size_override("font_size", 25)
	row.add_child(tutorial_message)
	var skip := Button.new()
	skip.text = "Pular tutorial"
	style_button(skip)
	skip.add_theme_font_size_override("font_size", 23)
	skip.pressed.connect(func(): tutorial_step = -1; tutorial_panel.hide())
	column.add_child(skip)
	tutorial_panel.hide()

func start_tutorial() -> void:
	intro_layer.hide()
	tutorial_step = 0
	tutorial_panel.show()
	show_tutorial_step()

func show_tutorial_step() -> void:
	var lines := [
		"Clique no mercador à esquerda para abrir a loja.",
		"Na aba Recrutar, escolha um defensor que caiba no seu dinheiro.",
		"Agora clique em uma posição vazia. Atiradores ficam no alto; melee, na rua.",
		"Ótimo! Aperte ESPAÇO ou clique em Iniciar onda. Seu defensor ataca sozinho.",
		"Boa defesa! Derrote zumbis para ganhar dinheiro e use Evoluir no mercador."
	]
	var portraits := ["Talk", "Calm", "Special", "Aggression", "Smile"]
	tutorial_message.text = ("PASSO %d/4\n%s" % [tutorial_step + 1, lines[tutorial_step]]) if tutorial_step < 4 else lines[4]
	tutorial_portrait.texture = load("res://assets/tutorial/%s.png" % portraits[tutorial_step])
	if tutorial_step == 4:
		tutorial_panel.get_child(0).get_child(1).text = "Entendi"

func tutorial_event(event_name: String) -> void:
	var expected := ["shop", "select", "place", "wave"]
	if tutorial_step < 0 or tutorial_step >= 4 or event_name != expected[tutorial_step]:
		return
	tutorial_step += 1
	show_tutorial_step()

func make_screen_overlay(title: String, body: String, action: String, on_press: Callable, layer: int) -> Control:
	var overlay := Control.new()
	overlay.size = Vector2(1860, 960)
	overlay.z_index = layer
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	var dim := ColorRect.new()
	dim.size = overlay.size
	dim.color = Color(0.04, 0.02, 0.01, 0.82)
	overlay.add_child(dim)
	var center := CenterContainer.new()
	center.size = overlay.size
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(1020, 0)
	panel.add_theme_stylebox_override("panel", make_box_style(Color("1c130b"), Color("c9964a"), 4, 10, 30))
	center.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 18)
	panel.add_child(content)
	overlay.set_meta("content", content)
	var heading := Label.new()
	heading.text = title
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 48)
	heading.add_theme_color_override("font_color", Color("db3036") if title == "GAME OVER" else Color("ffd35a"))
	content.add_child(heading)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(950, 560 if title != "GAME OVER" else 140)
	content.add_child(scroll)
	var description := Label.new()
	description.text = body
	description.custom_minimum_size.x = 900
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_size_override("font_size", 23)
	scroll.add_child(description)
	if title == "GAME OVER":
		overlay.set_meta("description", description)
	var button := Button.new()
	button.text = action
	style_button(button)
	button.pressed.connect(on_press)
	content.add_child(button)
	return overlay

func _unhandled_input(event: InputEvent) -> void:
	if intro_layer != null and intro_layer.visible:
		return
	if game_over_layer != null and game_over_layer.visible:
		return
	if merchant != null and merchant.shop.visible:
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			merchant.shop.hide()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE and pause_layer.visible:
			if pause_howto.visible or pause_confirm.visible or pause_settings.visible:
				show_pause_page(false)
			else:
				toggle_pause()
			return
		if pause_layer.visible:
			return
		if event.keycode == KEY_ESCAPE and recruit_panel.visible:
			recruit_panel.hide()
			return
		if event.keycode == KEY_ESCAPE and selected_kind != "":
			selected_kind = ""
			refresh_roster()
			return
		if event.keycode == KEY_ESCAPE:
			toggle_pause()
			return
		if event.keycode == KEY_SPACE:
			start_wave()
			return

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT and not ended:
		var rmouse := get_global_mouse_position()
		if recruit_panel.visible and recruit_panel.get_global_rect().has_point(rmouse):
			return
		for i in range(SLOTS.size()):
			var rdepth := defender_scale(i)
			var rbox := Rect2(SLOTS[i] - Vector2(45, 110) * rdepth, Vector2(100, 115) * rdepth)
			if heroes[i].level > 0 and (rbox.has_point(rmouse) or rmouse.distance_to(SLOTS[i]) < 48):
				play_click()
				ask_sell(i)
				return

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not ended:
		var mouse := get_global_mouse_position()
		if recruit_panel.visible:
			if not recruit_panel.get_global_rect().has_point(mouse):
				recruit_panel.hide()
			return

		for i in range(SLOTS.size()):
			var depth := defender_scale(i)
			var actor_hitbox := Rect2(SLOTS[i] - Vector2(45, 110) * depth, Vector2(100, 115) * depth)
			var empty_hit: bool = heroes[i].level == 0 and mouse.distance_to(RECRUIT_POINTS[i]) < 40
			var occupied_hit: bool = heroes[i].level > 0 and (actor_hitbox.has_point(mouse) or mouse.distance_to(SLOTS[i]) < 48)
			if empty_hit or occupied_hit:
				play_click()
				if heroes[i].animation == "Dead":
					message.text = "Aguarde a animação de morte para recrutar nesta posição."
					show_warning("Aguarde a animação de morte para recrutar aqui.")
					return
				if heroes[i].level == 0:
					if selected_kind != "":
						place_selected(i)
					else:
						merchant.open_shop()
					return

				merchant.open_shop(true)
				return

func upgrade_hero(slot: int, attribute: String) -> void:
	if ended or slot < 0 or slot >= heroes.size():
		return
	var hero: Dictionary = heroes[slot]
	if hero.level == 0 or hero.animation == "Dead":
		return
	var allowed: Array = ["attack", "health", "resistance"] if slot >= 4 else ["attack", "range", "fire_rate"]
	if attribute not in allowed:
		return
	var cost := upgrade_cost(hero.kind, hero.upgrades[attribute])
	if money < cost:
		show_warning("Sem dinheiro! Melhorar custa $%d (você tem $%d)." % [cost, money])
		return
	money -= cost
	hero.invested += cost
	hero.upgrades[attribute] += 1
	if attribute == "health":
		var bonus := 40.0
		hero.max_hp += bonus
		hero.hp += bonus
	message.text = "%s: %s nível %d." % [HERO_NAMES[roster_kinds.find(hero.kind)], attribute, hero.upgrades[attribute]]
	update_hud()
	queue_redraw()

func _process(delta: float) -> void:
	if intro_layer != null and intro_layer.visible:
		return
	if pause_layer != null and pause_layer.visible:
		return  # jogo pausado
	update_hover(delta)
	update_countdown(delta)
	if ended:
		return
	tick_income(delta)
	for shot in shots:
		shot.life -= delta
		if shot.has("target") and not shot.impacted:
			if shot.target.hp > 0:
				shot.to = shot.target.pos-Vector2(0,45)*perspective_scale(shot.target.pos.y)
			if shot.duration-shot.life >= shot.delay+shot.flight:
				if shot.target.hp > 0:
					damage_enemy(shot.target, shot.damage)
				shot.impacted = true
	for corpse in corpses:
		corpse.anim_time += delta
	corpses = corpses.filter(func(c): return c.anim_time < 1.8)
	shots = shots.filter(func(s): return s.life > 0)
	if active:
		spawn_clock -= delta
		if remaining > 0 and spawn_clock <= 0:
			var is_boss := boss_pending and remaining == 1
			var boss_kind := next_boss_kind() if is_boss else ""
			var is_reaper: bool = boss_kind == BOSS_KIND
			var is_beast: bool = boss_kind == BEAST_KIND
			var is_serpent: bool = boss_kind == SERPENT_KIND
			var is_minotaur: bool = boss_kind == MINOTAUR_KIND
			var is_tank := not is_boss and spawn_rng.randf() < minf(TANK_CHANCE_BASE + TANK_CHANCE_PER_WAVE * (wave - 1), TANK_CHANCE_MAX)
			var hp_mult := REAPER_HP_MULT if is_reaper else (BEAST_HP_MULT if is_beast else (SERPENT_HP_MULT if is_serpent else (MINOTAUR_HP_MULT if is_minotaur else (TANK_HP_MULT if is_tank else 1.0))))
			var speed_roll := spawn_rng.randf_range(0.85,1.15)
			var speed_mult := REAPER_SPEED_MULT if is_reaper else (BEAST_SPEED_MULT if is_beast else (SERPENT_SPEED_MULT if is_serpent else (MINOTAUR_SPEED_MULT if is_minotaur else (TANK_SPEED_MULT if is_tank else 1.0))))
			var hp := ZOMBIE_HP_BASE * pow(ZOMBIE_HP_GROWTH, wave - 1) * hp_mult
			var lane := next_spawn_lane()
			var start_y := spawn_rng.randf_range(535.0,629.0) if lane == 1 else spawn_rng.randf_range(630.0,755.0)
			enemies.append({"pos": Vector2(1900,start_y), "start_y": start_y, "lane": lane, "hp": hp, "max_hp": hp, "speed": minf(ZOMBIE_SPEED_BASE * pow(ZOMBIE_SPEED_GROWTH, wave - 1), ZOMBIE_SPEED_MAX) * speed_roll * speed_mult, "attack": 0.0, "animation": "Walk", "anim_time": 0.0})
			enemies.back()["kind"] = boss_kind if is_boss else ZOMBIES[spawn_rng.randi_range(0,ZOMBIES.size()-1)]
			if is_reaper or is_beast:
				enemies.back().merge({"protect_time": 0.0, "jump_time": 0.0, "hurt_time": 0.0, "hurt_cooldown": 0.0, "run_time": 0.0, "charge_time": 0.0, "did_charge": false, "ability_clock": 0.0, "run_clock": 0.0, "strike_pending": false, "charge_ready": false, "boss_scale": REAPER_SCALE if is_reaper else BEAST_SCALE})
			elif is_serpent:
				enemies.back().merge({"hurt_time": 0.0, "hurt_cooldown": 0.0, "run_time": 0.0, "run_clock": 0.0, "special_clock": 0.0, "special_time": 0.0, "special_hit": false, "strike_pending": false, "boss_scale": SERPENT_SCALE})
			elif is_minotaur:
				enemies.back().merge({"hurt_time": 0.0, "hurt_cooldown": 0.0, "strike_pending": false, "boss_scale": MINOTAUR_SCALE})
			if is_tank:
				enemies.back()["tank"] = true
			if speed_roll >= FAST_MIN_FACTOR and not is_tank and not is_boss:
				enemies.back()["fast"] = true
			if is_boss:
				enemies.back()["boss"] = true
				boss_pending = false
				message.text = "O Guardião Ossudo chegou! Ele corre, protege-se e ataca com a espada." if is_reaper else ("A Fera Selvagem chegou! Cuidado com os saltos e investidas." if is_beast else ("A Rainha Serpente chegou! Cuidado com a lentidão." if is_serpent else "O Minotauro chegou! É lento, mas seus golpes são brutais."))
			remaining -= 1
			spawn_clock = maxf(SPAWN_INTERVAL_MIN, SPAWN_INTERVAL_BASE - (wave - 1) * SPAWN_INTERVAL_DROP) * spawn_rng.randf_range(0.55,1.45)
	for enemy in enemies:
		if enemy.hp <= 0:
			continue
		enemy.anim_time += delta
		var lane: int = enemy.get("lane", 0)
		var melee_slot: int = LANE_MELEE_SLOTS[lane]
		var melee_present: bool = heroes[melee_slot].level > 0 and heroes[melee_slot].hp > 0 and enemy.pos.x >= SLOTS[melee_slot].x
		var stop_x: float = SLOTS[melee_slot].x + 60.0 if melee_present else LANE_ENDS[lane].x
		if enemy.get("kind", "") in [BOSS_KIND, BEAST_KIND]:
			update_special_boss(enemy, delta, stop_x, melee_present, melee_slot, lane)
			continue
		if enemy.get("kind", "") == SERPENT_KIND:
			update_serpent(enemy, delta, stop_x, melee_present, melee_slot, lane)
			continue
		if enemy.get("kind", "") == MINOTAUR_KIND:
			update_minotaur(enemy, delta, stop_x, melee_present, melee_slot, lane)
			continue
		if enemy.pos.x > stop_x:
			if enemy.animation != "Walk":
				enemy.animation = "Walk"
				enemy.anim_time = 0.0
			var previous_x: float = enemy.pos.x
			enemy.pos.x = maxf(stop_x, enemy.pos.x - enemy.speed * ZOMBIE_MOVE_SPEED * delta)
			var progress := (previous_x - float(enemy.pos.x)) / (previous_x - stop_x)
			enemy.pos.y = lerpf(float(enemy.pos.y), LANE_ENDS[lane].y, progress)
		else:
			if not enemy.animation.begins_with("Attack"):
				enemy.animation = attack_animation(enemy.get("kind","zombie_1"))
				enemy.anim_time = 0.0
				enemy.attack = 0.48
			enemy.attack -= delta
			if enemy.attack <= 0:
				if melee_present:
					damage_melee(melee_slot, ENEMY_MELEE_DAMAGE * (BOSS_DAMAGE_MULT if enemy.get("boss", false) else 1.0))
				else:
					health -= int(8 * (BOSS_DAMAGE_MULT if enemy.get("boss", false) else 1.0))
				enemy.attack = 1.2
			if enemy.anim_time >= animation_duration(enemy.get("kind","zombie_1"), enemy.animation, 8.0):
				enemy.animation = attack_animation(enemy.get("kind","zombie_1"))
				enemy.anim_time = 0.0
	for i in range(SLOTS.size()):
		var hero: Dictionary = heroes[i]
		if hero.level == 0:
			continue
		var slow_factor := 0.65 if hero.get("slow_time", 0.0) > 0.0 else 1.0
		hero.slow_time = maxf(0.0, float(hero.get("slow_time", 0.0)) - delta)
		hero.anim_time += delta * slow_factor
		if hero.animation == "Dead":
			if hero.anim_time >= animation_duration(hero.kind,"Dead",5.0) + 0.6:
				hero.level = 0
				hero.animation = "Idle"
				hero.anim_time = 0.0
			continue
		if i >= 4 and hero.animation != "Idle" and hero.anim_time >= animation_duration(hero.kind, hero.animation):
			hero.animation = "Idle"
			hero.anim_time = 0.0
		hero.cooldown -= delta * slow_factor
		var fire_rate: float = 1.0 + 0.15 * hero.upgrades.fire_rate if i < 4 else 1.0
		var target = null
		var limit: float = hero_range(hero.kind) * (1.0 + 0.15 * hero.upgrades.range)
		for enemy in enemies:
			if i >= 4 and LANE_MELEE_SLOTS[int(enemy.get("lane", 0))] != i:
				continue
			if enemy.hp > 0 and enemy.pos.distance_to(SLOTS[i]) < limit:
				if target == null or enemy.pos.x < target.pos.x:
					target = enemy
		if hero.kind == "gangster_3":
			hero.aimed = target != null
		if i < 4 and target == null and hero.animation == "Shot" and hero.anim_time >= animation_duration(hero.kind,"Shot") / fire_rate:
			hero.animation = "Idle"
			hero.anim_time = 0.0
		if hero.cooldown > 0:
			continue
		if target != null:
			var special: bool = hero.kind in SPECIAL_RANGED
			if not special:
				damage_enemy(target, hero_damage(hero.kind) * (1 + hero.upgrades.attack))
			hero.animation = attack_animation(hero.kind)
			hero.cooldown = maxf((0.7 if i >= 4 else 0.55) / HERO_ATTACK_SPEED, animation_duration(hero.kind, hero.animation)) / fire_rate
			hero.anim_time = 0.0
			var release_frame: int = CASTS[hero.kind].release if special else (FLASH_DELAY_FRAMES[hero.kind] if i < 4 else 0)
			var flash_delay: float = float(release_frame)/(10.0*HERO_ATTACK_SPEED*fire_rate)
			if flash_delay <= 0.0:
				AudioManager.play_hero_attack(hero.kind)
			else:
				get_tree().create_timer(flash_delay).timeout.connect(AudioManager.play_hero_attack.bind(hero.kind))
			var origin: Vector2 = muzzle_position(i,flash_delay*fire_rate) if i < 4 else SLOTS[i]+Vector2(0,-35)*defender_scale(i)
			var destination: Vector2 = target.pos-Vector2(0,45)*perspective_scale(target.pos.y)
			var flight := clampf(origin.distance_to(destination)/5000.0,0.06,0.18) if i < 4 else 0.0
			if special:
				flight = clampf(origin.distance_to(destination)/1800.0,0.12,0.55)
			var impact_duration := float(CASTS[hero.kind].impact_frames)/14.0 if special else 0.10
			var lifetime: float = flash_delay+flight+maxf(0.1,impact_duration)
			shots.append({"from":origin,"to":destination,"life":lifetime,"duration":lifetime,"delay":flash_delay,"flight":flight,"melee":i>=4})
			if special:
				shots.back().merge({"kind":hero.kind,"target":target,"damage":hero_damage(hero.kind)*(1 + hero.upgrades.attack),"impacted":false,"scale":defender_scale(i)*1.4})
	for i in range(enemies.size()-1,-1,-1):
		if enemies[i].hp <= 0:
			corpses.append({"pos": enemies[i].pos, "animation": "Dead", "anim_time": 0.0})
			corpses.back()["kind"] = enemies[i].get("kind", "zombie_1")
			corpses.back()["boss"] = enemies[i].get("boss", false)
			corpses.back()["boss_scale"] = enemies[i].get("boss_scale", BOSS_SCALE)
			corpses.back()["tank"] = enemies[i].get("tank", false)
			var reward: int = BOSS_REWARD if enemies[i].get("boss", false) else int(ZOMBIE_REWARDS.get(corpses.back()["kind"], DEFAULT_REWARD) * (TANK_REWARD_MULT if enemies[i].get("tank", false) else 1.0))
			spawn_money_popup(enemies[i].pos, reward)
			monsters_killed += 1
			money += reward
			enemies.remove_at(i)
	if health <= 0:
		health = 0
		ended = true
		active = false
		recruit_panel.hide()
		merchant.shop.hide()
		var description: Label = game_over_layer.get_meta("description")
		description.text = "Onda alcançada: %d\nMonstros eliminados: %d\nOndas concluídas: %d" % [wave, monsters_killed, maxi(0, wave - 1)]
		game_over_layer.show()
		message.text = "A base caiu."
	elif active and remaining == 0 and enemies.is_empty():
		active = false
		money += WAVE_BONUS
		health = 100
		for hero in heroes:
			if hero.level > 0 and hero.hp > 0:
				hero.hp = hero.max_hp
		message.text = "Onda concluída! +$%d. Base reparada e defensores sobreviventes curados." % WAVE_BONUS
		next_wave_timer = NEXT_WAVE_DELAY
	update_hud()
	queue_redraw()

func spawn_money_popup(pos: Vector2, amount: int) -> void:
	var label := Label.new()
	label.text = "+$%d" % amount
	label.position = pos - Vector2(28, 100)
	label.z_index = 20
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 28)
	label.add_theme_color_override("font_color", Color("ffd35a"))
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	label.add_theme_constant_override("outline_size", 8)
	add_child(label)
	var tween := create_tween()
	tween.tween_property(label, "position:y", label.position.y - 70.0, 1.0)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.5).set_delay(0.5)
	tween.tween_callback(label.queue_free)

func update_hud() -> void:
	wave_indicator.set_wave(wave)
	base_health_bar.set_health(health)
	if money_label != null:
		money_label.text = "%d" % money
		income_label.text = ("+%d por segundo" % int(INCOME_AMOUNT / INCOME_INTERVAL)) if wave >= 1 else "renda começa na onda 1"
	status_label.text = "NÚCLEO DA RUPTURA   |   Base: %d/100   |   Recursos: $%d   |   Onda: %d   |   Inimigos: %d" % [health,money,wave,enemies.size()+remaining]
	wave_button.disabled = active or ended

func draw_person(pos: Vector2, tint: Color, melee: bool = false) -> void:
	draw_rect(Rect2(pos+Vector2(-13,-47),Vector2(26,29)),tint)
	draw_rect(Rect2(pos+Vector2(-10,-65),Vector2(20,18)),Color("c5b394"))
	draw_rect(Rect2(pos+Vector2(-12,-70),Vector2(24,8)),tint.darkened(0.3))
	draw_rect(Rect2(pos+Vector2(-12,-18),Vector2(9,18)),Color("242c33"))
	draw_rect(Rect2(pos+Vector2(3,-18),Vector2(9,18)),Color("242c33"))
	if melee:
		draw_rect(Rect2(pos+Vector2(17,-56),Vector2(6,37)),Color("d7e0db"))
	else:
		draw_rect(Rect2(pos+Vector2(10,-40),Vector2(25,7)),Color("242c33"))

func prepare_enemy_health_bar() -> void:
	var textures := prepare_actor_health_bar("res://assets/ui/enemy_health.png", false)
	enemy_health_empty = textures[0]
	enemy_health_fill = textures[1]

func prepare_actor_health_bar(path: String, green: bool) -> Array:
	var source: Texture2D = load(path)
	var empty := source.get_image().get_region(Rect2i(6,10,116,7))
	var fill := Image.create(116,7,false,Image.FORMAT_RGBA8)
	for y in range(7):
		for x in range(116):
			var color := empty.get_pixel(x,y)
			var interior := color.g > color.r * 2.0 and color.g > color.b * 2.0 if green else color.b > color.r * 1.4 and color.b > color.g * 2.0
			if color.a > 0.0 and interior:
				fill.set_pixel(x,y,color)
				empty.set_pixel(x,y,Color("192b1c") if green else Color("241a30"))
	return [ImageTexture.create_from_image(empty),ImageTexture.create_from_image(fill)]

func draw_enemy_health(enemy: Dictionary, depth: float) -> void:
	var height: float = enemy_bar_heights[enemy.get("kind","zombie_1")]
	if enemy.get("boss", false):
		depth *= float(enemy.get("boss_scale", BOSS_SCALE))
	elif enemy.get("tank", false):
		depth *= TANK_SCALE
	var origin: Vector2 = enemy.pos + Vector2(-38,-height)*depth
	draw_actor_health(origin,depth,enemy.hp,enemy.max_hp,enemy_health_empty,enemy_health_fill)

func draw_actor_health(origin: Vector2, depth: float, hp: float, max_hp: float, empty: Texture2D, fill: Texture2D) -> void:
	var size := Vector2(76,7)*depth
	draw_texture_rect(empty,Rect2(origin,size),false)
	var ratio := clampf(hp/maxf(1.0,max_hp),0.0,1.0)
	# Keep the pointed frame intact while clipping only the colored interior.
	var width := 112.0*ratio
	if width > 0.0:
		draw_texture_rect_region(fill,Rect2(origin+Vector2(2.0/116.0*size.x,0),Vector2(width/116.0*size.x,size.y)),Rect2(2,0,width,7))

# Versão toda branca (mesmo formato) de uma folha de sprites, criada uma vez e guardada.
func white_texture(kind: String, animation: String) -> Texture2D:
	var key := kind + "/" + animation
	if not white_textures.has(key):
		var source: Image = actor_textures[kind][animation].get_image()
		source.convert(Image.FORMAT_RGBA8)
		var solid := Image.create(source.get_width(), source.get_height(), false, Image.FORMAT_RGBA8)
		solid.fill(Color.WHITE)
		var white := Image.create(source.get_width(), source.get_height(), false, Image.FORMAT_RGBA8)
		white.fill(Color(1, 1, 1, 0))
		white.blit_rect_mask(solid, source, Rect2i(Vector2i.ZERO, source.get_size()), Vector2i.ZERO)
		white_textures[key] = ImageTexture.create_from_image(white)
	return white_textures[key]

func load_enemy_icons() -> void:
	icon_tank = prepare_icon("res://assets/ui/icons/icon_01.png")
	icon_fast = prepare_icon("res://assets/ui/icons/icon_02.png")
	icon_boss = prepare_icon("res://assets/ui/icons/icon_03.png")

# Reduz o ícone uma vez (com suavização) para ele não ficar serrilhado no jogo.
func prepare_icon(path: String) -> ImageTexture:
	var image: Image = (load(path) as Texture2D).get_image()
	image.convert(Image.FORMAT_RGBA8)
	var target_w := int(round(image.get_width() * float(ICON_PX) / image.get_height()))
	image.resize(target_w, ICON_PX, Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(image)

# Ícone acima da barra de vida: boss, tanque ou rápido.
func draw_enemy_icon(enemy: Dictionary, depth: float) -> void:
	var boss: bool = enemy.get("boss", false)
	var tank: bool = enemy.get("tank", false)
	var texture: Texture2D = icon_boss if boss else (icon_tank if tank else (icon_fast if enemy.get("fast", false) else null))
	if texture == null:
		return
	var bar_depth := depth * (float(enemy.get("boss_scale", BOSS_SCALE)) if boss else (TANK_SCALE if tank else 1.0))
	var height: float = enemy_bar_heights[enemy.get("kind", "zombie_1")]
	var icon_h := (50.0 if boss else 36.0) * depth
	var icon_w := icon_h * texture.get_width() / texture.get_height()
	var bottom: Vector2 = enemy.pos + Vector2(0, -height * bar_depth - 3.0 * depth)
	draw_texture_rect(texture, Rect2(bottom - Vector2(icon_w / 2.0, icon_h), Vector2(icon_w, icon_h)), false)

func draw_zombie(zombie: Dictionary) -> void:
	var boss: bool = zombie.get("boss", false)
	var tank: bool = zombie.get("tank", false)
	var size_mult := float(zombie.get("boss_scale", BOSS_SCALE)) if boss else (TANK_SCALE if tank else 1.0)
	var flash := 0.0
	if tank and zombie.has("hp"):
		# pulso suave: vai de 0 até TANK_FLASH_MAX e volta, sem corte brusco
		flash = TANK_FLASH_MAX * (0.5 - 0.5 * cos(Time.get_ticks_msec() / 1000.0 * TANK_BLINK_HZ * TAU))
	draw_actor(zombie.get("kind","zombie_1"), zombie.animation, zombie.anim_time, zombie.pos, true, perspective_scale(zombie.pos.y) * size_mult, BOSS_TINT if boss and zombie.get("kind", "") not in [BOSS_KIND, BEAST_KIND, SERPENT_KIND, MINOTAUR_KIND] else Color.WHITE, flash)

func draw_soldier(index: int) -> void:
	var hero: Dictionary = heroes[index]
	var speed: float = 1.0 + 0.15 * hero.upgrades.fire_rate if index < 4 else 1.0
	draw_actor(hero.kind, hero.animation, hero.anim_time * speed, SLOTS[index], false, defender_scale(index), Color.WHITE, 0.0, hero.get("aimed", false))

func defender_scale(index: int) -> float:
	# Tower floors differ in elevation, not in distance from the camera.
	return perspective_scale(SLOTS[index].y) if index >= 4 else CHARACTER_SCALE

func perspective_scale(ground_y: float) -> float:
	return CHARACTER_SCALE * lerpf(0.78,1.20,clampf(inverse_lerp(535.0,755.0,ground_y),0.0,1.0))

func draw_actor(kind: String, animation: String, time: float, pos: Vector2, mirrored: bool, depth: float = 1.0, tint: Color = Color.WHITE, flash: float = 0.0, aimed: bool = false) -> void:
	var texture: Texture2D = actor_textures[kind][animation]
	var cell := texture.get_height()
	var frame_count := int(texture.get_width() / cell)
	var fps := 8.0 if mirrored else (7.0 if animation in ["Idle", "Idle_2"] else 10.0)
	if animation == "Dead":
		fps = 5.0
	elif animation == "Walk":
		fps *= ZOMBIE_MOVE_SPEED
	elif kind in RANGED + MELEE and animation != "Idle":
		fps *= HERO_ATTACK_SPEED
	var frame := int(time * fps)
	frame = frame % frame_count if animation in ["Walk", "Idle", "Idle_2", "Run"] else mini(frame,frame_count-1)
	if kind == "gangster_3" and animation == "Idle":
		frame = 5 if aimed else 0 # Keep the pistol raised while an enemy is in range.
	if kind in RANGED and animation == "Shot":
		frame = ranged_shot_frame(kind,time)
	# Both 96px and 128px sheets use square cells, anchored at the feet.
	var scale_factor := 192.0 / cell * depth
	draw_set_transform(pos,0.0,Vector2(depth,depth*0.3))
	draw_circle(Vector2.ZERO,19.0,Color(0.05,0.06,0.07,0.25))
	draw_set_transform(pos, 0.0, Vector2(-scale_factor if mirrored else scale_factor,scale_factor))
	draw_texture_rect_region(texture, Rect2(-actor_anchors[kind],Vector2(cell,cell)), Rect2(frame*cell,0,cell,cell), tint)
	if flash > 0.0:
		# silhueta branca por cima do sprite = efeito de piscar
		draw_texture_rect_region(white_texture(kind, animation), Rect2(-actor_anchors[kind],Vector2(cell,cell)), Rect2(frame*cell,0,cell,cell), Color(1,1,1,flash))
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	for i in range(SLOTS.size()):
		if heroes[i].level == 0:
			var icon_size := recruit_icon.get_size() * (68.0 / recruit_icon.get_height())
			draw_texture_rect(recruit_icon,Rect2(RECRUIT_POINTS[i]-icon_size/2.0,icon_size),false,Color(1,1,1,0.5))
		if heroes[i].level > 0 and i < 4:
			draw_soldier(i)
	var ground_actors: Array = []
	for i in [4,5]:
		if heroes[i].level > 0:
			ground_actors.append({"pos":SLOTS[i],"hero_index":i})
	ground_actors.append_array(corpses)
	ground_actors.append_array(enemies)
	ground_actors.sort_custom(func(a,b): return a.pos.y < b.pos.y)
	for actor in ground_actors:
		var depth := perspective_scale(actor.pos.y)
		if actor.has("hero_index"):
			var index: int = actor.hero_index
			draw_soldier(index)
			if heroes[index].animation == "Dead":
				continue
			draw_actor_health(actor.pos+Vector2(-38,-124)*depth,depth,heroes[index].hp,heroes[index].max_hp,melee_health_textures[0],melee_health_textures[1])
		else:
			draw_zombie(actor)
			if actor.has("hp"):
				draw_enemy_health(actor,depth)
				draw_enemy_icon(actor,depth)
	for shot in shots:
		draw_shot_effect(shot)
	if hover_hero_slot >= 0 and hover_hero_slot < 4 and heroes[hover_hero_slot].level > 0:
		var reach: float = hero_range(heroes[hover_hero_slot].kind) * (1.0 + 0.15 * heroes[hover_hero_slot].upgrades.range)
		draw_circle(SLOTS[hover_hero_slot], reach, Color(1.0, 0.85, 0.4, 0.07))
		draw_arc(SLOTS[hover_hero_slot], reach, 0.0, TAU, 128, Color(1.0, 0.85, 0.4, 0.6), 3.0)

func draw_shot_effect(shot: Dictionary) -> void:
	var age: float = shot.duration-shot.life-shot.delay
	if age < 0.0:
		return
	if shot.has("kind"):
		draw_special_projectile(shot,age)
		return
	if age < shot.flight:
		# A short fast projectile, never a line joining the gun to the target.
		var direction: Vector2 = (shot.to-shot.from).normalized()
		var tip: Vector2 = shot.from.lerp(shot.to,age/shot.flight)
		var length := minf(16.0,tip.distance_to(shot.from))
		var tail := tip-direction*length
		draw_line(tail,tip,Color("252a30"),6.0)
		draw_line(tail,tip,Color("f4f7ff"),3.0)
	else:
		var progress := clampf((age-shot.flight)/0.10,0.0,1.0)
		var tint := Color(0.94,0.96,1.0,1.0-progress)
		for n in range(4):
			var direction := Vector2.RIGHT.rotated(n*TAU/4.0+0.4)
			var point: Vector2 = shot.to+direction*(2.0+progress*8.0)
			draw_line(point,point+direction*4.0,Color(0.12,0.14,0.17,1.0-progress),5.0)
			draw_line(point,point+direction*4.0,tint,3.0)

func draw_special_projectile(shot: Dictionary, age: float) -> void:
	var config: Dictionary = CASTS[shot.kind]
	var frame: int
	var pos: Vector2
	if age < shot.flight:
		frame = int(age*14.0)%int(config.travel_frames)
		pos = shot.from.lerp(shot.to,age/shot.flight)
	else:
		var impact_frame := int((age-shot.flight)*14.0)
		if impact_frame >= config.impact_frames:
			return
		frame = int(config.travel_frames)+impact_frame
		pos = shot.to
	var cell: Vector2 = config.cell
	var rotation: float = (shot.to-shot.from).angle()
	draw_set_transform(pos,rotation,Vector2.ONE*float(shot.scale))
	draw_texture_rect_region(projectile_textures[shot.kind],Rect2(-cell/2.0,cell),Rect2(Vector2(frame*cell.x,0),cell))
	draw_set_transform(Vector2.ZERO)
