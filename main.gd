extends Node2D

const MAP = preload("res://assets/mapa.png")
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
var wave_lanes: Array[int] = []
var money := 150
var health := 100
var wave := 0
var remaining := 0
var spawn_clock := 0.0
var active := false
var ended := false
var status_label: Label
var wave_button: Button
var message: Label
var base_health_bar: Node2D
var wave_indicator: Node2D
var enemy_health_empty: ImageTexture
var enemy_health_fill: ImageTexture
var melee_health_textures: Array = []
var recruit_icon: AtlasTexture

func _ready() -> void:
	spawn_rng.randomize()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var recruit_art: Texture2D = load("res://assets/ui/recruit.png")
	recruit_icon = AtlasTexture.new()
	recruit_icon.atlas = recruit_art
	recruit_icon.region = recruit_art.get_image().get_used_rect()
	prepare_enemy_health_bar()
	melee_health_textures = prepare_actor_health_bar("res://assets/ui/melee_health.png", true)
	for animation in ["Walk", "Attack", "Dead"]:
		zombie_textures[animation] = load("res://assets/zombie_1/%s.png" % animation)
	for i in range(SLOTS.size()):
		heroes.append({"level": 0, "cooldown": 0.0, "animation": "Idle", "anim_time": 0.0, "hp": MELEE_HEALTH, "max_hp": MELEE_HEALTH})
	for soldier in range(1, 4):
		soldier_textures[soldier] = {}
		for animation in ["Idle", "Shot"]:
			soldier_textures[soldier][animation] = load("res://assets/soldier_%d/%s.png" % [soldier, animation])
	for kind in RANGED + MELEE + ZOMBIES:
		if kind in SPECIAL_RANGED:
			projectile_textures[kind] = load("res://assets/%s/Projectile.png" % kind)
		actor_textures[kind] = {}
		var animations: Array = ["Idle", "Shot"] if kind in RANGED else ["Idle", "Attack_1", "Attack_2", "Attack_3"]
		if kind in ZOMBIES:
			animations = ["Walk", "Dead", "Attack"] if kind.begins_with("zombie_") and kind not in ["zombie_man", "zombie_woman"] else ["Walk", "Dead", "Attack_1", "Attack_2", "Attack_3"]
		elif kind in MELEE:
			animations.append("Dead")
		for animation in animations:
			actor_textures[kind][animation] = load("res://assets/%s/%s.png" % [kind, animation])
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
		if kind in ZOMBIES:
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
	bar.color = Color("182127")
	add_child(bar)
	status_label = Label.new()
	status_label.position = Vector2(24,856)
	status_label.add_theme_font_size_override("font_size",26)
	add_child(status_label)
	message = Label.new()
	message.position = Vector2(24,902)
	message.add_theme_font_size_override("font_size",21)
	message.text = "Clique no + para recrutar $50 • no personagem para melhorar $40 • melee nas duas posições da rua"
	add_child(message)
	wave_button = Button.new()
	wave_button.text = "Iniciar onda [Espaço]"
	wave_button.position = Vector2(1330,868)
	wave_button.size = Vector2(300,64)
	wave_button.pressed.connect(start_wave)
	add_child(wave_button)
	var restart := Button.new()
	restart.text = "Reiniciar"
	restart.position = Vector2(1650,868)
	restart.size = Vector2(180,64)
	restart.pressed.connect(func(): get_tree().reload_current_scene())
	add_child(restart)
	recruit_panel = PanelContainer.new()
	recruit_panel.position = Vector2(740,220)
	recruit_panel.custom_minimum_size = Vector2(380,0)
	recruit_panel.hide()
	add_child(recruit_panel)
	recruit_choices = VBoxContainer.new()
	recruit_panel.add_child(recruit_choices)
	base_health_bar = preload("res://base_health_bar.gd").new()
	base_health_bar.position = Vector2(1215,45)
	add_child(base_health_bar)
	wave_indicator = preload("res://wave_indicator.gd").new()
	wave_indicator.position = Vector2(1645,675)
	add_child(wave_indicator)
	update_hud()

