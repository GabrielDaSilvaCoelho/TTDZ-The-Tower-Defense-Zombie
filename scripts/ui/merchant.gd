extends Node2D
var game
var actor: AnimatedSprite2D
var aura: AnimatedSprite2D
var shop: PanelContainer
var choices: VBoxContainer
var upgrading := false
const DESCRIPTIONS = {
	"soldier_1": "Soldado versátil, cobre as duas rotas de longe.",
	"soldier_2": "Atirador treinado, com dano equilibrado.",
	"soldier_3": "Soldado de elite, causa mais dano por disparo.",
	"gangster_1": "Pistoleiro ágil para defesa à distância.",
	"gangster_3": "Pistoleiro experiente, dispara com precisão.",
	"fire_wizard": "Mago que lança projéteis de fogo.",
	"lightning_mage": "Mago que ataca com energia elétrica.",
	"wanderer": "Conjurador de esferas mágicas.",
	"kitsune": "Defensora mística com chamas azuis.",
	"samurai_archer": "Arqueiro que ataca com flechas.",
	"knight": "Combatente resistente que bloqueia a rota.",
	"samurai": "Espadachim corpo a corpo de alto dano.",
	"brawler": "Lutador que segura os zumbis de perto."
}

func _ready() -> void:
	actor = AnimatedSprite2D.new()
	actor.sprite_frames = SpriteFrames.new()
	for animation in ["Idle", "Idle_2", "Idle_3", "Dialogue", "Approval"]:
		var sheet: Texture2D = load("res://assets/npc/merchant/%s.png" % animation)
		actor.sprite_frames.add_animation(animation)
		actor.sprite_frames.set_animation_speed(animation, 8.0)
		actor.sprite_frames.set_animation_loop(animation, animation == "Idle" or animation == "Approval")
		for frame in range(sheet.get_width() / 128):
			var tex := AtlasTexture.new()
			tex.atlas = sheet
			tex.region = Rect2(frame * 128, 0, 128, 128)
			actor.sprite_frames.add_frame(animation, tex)
	actor.position = Vector2(255, 710) - Vector2(0, 64) * 1.95
	actor.scale = Vector2.ONE * 1.95
	actor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	aura = AnimatedSprite2D.new()
	aura.sprite_frames = actor.sprite_frames
	aura.position = actor.position
	aura.scale = actor.scale * 1.025
	aura.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var aura_material := ShaderMaterial.new()
	aura_material.shader = preload("res://shaders/ui/merchant_aura.gdshader")
	aura.material = aura_material
	aura.hide()
	add_child(aura)
	add_child(actor)
	actor.play("Idle")
	actor.animation_changed.connect(func(): aura.play(actor.animation))
	actor.frame_changed.connect(func(): aura.set_frame_and_progress(actor.frame, actor.frame_progress))
	actor.animation_finished.connect(func():
		if not shop.visible:
			actor.play("Idle")
	)
	var hit := Button.new()
	hit.position = Vector2(187, 550)
	hit.size = Vector2(140, 166)
	hit.flat = true
	hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	hit.mouse_entered.connect(aura.show)
	hit.mouse_exited.connect(aura.hide)
	hit.pressed.connect(open_shop)
	add_child(hit)
	shop = PanelContainer.new()
	shop.visibility_changed.connect(func():
		if shop.visible:
			actor.play("Approval")
		else:
			actor.play("Idle")
	)
	shop.position = Vector2(440, 150)
	shop.size = Vector2(960, 640)
	shop.z_index = 20
	shop.add_theme_stylebox_override("panel", game.make_box_style(Color("1c130b"), Color("c9964a"), 3, 8, 18))
	add_child(shop)
	var layout := VBoxContainer.new()
	shop.add_child(layout)
	var heading := Label.new()
	heading.text = "MERCADOR — RECRUTAR E EVOLUIR"
	heading.add_theme_font_size_override("font_size", 26)
	layout.add_child(heading)
	var tabs := HBoxContainer.new()
	layout.add_child(tabs)
	for title in ["Recrutar", "Evoluir", "Fechar"]:
		var button := Button.new()
		button.text = title
		game.style_button(button)
		tabs.add_child(button)
		if title == "Fechar":
			button.pressed.connect(shop.hide)
		else:
			button.pressed.connect(func(): upgrading = title == "Evoluir"; refresh())
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(910, 510)
	layout.add_child(scroll)
	choices = VBoxContainer.new()
	choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(choices)
	shop.hide()

func open_shop(evolve: bool = false) -> void:
	if game.ended:
		return
	game.recruit_panel.hide()
	game.selected_kind = ""
	upgrading = evolve
	refresh()
	shop.show()
	if not evolve:
		game.tutorial_event("shop")

func refresh() -> void:
	for child in choices.get_children():
		choices.remove_child(child)
		child.queue_free()
	if upgrading:
		for slot in range(game.heroes.size()):
			var hero: Dictionary = game.heroes[slot]
			if hero.level == 0 or hero.animation == "Dead":
				continue
			var heading := Label.new()
			heading.text = "%s • posição %d" % [game.HERO_NAMES[game.roster_kinds.find(hero.kind)], slot + 1]
			heading.add_theme_font_size_override("font_size", 23)
			choices.add_child(heading)
			var attributes: Array = ["attack", "health", "resistance"] if slot >= 4 else ["attack", "range", "fire_rate"]
			for attribute in attributes:
				var button := Button.new()
				var title: String = {"attack": "Ataque", "health": "Vida", "resistance": "Resistência", "range": "Alcance", "fire_rate": "Velocidade de tiro"}[attribute]
				var current: int = hero.upgrades[attribute]
				button.text = "%s • nível %d → %d • $%d" % [title, current, current + 1, game.upgrade_cost(hero.kind, current)]
				game.style_button(button)
				button.pressed.connect(func(): game.upgrade_hero(slot, attribute); actor.play("Approval"); refresh())
				choices.add_child(button)
		if choices.get_child_count() == 0:
			var empty := Label.new()
			empty.text = "Recrute e posicione um defensor para evoluir."
			choices.add_child(empty)
	else:
		for kind in game.roster_kinds:
			var button := Button.new()
			var role := "À distância" if kind in game.RANGED else "Corpo a corpo"
			button.text = "%s  •  $%d  •  %s\nDano: %d  •  %s" % [game.HERO_NAMES[game.roster_kinds.find(kind)], game.hero_cost(kind), role, game.HERO_STATS[kind]["damage"], DESCRIPTIONS[kind]]
			button.icon = game.roster_icon(kind)
			button.expand_icon = true
			button.add_theme_constant_override("icon_max_width", 96)
			button.custom_minimum_size.y = 112
			button.add_theme_font_size_override("font_size", 23)
			game.style_button(button)
			button.pressed.connect(func(): select_hero(kind))
			choices.add_child(button)

func select_hero(kind: String) -> void:
	if game.money < game.hero_cost(kind):
		game.show_warning("Moedas insuficientes: custa $%d." % game.hero_cost(kind))
		return
	game.selected_kind = kind
	game.tutorial_event("select")
	game.message.text = "Escolha uma posição vazia (%s). Esc cancela." % game.roster_positions_text(kind)
	actor.play("Approval")
	shop.hide()

func _unhandled_input(event: InputEvent) -> void:
	if shop.visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		shop.hide()
		get_viewport().set_input_as_handled()


