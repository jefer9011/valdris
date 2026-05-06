class_name EventUI
extends ColorRect

## UI controller for narrative events.
## Handles text rendering, illustration display, and option selection.

signal event_finished

@onready var illustration_rect: TextureRect = %IllustrationRect
@onready var title_label: Label = %TitleLabel
@onready var description_label: RichTextLabel = %DescriptionLabel
@onready var options_container: VBoxContainer = %OptionsContainer
@onready var animation_player: AnimationPlayer = $AnimationPlayer

var _current_event: EventData
var _is_typing: bool = false

func _ready() -> void:
	visible = false
	modulate.a = 0
	
	# Connect overlay click to skip typing
	gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed and _is_typing:
			_skip_typing()
	)

func show_event(event: EventData) -> void:
	_current_event = event
	visible = true
	
	# Set visuals
	title_label.text = event.title
	if event.illustration:
		illustration_rect.texture = event.illustration
		illustration_rect.visible = true
	else:
		illustration_rect.visible = false
	
	# Determine text based on sanity
	var text = event.description
	if RunState.player_current_sanity < 25 and event.madness_description != "":
		text = event.madness_description
	
	description_label.text = text
	
	# Clear previous options
	for child in options_container.get_children():
		child.queue_free()
	
	# Animate in
	var tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
	tween.tween_property(self, "modulate:a", 1.0, 0.4)
	
	await _type_text(text)
	_show_options()

func _type_text(text: String) -> void:
	_is_typing = true
	description_label.visible_ratio = 0
	
	var duration = text.length() * 0.02
	var tween = create_tween()
	tween.tween_property(description_label, "visible_ratio", 1.0, duration)
	
	await tween.finished
	_is_typing = false

func _skip_typing() -> void:
	_is_typing = false
	description_label.visible_ratio = 1.0

func _show_options() -> void:
	for option in _current_event.options:
		if _check_requirements(option):
			_create_option_button(option)

func _check_requirements(option: EventOptionData) -> bool:
	var reqs = option.requirements
	if reqs.is_empty(): return true
	
	if reqs.has("sanity_below") and RunState.player_current_sanity >= reqs["sanity_below"]:
		return false
	if reqs.has("sanity_above") and RunState.player_current_sanity <= reqs["sanity_above"]:
		return false
	
	return true

func _create_option_button(option: EventOptionData) -> void:
	var btn = Button.new()
	btn.text = option.option_text
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.custom_minimum_size = Vector2(0, 45)
	
	# Add theme overrides for the "dark/solemn" look
	btn.add_theme_font_size_override("font_size", 16)
	
	# Tooltip/Consequence text
	btn.mouse_entered.connect(func():
		_update_consequence_text(option.consequence_text)
	)
	btn.mouse_exited.connect(func():
		_update_consequence_text("")
	)
	
	btn.pressed.connect(func(): _on_option_selected(option))
	options_container.add_child(btn)

func _update_consequence_text(text: String) -> void:
	# This could be a label below the options or a separate tooltip
	pass

func _on_option_selected(option: EventOptionData) -> void:
	# Apply effects
	_apply_effects(option.effects)
	
	# Clear options
	for child in options_container.get_children():
		child.queue_free()
	
	# Determine resolution text (using hidden_twist as flavor resolution for now, or default text)
	var resolution_text = option.hidden_twist
	if resolution_text == "":
		resolution_text = "Has tomado tu decisión. Las sombras toman nota."
	
	# Type resolution text
	description_label.text = "[center][i]%s[/i][/center]" % resolution_text
	await _type_text(resolution_text)
	
	# Show Continue button
	var continue_btn = Button.new()
	continue_btn.text = "CONTINUAR"
	continue_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	continue_btn.custom_minimum_size = Vector2(0, 50)
	continue_btn.add_theme_font_size_override("font_size", 18)
	continue_btn.add_theme_color_override("font_color", Color("#C8A84B"))
	continue_btn.pressed.connect(_close_event)
	options_container.add_child(continue_btn)

func _close_event() -> void:
	var tween = create_tween().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	await tween.finished
	
	visible = false
	event_finished.emit()

func _apply_effects(effects: Dictionary) -> void:
	for key in effects.keys():
		var val = effects[key]
		match key:
			"hp": 
				RunState.player_current_health = clamp(RunState.player_current_health + val, 0, RunState.player_max_health)
				print("EVENTO: Cambio de vida: ", val)
			"max_hp": 
				RunState.player_max_health += val
				RunState.player_current_health = clamp(RunState.player_current_health, 0, RunState.player_max_health)
				print("EVENTO: Cambio de vida máxima: ", val)
			"sanity": 
				RunState.player_current_sanity = clamp(RunState.player_current_sanity + val, 0, RunState.player_max_sanity)
				print("EVENTO: Cambio de cordura: ", val)
			"max_sanity":
				RunState.player_max_sanity += val
				RunState.player_current_sanity = clamp(RunState.player_current_sanity, 0, RunState.player_max_sanity)
			"strength":
				# This might need a separate persistent variable in RunState if it's for the "next combat"
				RunState.combat_state["bonus_strength"] = val 
				print("EVENTO: Fuerza para próximo combate: ", val)
			"add_card":
				var card = load(val)
				if card is CardData: 
					RunState.current_deck.append(card)
					print("EVENTO: Carta añadida: ", card.card_name)
			"add_relic":
				var relic = load(val)
				if relic is RelicData: 
					RelicManager.add_relic(relic)
					print("EVENTO: Reliquia añadida: ", relic.relic_name)
	
	# Important: Save the state after an event
	RunState.save_run_to_slot()
