class_name RescueSummaryUI
extends ColorRect

## Screen shown at the end of a run to summarize rescued (unlocked) cards.

signal closed

@onready var achievements_container: VBoxContainer = %AchievementsList
@onready var cards_container: HBoxContainer = %RescuedCards
@onready var close_btn: Button = %CloseButton

const CARD_SCENE = preload("res://scenes/cards/card_visual.tscn")

var session_achievements: Array[Dictionary] = []

func _ready() -> void:
	visible = false
	modulate.a = 0

func show_summary(achievements: Array[Dictionary]) -> void:
	session_achievements = achievements
	
	# Clear previous
	for child in achievements_container.get_children(): child.queue_free()
	for child in cards_container.get_children(): child.queue_free()
	
	if achievements.is_empty():
		emit_signal("closed")
		return
	
	for ach in achievements:
		var label = Label.new()
		label.text = "★ " + ach.title
		label.add_theme_color_override("font_color", Color("#C8A84B"))
		achievements_container.add_child(label)
		
		for card_id in ach.unlocked_cards:
			var card_data = CardPoolManager.get_card(card_id)
			if card_data:
				var card_inst = CARD_SCENE.instantiate()
				cards_container.add_child(card_inst)
				card_inst.card_data = card_data
				card_inst.view_mode = CardVisual.ViewMode.REWARD
				card_inst.custom_minimum_size = Vector2(200, 280)
				card_inst.scale = Vector2(0.8, 0.8)
	
	_animate_in()

func _animate_in() -> void:
	visible = true
	var tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
	tween.tween_property(self, "modulate:a", 1.0, 0.5)

func _on_close_button_pressed() -> void:
	var tween = create_tween().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	tween.tween_callback(func(): 
		visible = false
		closed.emit()
	)
