class_name CombatResultsUI
extends ColorRect

## UI mejorada para resultados de combate con recompensas y efectos visuales.

signal continue_pressed
signal restart_pressed
signal reward_selected(card: CardData)
signal relic_reward_selected(relic: RelicData)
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
var _relic_panel: Control = null

func _ready() -> void:
	visible = false
	modulate.a = 0
	if material is ShaderMaterial:
		material.set_shader_parameter("blur_amount", 0.0)

## Muestra la pantalla de Victoria con selección de cartas.
## Si 'boss_relic' no es null, añade un panel de recompensa de reliquia (combate BOSS).
func show_victory(rewards: Array[CardData], sanity: int, threshold: int, strength: int, message: String = "Has sobrevivido.", boss_relic: RelicData = null) -> void:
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
	
	if boss_relic:
		_build_relic_reward_panel(boss_relic)

	_show()

func _on_card_hovered(card_node: CardVisual, is_hover: bool) -> void:
	if selected_card: return
		
	if is_hover:
		card_node.z_index = 10
	else:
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
					other.mouse_filter = Control.MOUSE_FILTER_IGNORE

			# Desplazamiento hacia abajo para no tapar el título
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

## Construye el panel de reliquia de jefe y lo añade bajo las cartas de recompensa.
func _build_relic_reward_panel(relic: RelicData) -> void:
	if is_instance_valid(_relic_panel):
		_relic_panel.queue_free()

	var separator = HSeparator.new()
	separator.custom_minimum_size = Vector2(0, 12)
	rewards_vbox.add_child(separator)

	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	rewards_vbox.add_child(row)
	_relic_panel = row

	# Icono / placeholder 96×96
	var icon_panel = Panel.new()
	icon_panel.custom_minimum_size = Vector2(96, 96)
	row.add_child(icon_panel)

	if relic.icon:
		var tex = TextureRect.new()
		tex.texture = relic.icon
		tex.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon_panel.add_child(tex)
	else:
		var placeholder = ColorRect.new()
		placeholder.color = _rarity_color(relic.rarity)
		placeholder.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon_panel.add_child(placeholder)
		var abbr = Label.new()
		abbr.text = relic.relic_name.left(3).to_upper()
		abbr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		abbr.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		abbr.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon_panel.add_child(abbr)

	# Texto informativo
	var info_col = VBoxContainer.new()
	info_col.custom_minimum_size = Vector2(320, 0)
	row.add_child(info_col)

	var name_lbl = Label.new()
	name_lbl.text = relic.relic_name
	name_lbl.add_theme_font_size_override("font_size", 20)
	info_col.add_child(name_lbl)

	var rarity_lbl = Label.new()
	rarity_lbl.text = _rarity_label_text(relic.rarity) + (" — MALDITA" if relic.is_cursed else "")
	rarity_lbl.add_theme_color_override("font_color", _rarity_color(relic.rarity))
	rarity_lbl.add_theme_font_size_override("font_size", 13)
	info_col.add_child(rarity_lbl)

	var desc_lbl = Label.new()
	desc_lbl.text = relic.description
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.add_theme_font_size_override("font_size", 14)
	info_col.add_child(desc_lbl)

	if relic.flavor_text != "":
		var flavor_lbl = Label.new()
		flavor_lbl.text = relic.flavor_text
		flavor_lbl.add_theme_color_override("font_color", Color(0.65, 0.60, 0.50))
		flavor_lbl.add_theme_font_size_override("font_size", 12)
		flavor_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info_col.add_child(flavor_lbl)

	# Botón de recogida
	var collect_btn = Button.new()
	collect_btn.text = "RECOGER RELIQUIA"
	collect_btn.custom_minimum_size = Vector2(200, 48)
	collect_btn.pressed.connect(func():
		relic_reward_selected.emit(relic)
		collect_btn.disabled = true
		collect_btn.text = "RELIQUIA RECOGIDA"
	)
	row.add_child(collect_btn)

func _rarity_color(rarity: int) -> Color:
	match rarity:
		RelicData.Rarity.COMUN:      return Color(0.55, 0.53, 0.50)
		RelicData.Rarity.POCO_COMUN: return Color(0.15, 0.55, 0.20)
		RelicData.Rarity.RARA:       return Color(0.15, 0.30, 0.75)
		RelicData.Rarity.JEFE:       return Color(0.60, 0.05, 0.65)
		RelicData.Rarity.TIENDA:     return Color(0.70, 0.60, 0.10)
	return Color(0.3, 0.3, 0.3)

func _rarity_label_text(rarity: int) -> String:
	match rarity:
		RelicData.Rarity.COMUN:      return "Común"
		RelicData.Rarity.POCO_COMUN: return "Poco Común"
		RelicData.Rarity.RARA:       return "Rara"
		RelicData.Rarity.JEFE:       return "Jefe"
		RelicData.Rarity.TIENDA:     return "Tienda"
	return ""