func show_recruitment(slot: int) -> void:
	selected_slot = slot
	for child in recruit_choices.get_children():
		recruit_choices.remove_child(child)
		child.queue_free()
	var title := Label.new()
	title.text = "   Posição %d — recrutar por $50" % (slot + 1)
	title.add_theme_font_size_override("font_size",24)
	recruit_choices.add_child(title)
	var options: Array = RANGED if slot < 4 else MELEE
	for kind in options:
		var button := Button.new()
		button.text = HERO_NAMES[(RANGED + MELEE).find(kind)]
		button.custom_minimum_size = Vector2(360,48)
		button.pressed.connect(recruit.bind(slot, kind))
		recruit_choices.add_child(button)
	var cancel := Button.new()
	cancel.text = "Cancelar"
	cancel.pressed.connect(recruit_panel.hide)
	recruit_choices.add_child(cancel)
	recruit_panel.show()

func recruit(slot: int, kind: String) -> void:
	if ended or slot < 0 or slot >= heroes.size():
		return
	var options: Array = RANGED if slot < 4 else MELEE
	if kind not in options or heroes[slot].level > 0:
		return
	if money < 50:
		message.text = "Recursos insuficientes para recrutar."
		return
	money -= 50
	heroes[slot].kind = kind
	heroes[slot].level = 1
	heroes[slot].hp = MELEE_HEALTH
	heroes[slot].max_hp = MELEE_HEALTH
	heroes[slot].animation = "Idle"
	heroes[slot].anim_time = 0.0
	heroes[slot].cooldown = 0.0
	recruit_panel.hide()
	message.text = "%s recrutado na posição %d." % [HERO_NAMES[(RANGED + MELEE).find(kind)], slot+1]
	update_hud()
	queue_redraw()

func damage_melee(slot: int, amount: float) -> void:
	var hero: Dictionary = heroes[slot]
	if hero.level == 0 or hero.hp <= 0:
		return
	hero.hp = maxf(0.0,hero.hp-amount)
	if hero.hp == 0:
		hero.animation = "Dead"
		hero.anim_time = 0.0
		message.text = "O defensor da posição %d caiu! Os zumbis avançam para atacar a torre." % (slot+1)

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
		return
	wave += 1
	remaining = 5 + wave * 2
	wave_lanes.clear()
	active = true
	spawn_clock = 0.1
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

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		start_wave()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not ended:
		if recruit_panel.visible:
			return
		var mouse := get_global_mouse_position()
		for i in range(SLOTS.size()):
			var depth := defender_scale(i)
			var actor_hitbox := Rect2(SLOTS[i] - Vector2(45,110)*depth, Vector2(100,115)*depth)
			var empty_hit: bool = heroes[i].level == 0 and mouse.distance_to(RECRUIT_POINTS[i]) < 40
			var occupied_hit: bool = heroes[i].level > 0 and (actor_hitbox.has_point(mouse) or mouse.distance_to(SLOTS[i]) < 48)
			if empty_hit or occupied_hit:
				if heroes[i].animation == "Dead":
					message.text = "Aguarde a animação de morte para recrutar nesta posição."
					return
				if heroes[i].level == 0:
					show_recruitment(i)
					return
				var cost: int = 50 if heroes[i].level == 0 else 40
				if heroes[i].level >= 3:
					message.text = "Defensor já está no nível máximo (3)."
				elif money >= cost:
					money -= cost
					heroes[i].level += 1
					if i >= 4:
						heroes[i].max_hp += MELEE_HEALTH_PER_LEVEL
						heroes[i].hp += MELEE_HEALTH_PER_LEVEL
					message.text = "Defensor %d no nível %d." % [i+1, heroes[i].level]
				else:
					message.text = "Recursos insuficientes. Elimine inimigos para ganhar mais."
				update_hud()
				return

