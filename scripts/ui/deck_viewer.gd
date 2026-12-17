class_name DeckViewer
extends CanvasLayer

signal card_selected(card_data: CardData)
signal closed
signal inspection_requested(card: CardVisual)

@export var card_visual_scene: PackedScene = preload("res://scenes/cards/card_visual.tscn")

@onready var background: ColorRect = $Background
@onready var main_layout: MarginContainer = $MainLayout
@onready var grid_container: GridContainer = %CardGrid
@onready var inspection_card_container: CenterContainer = %InspectionCardContainer
@onready var inspection_type: Label = %InspectionType
@onready var keyword_container: VBoxContainer = %KeywordContainer
@onready var close_button: Button = %CloseButton
@onready var title_label: Label = %TitleLabel
@onready var tab_container: HBoxContainer = %TabHeader
@onready var search_input: LineEdit = %SearchInput

var _closing: bool = false
var _selection_made: bool = false
var _inspection_placeholder: RitualOrnament

var current_mode: String = "info"
var inspection_card: CardVisual

# Almacenamiento de las pilas de cartas
var piles: Dictionary = {
	"MAZO": [],
	"DESCARTE": [],
	"AGOTADAS": []
}
var current_tab: String = "MAZO"
var current_sanity: int = 100
var current_threshold: int = 0
var current_strength: int = 0

const CLEA_GOLD := Color(0.92, 0.76, 0.35, 1)

func _ready() -> void:
	main_layout.theme = RitualDesign.get_theme()
	title_label.visible = true
	title_label.add_theme_font_override("font", RitualDesign.heading_font())
	close_button.theme_type_variation = "RitualSecondary"
	var trim := RitualOrnament.new()
	trim.compact = true
	main_layout.get_node("Frame").add_child(trim)
	%GridScroll.resized.connect(_fit_columns)
	_inspection_placeholder = RitualOrnament.new()
	_inspection_placeholder.custom_minimum_size = Vector2(370,420)
	inspection_card_container.add_child(_inspection_placeholder)
	visible = false
	background.modulate.a = 0
	main_layout.modulate.a = 0
	
	close_button.pressed.connect(close)
	search_input.text_changed.connect(_on_search_changed)
	
	# Conectar botones de pestañas
	for btn in tab_container.get_children():
		if btn is Button:
			btn.pressed.connect(_on_tab_pressed.bind(btn.name.to_upper()))
	
	# Pre-instanciar la carta de inspección
	inspection_card = card_visual_scene.instantiate()
	inspection_card_container.add_child(inspection_card)
	inspection_card.view_mode = CardVisual.ViewMode.DETAIL
	inspection_card.visible = false

func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()

func open_all_piles(draw: Array[CardData], discard: Array[CardData], exhaust: Array[CardData], sanity: int, threshold: int, strength: int, mode: String = "info") -> void:
	_closing = false
	_selection_made = false
	title_label.text = "Archivo del mazo" if mode == "info" else "Elige una carta"
	current_mode = mode
	piles["MAZO"] = draw
	piles["DESCARTE"] = discard
	piles["AGOTADAS"] = exhaust
	current_sanity = sanity
	current_threshold = threshold
	current_strength = strength
	
	search_input.text = ""
	_update_tab_labels()
	_on_tab_pressed("MAZO") # Abrir por defecto en el mazo
	
	visible = true
	var tween = create_tween().set_parallel(true)
	tween.tween_property(background, "modulate:a", 1.0, 0.3)
	tween.tween_property(main_layout, "modulate:a", 1.0, 0.3)
	
	# Estado inicial: Carta boca abajo y lore aleatorio
	_show_initial_lore()

