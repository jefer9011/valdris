class_name CombatResultsUI
extends ColorRect

## UI mejorada para resultados de combate con recompensas y efectos visuales.

signal continue_pressed
signal restart_pressed
signal reward_selected(card: CardData)
signal skip_pressed

@onready var title_label: Label = %TitleLabel
@onready var message_label: Label = %MessageLabel
@onready var continue_btn: Button = %ContinueButton
@onready var skip_btn: Button = %SkipButton
@onready var restart_btn: Button = %RestartButton
@onready var results_container: Control = %ResultsContainer
@onready var results_panel: PanelContainer = $ResultsContainer/Panel
@onready var rewards_vbox: VBoxContainer = %RewardsVBox
@onready var cards_container: HBoxContainer = %CardsContainer

const CARD_SCENE = preload("res://scenes/cards/card_visual.tscn")

var selected_card: CardData = null

func _ready() -> void:
	visible = false
	modulate.a = 0
	if material is ShaderMaterial:
		material.set_shader_parameter("blur_amount", 0.0)

## Muestra la pantalla de Victoria con selección de cartas.
func show_victory(rewards: Array[CardData], sanity: int, threshold: int, strength: int, message: String = "Has sobrevivido.") -> void:
	title_label.text = "¡VICTORIA!"
	title_label.add_theme_color_override("font_color", Color("#C8A84B"))
	message_label.text = message
	continue_btn.visible = false 
	skip_btn.visible = true
	restart_btn.visible = false
	rewards_vbox.visible = true
	
	# Limpiar cartas previas
	for child in cards_container.get_children():
		child.queue_free()
		
	# Instanciar cartas de recompensa
	for card_data in rewards:
		var card_inst = CARD_SCENE.instantiate()
		cards_container.add_child(card_inst)
		card_inst.card_data = card_data
		card_inst.view_mode = CardVisual.ViewMode.REWARD
		card_inst.current_strength = strength
		card_inst.update_sanity_values(sanity, threshold)
		card_inst.custom_minimum_size = Vector2(275, 385) # Tamaño real de mano
		
		# Asegurar que la carta detecte el ratón
		card_inst.mouse_filter = Control.MOUSE_FILTER_STOP
		card_inst.gui_input.connect(_on_card_gui_input.bind(card_inst))
		card_inst.mouse_entered.connect(_on_card_hovered.bind(card_inst, true))
		card_inst.mouse_exited.connect(_on_card_hovered.bind(card_inst, false))
	
	_show()

func _on_card_hovered(card_node: CardVisual, is_hover: bool) -> void:
	if selected_card: return
	
	var t = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	if is_hover:
		t.tween_property(card_node, "scale", Vector2(1.1, 1.1), 0.2)
		card_node.z_index = 10
	else:
		t.tween_property(card_node, "scale", Vector2.ONE, 0.2)
		card_node.z_index = 0

func _on_card_gui_input(event: InputEvent, card_node: CardVisual) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if selected_card: return
			
			selected_card = card_node.card_data
			reward_selected.emit(selected_card)
			
			# Efecto visual de selección
			var t = create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
			for other in cards_container.get_children():
				if other != card_node:
					t.tween_property(other, "modulate:a", 0.05, 0.4)
					t.tween_property(other, "scale", Vector2(0.6, 0.6), 0.4)
					other.mouse_filter = Control.MOUSE_FILTER_IGNORE

			# Zoom más moderado y desplazamiento hacia abajo para no tapar el título
			t.tween_property(card_node, "scale", Vector2(1.05, 1.05), 0.4)
			t.tween_property(card_node, "position:y", card_node.position.y + 20, 0.4)
			t.tween_property(card_node, "modulate", Color(1.4, 1.4, 1.4), 0.4)
			continue_btn.visible = true
			skip_btn.visible = false
			continue_btn.grab_focus()
			
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			card_node.inspection_requested.emit(card_node)

func _on_skip_button_pressed() -> void:
	skip_pressed.emit()

func show_defeat(message: String = "Tu cordura se ha desvanecido.") -> void:
	title_label.text = "DERROTA"
	title_label.add_theme_color_override("font_color", Color.DARK_RED)
	message_label.text = message
	continue_btn.visible = false
	skip_btn.visible = false
	restart_btn.visible = true
	rewards_vbox.visible = false
	_show()

func _show() -> void:
	visible = true
	selected_card = null
	
	# Animación tipo Visor: opacidad + desplazamiento vertical suave del PANEL
	modulate.a = 0
	results_panel.modulate.a = 0
	
	# Esperar a que el layout se asiente para obtener la posición central correcta
	await get_tree().process_frame
	
	var final_pos = results_panel.position
	results_panel.position.y += 40
	results_panel.scale = Vector2(0.9, 0.9)
	results_panel.pivot_offset = results_panel.size / 2
	
	var tween = create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
	tween.tween_property(self, "modulate:a", 1.0, 0.5)
	tween.tween_property(results_panel, "modulate:a", 1.0, 0.3)
	tween.tween_property(results_panel, "position:y", final_pos.y, 0.5)
	tween.tween_property(results_panel, "scale", Vector2.ONE, 0.5)
	
	if material is ShaderMaterial:
		tween.tween_method(func(v): material.set_shader_parameter("blur_amount", v), 0.0, 3.0, 0.5)

func _on_continue_button_pressed() -> void:
	continue_pressed.emit()

func _on_restart_button_pressed() -> void:
	restart_pressed.emit()
