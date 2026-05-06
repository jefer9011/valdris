class_name RescueSummaryUI
extends ColorRect

## Screen shown at the end of a run to summarize rescued (unlocked) cards.
## Displays achievements sequentially, one by one.

signal closed

@onready var achievement_title: Label = %AchievementTitle
@onready var achievement_feat: RichTextLabel = %AchievementFeat
@onready var cards_container: HBoxContainer = %RescuedCards
@onready var close_btn: Button = %CloseButton

const CARD_SCENE = preload("res://scenes/cards/card_visual.tscn")

var _queue: Array[Dictionary] = []
var _current_idx: int = -1

func _ready() -> void:
	visible = false
	modulate.a = 0

## Starts the summary flow with a list of achievements from the session.
func show_summary(achievements: Array[Dictionary]) -> void:
	_queue = achievements
	_current_idx = 0
	
	if _queue.is_empty():
		emit_signal("closed")
		return
	
	_display_current()
	_animate_in()

func _display_current() -> void:
	if _current_idx < 0 or _current_idx >= _queue.size():
		_finish()
		return
		
	var ach = _queue[_current_idx]
	
	# Update text
	achievement_title.text = ach.title.to_upper()
	achievement_feat.text = "[center][i]%s[/i][/center]" % ach.feat
	
	# Update cards
	for child in cards_container.get_children():
		child.queue_free()
		
	for card_id in ach.unlocked_cards:
		var card_data = CardPoolManager.get_card(card_id)
		if card_data:
			var card_inst = CARD_SCENE.instantiate()
			cards_container.add_child(card_inst)
			card_inst.card_data = card_data
			# Use DETAIL or Reward mode but ensuring scale 1.0
			card_inst.view_mode = CardVisual.ViewMode.REWARD
			# Force size to be like in hand (hand cards are usually around 1.0 scale of their size)
			card_inst.custom_minimum_size = Vector2(275, 385)
			card_inst.scale = Vector2.ONE
			
	# Update button text if it's the last one
	if _current_idx == _queue.size() - 1:
		close_btn.text = "TERMINAR"
	else:
		close_btn.text = "SIGUIENTE LOGRO"

func _animate_in() -> void:
	visible = true
	var tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
	tween.tween_property(self, "modulate:a", 1.0, 0.5)

func _on_close_button_pressed() -> void:
	_current_idx += 1
	if _current_idx < _queue.size():
		# Animate transition between achievements
		var tween = create_tween().set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
		tween.tween_property(cards_container, "modulate:a", 0.0, 0.2)
		tween.tween_callback(_display_current)
		tween.tween_property(cards_container, "modulate:a", 1.0, 0.2)
	else:
		_finish()

func _finish() -> void:
	var tween = create_tween().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	tween.tween_callback(func(): 
		visible = false
		closed.emit()
	)