func _process(delta: float) -> void:
	if ended:
		return
	for shot in shots:
		shot.life -= delta
		if shot.has("target") and not shot.impacted:
			if shot.target.hp > 0:
				shot.to = shot.target.pos-Vector2(0,45)*perspective_scale(shot.target.pos.y)
			if shot.duration-shot.life >= shot.delay+shot.flight:
				if shot.target.hp > 0:
					shot.target.hp -= shot.damage
				shot.impacted = true
	for corpse in corpses:
		corpse.anim_time += delta
	corpses = corpses.filter(func(c): return c.anim_time < 1.8)
	shots = shots.filter(func(s): return s.life > 0)
	if active:
		spawn_clock -= delta
		if remaining > 0 and spawn_clock <= 0:
			var hp := 36.0 + wave * 10.0
			var lane := next_spawn_lane()
			var start_y := spawn_rng.randf_range(535.0,629.0) if lane == 1 else spawn_rng.randf_range(630.0,755.0)
			enemies.append({"pos": Vector2(1900,start_y), "start_y": start_y, "lane": lane, "hp": hp, "max_hp": hp, "speed": (42.0 + wave*3.0) * spawn_rng.randf_range(0.85,1.15), "attack": 0.0, "animation": "Walk", "anim_time": 0.0})
			enemies.back()["kind"] = ZOMBIES[spawn_rng.randi_range(0,ZOMBIES.size()-1)]
			remaining -= 1
			spawn_clock = maxf(0.5,1.65-wave*0.08) * spawn_rng.randf_range(0.55,1.45)
	for enemy in enemies:
		if enemy.hp <= 0:
			continue
		enemy.anim_time += delta
		var lane: int = enemy.get("lane", 0)
		var melee_slot: int = LANE_MELEE_SLOTS[lane]
		var melee_present: bool = heroes[melee_slot].level > 0 and heroes[melee_slot].hp > 0 and enemy.pos.x >= SLOTS[melee_slot].x
		var stop_x: float = SLOTS[melee_slot].x + 60.0 if melee_present else LANE_ENDS[lane].x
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
					damage_melee(melee_slot, ENEMY_MELEE_DAMAGE)
				else:
					health -= 8
				enemy.attack = 1.2
			if enemy.anim_time >= animation_duration(enemy.get("kind","zombie_1"), enemy.animation, 8.0):
				enemy.animation = attack_animation(enemy.get("kind","zombie_1"))
				enemy.anim_time = 0.0
	for i in range(SLOTS.size()):
		var hero: Dictionary = heroes[i]
		if hero.level == 0:
			continue
		hero.anim_time += delta
		if hero.animation == "Dead":
			if hero.anim_time >= animation_duration(hero.kind,"Dead",5.0) + 0.6:
				hero.level = 0
				hero.animation = "Idle"
				hero.anim_time = 0.0
			continue
		if i >= 4 and hero.animation != "Idle" and hero.anim_time >= animation_duration(hero.kind, hero.animation):
			hero.animation = "Idle"
			hero.anim_time = 0.0
		hero.cooldown -= delta
		var target = null
		var limit := 125.0 if i >= 4 else 1500.0
		for enemy in enemies:
			if i >= 4 and LANE_MELEE_SLOTS[int(enemy.get("lane", 0))] != i:
				continue
			if enemy.hp > 0 and enemy.pos.distance_to(SLOTS[i]) < limit:
				if target == null or enemy.pos.x < target.pos.x:
					target = enemy
		if target == null and i < 4 and hero.animation == "Shot" and hero.anim_time >= animation_duration(hero.kind,"Shot"):
			hero.animation = "Idle"
			hero.anim_time = 0.0
		if hero.cooldown > 0:
			continue
		if target != null:
			var special: bool = hero.kind in SPECIAL_RANGED
			if not special:
				target.hp -= (18 if i >= 4 else 10) * hero.level
			hero.animation = attack_animation(hero.kind)
			hero.cooldown = maxf((0.7 if i >= 4 else 0.9) / HERO_ATTACK_SPEED, animation_duration(hero.kind, hero.animation))
			if hero.kind in GUNNERS:
				# Preserve the existing fire rate independently of the shorter animation.
				var sheet: Texture2D = actor_textures[hero.kind].Shot
				hero.cooldown = maxf(hero.cooldown,float(sheet.get_width())/sheet.get_height()/(10.0*HERO_ATTACK_SPEED))
			hero.anim_time = 0.0
			var release_frame: int = CASTS[hero.kind].release if special else (FLASH_DELAY_FRAMES[hero.kind] if i < 4 else 0)
			var flash_delay := float(release_frame)/(10.0*HERO_ATTACK_SPEED)
			var origin: Vector2 = muzzle_position(i,flash_delay) if i < 4 else SLOTS[i]+Vector2(0,-35)*defender_scale(i)
			var destination: Vector2 = target.pos-Vector2(0,45)*perspective_scale(target.pos.y)
			var flight := clampf(origin.distance_to(destination)/5000.0,0.06,0.18) if i < 4 else 0.0
			if special:
				flight = clampf(origin.distance_to(destination)/1800.0,0.12,0.55)
			var impact_duration := float(CASTS[hero.kind].impact_frames)/14.0 if special else 0.10
			var lifetime := flash_delay+flight+maxf(0.1,impact_duration)
			shots.append({"from":origin,"to":destination,"life":lifetime,"duration":lifetime,"delay":flash_delay,"flight":flight,"melee":i>=4})
			if special:
				shots.back().merge({"kind":hero.kind,"target":target,"damage":10*hero.level,"impacted":false,"scale":defender_scale(i)*1.4})
	for i in range(enemies.size()-1,-1,-1):
		if enemies[i].hp <= 0:
			corpses.append({"pos": enemies[i].pos, "animation": "Dead", "anim_time": 0.0})
			corpses.back()["kind"] = enemies[i].get("kind", "zombie_1")
			enemies.remove_at(i)
			money += 12
	if health <= 0:
		health = 0
		ended = true
		recruit_panel.hide()
		message.text = "A base caiu. Clique em Reiniciar para tentar outra estratégia."
	elif active and remaining == 0 and enemies.is_empty():
		active = false
		money += 45
		message.text = "Onda concluída! +$45. Reforce as posições antes do próximo ataque."
	update_hud()
	queue_redraw()