func _show_initial_lore() -> void:
	inspection_card.visible = false
	_inspection_placeholder.visible = true
	_inspection_placeholder.sanity = current_sanity
	inspection_type.text = "INSPECCIONA UNA CARTA"
	inspection_type.add_theme_color_override("font_color", RitualDesign.GOLD)
	for child in keyword_container.get_children():
		keyword_container.remove_child(child)
		child.queue_free()
	var hint := RitualDesign.label("Pasa sobre una carta o selecciónala con el teclado para consultar sus efectos y transformaciones.", 18, RitualDesign.MUTED)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	keyword_container.add_child(hint)

func _fit_columns() -> void:
	grid_container.columns = maxi(1, int((minf(%GridScroll.size.x, get_viewport().get_visible_rect().size.x - 780) + 24) / (192.5 + 24)))

func _add_empty_lore_message() -> void:
	var lore_label = RichTextLabel.new()
	lore_label.bbcode_enabled = true
	lore_label.text = "[center][i][color=#EBC259]El silencio del desierto es el único testigo.[/color][/i][/center]"
	lore_label.fit_content = true
	lore_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lore_label.add_theme_font_size_override("normal_font_size", 14)
	keyword_container.add_child(lore_label)

func open(cards: Array[CardData], sanity: int, threshold: int, strength: int, title: String = "MAZO", mode: String = "info") -> void:
	# Método de compatibilidad para una sola pila
	open_all_piles(cards, [], [], sanity, threshold, strength, mode)
	title_label.text = title

func _on_tab_pressed(tab_name: String) -> void:
	current_tab = tab_name
	search_input.text = ""
	_update_tab_visuals()
	_update_grid()
	_show_initial_lore()

func _on_search_changed(_new_text: String) -> void:
	_update_grid()

func _update_grid() -> void:
	_clear_grid()
	var cards_to_show = piles[current_tab]
	var filter = search_input.text.to_lower()
	
	if not filter.is_empty():
		cards_to_show = cards_to_show.filter(func(card):
			var name_match = card.card_name.to_lower().contains(filter)
			var desc_match = card.description.to_lower().contains(filter)
			var flavor_match = card.flavor_text.to_lower().contains(filter)
			
			# Mapeo de tipos para búsqueda por texto
			var type_str = ""
			match card.card_type:
				CardData.CardType.ATTACK: type_str = "ataque"
				CardData.CardType.SKILL: type_str = "habilidad"
				CardData.CardType.POWER: type_str = "poder"
				CardData.CardType.SANITY: type_str = "cordura"
			
			var type_match = type_str.contains(filter)
			var tags_match = false
			for tag in card.tags:
				if tag.to_lower().contains(filter):
					tags_match = true
					break
					
			return name_match or desc_match or flavor_match or type_match or tags_match
		)
	
	%EmptyMessage.visible = cards_to_show.is_empty()
	%EmptyMessage.text = "No hay cartas que coincidan con la búsqueda." if not filter.is_empty() else "No hay cartas en esta pila."
	%DeckSummary.text = "%d cartas en %s · Cordura %d · %d resultados" % [piles[current_tab].size(), current_tab.to_lower(), current_sanity, cards_to_show.size()]
	_populate_grid(cards_to_show)
	_fit_columns()

func _update_tab_visuals() -> void:
	for btn in tab_container.get_children():
		if btn is Button:
			var is_active = btn.name.to_upper() == current_tab
			btn.theme_type_variation = "RitualPrimary" if is_active else "RitualSecondary"
			btn.modulate = Color.WHITE

func _update_tab_labels() -> void:
	for btn in tab_container.get_children():
		if btn is Button:
			var tab_key = btn.name.to_upper()
			var count = piles[tab_key].size()
			btn.text = " %s (%d) " % [tab_key, count]

func close() -> void:
	if _closing or not visible: return
	_closing = true
	# Detener audio e imagen de inspección
	inspection_card.visible = false
	if inspection_card.has_method("stop_video"):
		inspection_card.stop_video()
		
	var tween = create_tween().set_parallel(true)
	tween.tween_property(background, "modulate:a", 0.0, 0.3)
	tween.tween_property(main_layout, "modulate:a", 0.0, 0.3)
	await tween.finished
	visible = false
	closed.emit()

