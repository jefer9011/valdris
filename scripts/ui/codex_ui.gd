class_name CodexUI
extends ColorRect

## Gallery to show achievements, stats and rescued cards.

signal closed

@onready var stats_label: Label = %StatsLabel
@onready var achievements_container: VBoxContainer = %AchievementsList
@onready var cards_container: GridContainer = %RescuedCardsGrid
@onready var detail_overlay: ColorRect = %DetailOverlay
@onready var detail_container: CenterContainer = %DetailContainer

const CARD_SCENE = preload("res://scenes/cards/card_visual.tscn")

var _visibility_tween: Tween
var _detail_card_data: CardData = null

func _ready() -> void:
	visible = false
	modulate.a = 0
	detail_overlay.visible = false
	detail_overlay.gui_input.connect(_on_detail_overlay_gui_input)

func open() -> void:
	if not is_node_ready():
		await ready

	_update_content()
	_animate_in()

func _update_content() -> void:
	# 1. Update Stats
	var s = ProgressionManager.stats
	stats_label.text = "Enemigos Derrotados: %d\nDaño Total: %d\nEscudo Total: %d\nVeces en Locura: %d" % [
		s.enemies_killed, s.total_damage_dealt, s.total_block_gained, s.times_insane
	]
	
	# 2. Update Achievements
	for child in achievements_container.get_children(): child.queue_free()
	
	# Initial world achievements (could be moved to a resource)
	var all_possible = [
		{"id": "AC_MARTIR", "title": "Senda del Sufrimiento", "desc": "Pierde una partida."},
		{"id": "AC_BASTION", "title": "Bastión del Ziguratt", "desc": "Acumula 100 de escudo."},
		{"id": "AC_VERDUGO", "title": "Cosecha Impía", "desc": "Derrota a 15 enemigos."},
		{"id": "AC_DESCENSO", "title": "Abismo Dorado", "desc": "Llega a Locura 5 veces."},
		{"id": "AC_DEVOTO", "title": "Fe Inquebrantable", "desc": "Juega 50 cartas sagradas."}
	]
	
	for ach in all_possible:
		var hbox = HBoxContainer.new()
		var icon = Label.new()
		var is_unlocked = ProgressionManager.unlocked_achievements.has(ach.id)
		
		icon.text = " ★ " if is_unlocked else " ☆ "
		icon.add_theme_color_override("font_color", Color("#C8A84B") if is_unlocked else Color.GRAY)
		
		var text = Label.new()
		text.text = ach.title + ": " + ach.desc
		text.modulate.a = 1.0 if is_unlocked else 0.5
		
		hbox.add_child(icon)
		hbox.add_child(text)
		achievements_container.add_child(hbox)

	# 3. Update Cards
	for child in cards_container.get_children(): child.queue_free()
	
	# Show only unlocked cards (excluding starters for brevity or including all)
	for card_id in ProgressionManager.unlocked_cards:
		var data = CardPoolManager.get_card(card_id)
		if data:
			var card_inst = CARD_SCENE.instantiate()
			cards_container.add_child(card_inst)
			card_inst.card_data = data
			card_inst.view_mode = CardVisual.ViewMode.GRID
			card_inst.inspection_requested.connect(_show_card_detail)

func _animate_in() -> void:
	if is_instance_valid(_visibility_tween):
		_visibility_tween.kill()

	visible = true
	_visibility_tween = create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
	_visibility_tween.tween_property(self, "modulate:a", 1.0, 0.5)

func _on_close_pressed() -> void:
	if is_instance_valid(_visibility_tween):
		_visibility_tween.kill()

	_visibility_tween = create_tween().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	_visibility_tween.tween_property(self, "modulate:a", 0.0, 0.3)
	_visibility_tween.tween_callback(func(): 
		visible = false
		closed.emit()
	)

func _show_card_detail(card_node: CardVisual) -> void:
	if not is_instance_valid(card_node) or not is_instance_valid(card_node.card_data):
		return

	_detail_card_data = card_node.card_data
	for child in detail_container.get_children():
		child.queue_free()

	var detail_card = CARD_SCENE.instantiate()
	detail_container.add_child(detail_card)
	detail_card.card_data = _detail_card_data
	detail_card.view_mode = CardVisual.ViewMode.DETAIL
	detail_card.current_strength = 0
	detail_card.update_sanity_values(RunState.player_current_sanity, SanityManager.Threshold.DORADO)

	detail_overlay.visible = true
	detail_overlay.modulate.a = 0.0
	var tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
	tween.tween_property(detail_overlay, "modulate:a", 1.0, 0.18)

func _hide_card_detail() -> void:
	_detail_card_data = null
	var tween = create_tween().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(detail_overlay, "modulate:a", 0.0, 0.12)
	tween.tween_callback(func():
		detail_overlay.visible = false
		for child in detail_container.get_children():
			child.queue_free()
	)

func _on_detail_overlay_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT or event.button_index == MOUSE_BUTTON_RIGHT:
			_hide_card_detail()
			get_viewport().set_input_as_handled()