func update_hud() -> void:
	wave_indicator.set_wave(wave)
	base_health_bar.set_health(health)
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

func draw_zombie(zombie: Dictionary) -> void:
	draw_actor(zombie.get("kind","zombie_1"), zombie.animation, zombie.anim_time, zombie.pos, true, perspective_scale(zombie.pos.y))

func draw_soldier(index: int) -> void:
	var hero: Dictionary = heroes[index]
	draw_actor(hero.kind, hero.animation, hero.anim_time, SLOTS[index], false, defender_scale(index))

func defender_scale(index: int) -> float:
	# Tower floors differ in elevation, not in distance from the camera.
	return perspective_scale(SLOTS[index].y) if index >= 4 else CHARACTER_SCALE

func perspective_scale(ground_y: float) -> float:
	return CHARACTER_SCALE * lerpf(0.78,1.20,clampf(inverse_lerp(535.0,755.0,ground_y),0.0,1.0))

func draw_actor(kind: String, animation: String, time: float, pos: Vector2, mirrored: bool, depth: float = 1.0) -> void:
	var texture: Texture2D = actor_textures[kind][animation]
	var cell := texture.get_height()
	var frame_count := int(texture.get_width() / cell)
	var fps := 8.0 if mirrored else (7.0 if animation == "Idle" else 10.0)
	if animation == "Dead":
		fps = 5.0
	elif animation == "Walk":
		fps *= ZOMBIE_MOVE_SPEED
	elif kind in RANGED + MELEE and animation != "Idle":
		fps *= HERO_ATTACK_SPEED
	var frame := int(time * fps)
	frame = frame % frame_count if animation in ["Walk", "Idle"] else mini(frame,frame_count-1)
	if kind in RANGED and animation == "Shot":
		frame = ranged_shot_frame(kind,time)
	# Both 96px and 128px sheets use square cells, anchored at the feet.
	var scale_factor := 192.0 / cell * depth
	draw_set_transform(pos,0.0,Vector2(depth,depth*0.3))
	draw_circle(Vector2.ZERO,19.0,Color(0.05,0.06,0.07,0.25))
	draw_set_transform(pos, 0.0, Vector2(-scale_factor if mirrored else scale_factor,scale_factor))
	draw_texture_rect_region(texture, Rect2(-actor_anchors[kind],Vector2(cell,cell)), Rect2(frame*cell,0,cell,cell))
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	draw_texture_rect(MAP,Rect2(0,0,1860,846),false)
	for i in range(SLOTS.size()):
		var color := Color("6fd6bf") if i < 4 else Color("f0b75f")
		if heroes[i].level == 0:
			var icon_size := recruit_icon.get_size() * (68.0 / recruit_icon.get_height())
			draw_texture_rect(recruit_icon,Rect2(RECRUIT_POINTS[i]-icon_size/2.0,icon_size),false,Color(1,1,1,0.5))
		if heroes[i].level > 0 and i < 4:
			draw_soldier(i)
			for n in range(heroes[i].level):
				draw_rect(Rect2(SLOTS[i]+Vector2(-15+n*11,-112)*defender_scale(i),Vector2(7,5)*defender_scale(i)),color)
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
			for n in range(heroes[index].level):
				draw_rect(Rect2(actor.pos+Vector2(-15+n*11,-112)*depth,Vector2(7,5)*depth),Color("f0b75f"))
		else:
			draw_zombie(actor)
			if actor.has("hp"):
				draw_enemy_health(actor,depth)
	for shot in shots:
		draw_shot_effect(shot)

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