func _clear_grid() -> void:
	for child in grid_container.get_children():
		grid_container.remove_child(child)
		child.queue_free()

func _populate_grid(cards: Array[CardData]) -> void:
	for card_data in cards:
		var card_node = card_visual_scene.instantiate()
		grid_container.add_child(card_node)
		card_node.card_data = card_data
		card_node.view_mode = CardVisual.ViewMode.GRID
		card_node.current_strength = current_strength
		card_node.update_sanity_values(current_sanity, current_threshold)
		
		# Asegurar visibilidad (por si CardVisual tiene valores iniciales de 0)
		card_node.scale = Vector2.ONE
		card_node.modulate.a = 1.0
		if card_node.has_method("_update_visuals"):
			card_node._update_visuals()
		
		# Conectar señales de hover
		card_node.mouse_entered.connect(_on_card_hovered.bind(card_node))
		card_node.mouse_exited.connect(_on_card_unhovered.bind(card_node))
		
		# Si estamos en modo selección, conectar clic
		card_node.focus_mode = Control.FOCUS_ALL
		card_node.focus_entered.connect(_on_card_hovered.bind(card_node))
		card_node.inspection_requested.connect(_inspect)
		card_node.gui_input.connect(_on_card_gui_input.bind(card_node))

func _inspect(card: CardVisual) -> void:
	if _closing: return
	_on_card_hovered(card)
	inspection_requested.emit(card)

func _on_card_hovered(card_node: CardVisual) -> void:
	if inspection_card.visible and inspection_card.card_data == card_node.card_data and inspection_card.view_mode == CardVisual.ViewMode.DETAIL: return
	
	_inspection_placeholder.visible = false
	inspection_card.visible = true
	inspection_card.view_mode = CardVisual.ViewMode.DETAIL
	inspection_card.card_data = card_node.base_card_data
	inspection_card.current_strength = current_strength
	inspection_card.update_sanity_values(current_sanity, current_threshold)
	
	# Mostrar el tipo de carta de forma explícita y con color
	var card_type_text = ""
	var card_type_color = CLEA_GOLD
	
	match card_node.card_data.card_type:
		CardData.CardType.ATTACK: 
			card_type_text = "ATAQUE"
			card_type_color = Color(0.9, 0.3, 0.3)
		CardData.CardType.SKILL: 
			card_type_text = "HABILIDAD"
			card_type_color = Color(0.4, 0.6, 0.9)
		CardData.CardType.POWER: 
			card_type_text = "PODER"
			card_type_color = Color(0.7, 0.4, 1.0)
		CardData.CardType.SANITY: 
			card_type_text = "CORDURA"
			card_type_color = Color(0.3, 0.8, 0.5)
	
	inspection_type.text = card_type_text
	var reading_parent := inspection_type.get_parent()
	if not reading_parent.has_node("ReadingHint"):
		var hint := RitualDesign.label("Desplaza para leer reglas, lore y transformaciones",14,RitualDesign.MUTED)
		hint.name = "ReadingHint";hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		reading_parent.add_child(hint);reading_parent.move_child(hint,1)
	inspection_type.add_theme_color_override("font_color", card_type_color)
	
	# Actualizar Keywords en el sidebar
	_update_keywords(card_node.card_data)
	
	# Efecto de cambio suave en la inspección
	inspection_card.modulate.a = 0.5
	inspection_card.scale = Vector2(0.95, 0.95)
	var i_tween = create_tween().set_parallel(true)
	i_tween.tween_property(inspection_card, "modulate:a", 1.0, 0.2)
	i_tween.tween_property(inspection_card, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _update_keywords(card_data: CardData) -> void:
	# Limpiar keywords anteriores
	for child in keyword_container.get_children():
		child.queue_free()
	
	var reading := CardReadingPanel.new()
	reading.custom_minimum_size = Vector2(0,500)
	keyword_container.add_child(reading);reading.display(inspection_card)
	var keywords = []
	
	# Colores para estados/keywords
	var keyword_colors = {
		"VULNERABLE": Color(0.9, 0.3, 0.3), # Rojo
		"SAGRADA": CLEA_GOLD,              # Oro
		"BLOQUEO": Color(0.4, 0.6, 0.9),    # Azul
		"AGOTAR": Color(0.7, 0.7, 0.7),     # Gris
		"FUERZA": Color(1.0, 0.4, 0.4),     # Rojo brillante
		"FRÁGIL": Color(1.0, 0.7, 0.3),     # Naranja
		"CORDURA": Color(0.3, 0.8, 0.5),    # Verde
	}
	
	# Detección de keywords
	if card_data.description.contains("Vulnerable"):
		keywords.append({"name": "VULNERABLE", "desc": "El objetivo recibe un 50% más de daño de ataques."})
	if card_data.description.contains("Sagrada") or card_data.has_tag("sagrado"):
		keywords.append({"name": "SAGRADA", "desc": "Cartas bendecidas por la fe que suelen restaurar Cordura."})
	if card_data.description.contains("Bloqueo") or card_data.block > 0:
		keywords.append({"name": "BLOQUEO", "desc": "Reduce el daño recibido el próximo turno. Se pierde al inicio de tu turno."})
	if card_data.is_exhaust():
		keywords.append({"name": "AGOTAR", "desc": "Esta carta se elimina del mazo por el resto del combate tras ser jugada."})
	if card_data.sanity_restore > 0 or card_data.card_type == CardData.CardType.SANITY:
		keywords.append({"name": "CORDURA", "desc": "Representa la estabilidad mental de Clea. Por debajo de 25, Clea cae en Locura y el ojo reclama su mano."})

	if card_data.rarity == CardData.Rarity.LEGENDARY:
		keywords.append({"name": "LEGENDARIA", "desc": "Carta de poder absoluto. Solo existe una copia en el universo."})

	if card_data.sanity_loss > 0:
		keywords.append({"name": "MALDICIÓN", "desc": "Efectos oscuros que otorgan poder a cambio de sacrificar Cordura."})
	if card_data.description.contains("Santidad"):
		keywords.append({"name": "SANTIDAD", "desc": "Al jugar una carta sagrada, recuperas 2 de Cordura."})
	if card_data.description.contains("Convicción"):
		keywords.append({"name": "CONVICCIÓN", "desc": "Estado de fervor que aumenta el daño de las cartas de Ataque."})
	
	# Crear los elementos visuales
	for kw in keywords:
		var kw_vbox = VBoxContainer.new()
		
		var kw_title = Label.new()
		kw_title.text = kw.name
		
		# Asignar color específico o default
		var title_color = keyword_colors.get(kw.name, CLEA_GOLD)
		kw_title.add_theme_color_override("font_color", title_color)
		kw_title.add_theme_font_size_override("font_size", 16)
		
		var kw_desc = RichTextLabel.new()
		kw_desc.bbcode_enabled = true
		kw_desc.text = kw.desc
		kw_desc.fit_content = true
		kw_desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		kw_desc.add_theme_font_size_override("normal_font_size", 16)
		
		kw_vbox.add_child(kw_title)
		kw_vbox.add_child(kw_desc)
		keyword_container.add_child(kw_vbox)

func _on_card_unhovered(card_node: CardVisual) -> void:
	pass

func _on_card_gui_input(event: InputEvent, card_node: CardVisual) -> void:
	if _closing: return
	if (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed) or event.is_action_pressed("ui_accept"):
		_on_card_hovered(card_node)
		get_viewport().set_input_as_handled()
		if current_mode == "selection" and not _selection_made:
			_selection_made = true
			card_selected.emit(card_node.base_card_data)
			close()
