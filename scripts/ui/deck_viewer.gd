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
var _inspection_placeholder: Control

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

const Mesa = preload("res://scripts/ui/ritual/mesa_mazo.gd")
const Separador = preload("res://scripts/ui/separador_codice.gd")
var separadores := {}
var animacion_carta: Tween
var lectura_actual: CardVisual
const Escuela = preload("res://scripts/cards/escuela.gd")
const Reparto = preload("res://scripts/ui/ritual/reparto_mazo.gd")
var escuela_activa := -1
var filtros := HBoxContainer.new()
var reparto: Control

var palanca := preload("res://scripts/ui/palanca_lectura.gd").new()

func _ready() -> void:
	add_child(palanca)
	visibility_changed.connect(palanca.parar)
	main_layout.theme = RitualDesign.get_theme()
	preload("res://scripts/ui/ritual/pulso.gd").prefijo(%DeckSummary,"cordura",22)
	title_label.visible = true
	title_label.add_theme_font_override("font", RitualDesign.heading_font())
	Mesa.montar(%Frame)
	%Frame.add_child(filtros)
	filtros.position = Vector2(302,202)
	filtros.add_theme_constant_override("separation",4)
	for i in range(-1,Escuela.NAMES.size()):
		filtros.add_child(Mesa.filtro(i,i == -1,_filtrar_escuela))
	preload("res://scripts/ui/ritual/cierre_libro.gd").montar(close_button)
	preload("res://scripts/ui/laton_carta.gd").barra(%GridScroll)
	search_input.add_theme_stylebox_override("normal",RitualDesign.box(Color("160f0b"),Color("805738"),1,11))
	search_input.add_theme_stylebox_override("focus",RitualDesign.box(Color("211814"),RitualDesign.GOLD,1,11))
	for texto in [%Cuenta, %PieMazo, %EmptyMessage, %DeckSummary]:
		texto.add_theme_font_override("font",RitualDesign.heading_font())
		texto.add_theme_color_override("font_color",Color("d0b890"))
	_inspection_placeholder = Mesa.reversos()
	inspection_card_container.add_child(_inspection_placeholder)
	visible = false
	background.modulate.a = 0
	main_layout.modulate.a = 0
	
	close_button.pressed.connect(close)
	search_input.text_changed.connect(_on_search_changed)
	
	# Conectar botones de pestañas
	for btn in tab_container.get_children():
		if btn is Button:
			var tab := Separador.new()
			tab.montar(btn,btn.get_index(),true)
			separadores[btn.name] = tab
			btn.pressed.connect(_on_tab_pressed.bind(btn.name.to_upper()))
	
	# Pre-instanciar la carta de inspección
	inspection_card = card_visual_scene.instantiate()
	inspection_card_container.add_child(inspection_card)
	inspection_card.view_mode = CardVisual.ViewMode.DETAIL
	preload("res://scripts/ui/gallery_hover.gd").attach(inspection_card)
	inspection_card.visible = false

var inspeccionando:=false
var navegacion=preload("res://scripts/ui/foco_archivo.gd").new()

func _enfocar(boton:=-1):
	if not visible or _closing or inspeccionando or reparto or not navegacion.mando:return
	navegacion.mover(current_tab,grid_container,%GridScroll,tab_container.get_child(["MAZO","DESCARTE","AGOTADAS"].find(current_tab)),boton)
	var t=navegacion.teclas
	%PieMazo.text="%s / %s   Pilas     ·     %s   Escuela"%[t[4],t[5],t[3]]
	if inspection_requested.has_connections():%PieMazo.text+="     ·     %s   Ampliar"%t[2]
	if current_mode=="selection":%PieMazo.text+="     ·     %s   Elegir"%t[0]
	%PieMazo.text+="     ·     %s   Volver"%t[1]

func _input(event: InputEvent) -> void:
	if not visible or _closing or inspeccionando:return
	if not reparto and palanca.entrada(event, %GridScroll): return
	var key:int=navegacion.entrada(event)
	if reparto and (key==JOY_BUTTON_X or key in [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]):
		_finalizar_reparto()
		_enfocar()
	if event.is_action_pressed("ui_cancel"):
		close()
	elif key in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
		var pilas:=["MAZO","DESCARTE","AGOTADAS"]
		_on_tab_pressed(pilas[posmod(pilas.find(current_tab)+(1 if key==JOY_BUTTON_RIGHT_SHOULDER else -1),3)])
	elif key==JOY_BUTTON_Y:
		_filtrar_escuela((escuela_activa+2)%filtros.get_child_count()-1)
		_enfocar()
	elif key in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN]:
		_enfocar(key)
	elif key in [JOY_BUTTON_X,JOY_BUTTON_A]:
		var foco=get_viewport().gui_get_focus_owner()
		if not foco is CardVisual or foco.get_parent()!=grid_container:_enfocar()
		elif key==JOY_BUTTON_A and current_mode=="selection":_on_card_gui_input(event,foco)
		elif inspection_requested.has_connections():_inspect(foco)
	elif key!=-2:return
	get_viewport().set_input_as_handled()

func open_all_piles(draw: Array[CardData], discard: Array[CardData], exhaust: Array[CardData], sanity: int, threshold: int, strength: int, mode: String = "info") -> void:
	navegacion.iniciar(self)
	_closing = false
	_selection_made = false
	escuela_activa = -1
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
	_enfocar.call_deferred()
	var tween = create_tween().set_parallel(true)
	tween.tween_property(background, "modulate:a", 1.0, 0.3)
	tween.tween_property(main_layout, "modulate:a", 1.0, 0.3)
	

func _limpiar_lectura():
	for child in keyword_container.get_children():
		keyword_container.remove_child(child)
		child.queue_free()

func _show_initial_lore() -> void:
	lectura_actual = null
	inspection_card.hide()
	_inspection_placeholder.show()
	inspection_type.text = "V A L D R I S"
	inspection_type.add_theme_color_override("font_color", RitualDesign.GOLD)
	_limpiar_lectura()
	Mesa.resumen(keyword_container,piles[current_tab],current_tab,escuela_activa,_filtrar_escuela)

func open(cards: Array[CardData], sanity: int, threshold: int, strength: int, title: String = "MAZO", mode: String = "info") -> void:
	# Método de compatibilidad para una sola pila
	open_all_piles(cards, [], [], sanity, threshold, strength, mode)
	title_label.text = title

func _filtrar_escuela(i: int):
	if _closing: return
	escuela_activa = -1 if escuela_activa == i else i
	AudioManager.folio("roce")
	_update_grid()
	if filtros.get_child(i+1).is_visible_in_tree():
		filtros.get_child(i+1).grab_focus()

func _on_tab_pressed(tab_name: String) -> void:
	if _closing: return
	var cambio := visible and current_tab != tab_name
	if cambio: AudioManager.folio("broche")
	current_tab = tab_name
	search_input.text = ""
	_update_tab_visuals()
	_update_grid(cambio)

func _on_search_changed(_new_text: String) -> void:
	_update_grid()

func _finalizar_reparto():
	if is_instance_valid(reparto):
		reparto.hide()
		reparto.queue_free()
		reparto = null
		%GridScroll.modulate.a = 1.
		%GridScroll.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
		%GridScroll.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
		%EmptyMessage.modulate.a = 1.
		_enfocar.call_deferred()

func _update_grid(animar := false) -> void:
	palanca.parar()
	_finalizar_reparto()
	if animar and MapRitualDesign.motion_enabled and DisplayServer.get_name() != "headless":
		reparto = Reparto.new()
		%Frame.add_child(reparto)
		reparto.recoger(self)
	for i in filtros.get_child_count():
		filtros.get_child(i).set_pressed_no_signal(escuela_activa == i-1)
	_clear_grid()
	_show_initial_lore()
	%GridScroll.scroll_vertical = 0
	var cards_to_show = piles[current_tab]
	if escuela_activa >= 0:
		cards_to_show = cards_to_show.filter(func(card): return Escuela.grupo(card.id) == escuela_activa)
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
					
			var school_match = Escuela.NAMES[Escuela.grupo(card.id)].to_lower() == filter
			return name_match or desc_match or flavor_match or type_match or tags_match or school_match
		)
	
	%EmptyMessage.visible = cards_to_show.is_empty()
	%EmptyMessage.text = "No hay cartas que coincidan con la búsqueda." if not filter.is_empty() else "No hay cartas en esta pila."
	if escuela_activa >= 0 and filter.is_empty():
		%EmptyMessage.text = "No hay cartas de esta escuela en la pila."
	%DeckSummary.text = "Cordura   %d / 100" % current_sanity
	var numero: int = cards_to_show.size()
	var total: int = piles[current_tab].size()
	var filtrando := filter != "" or escuela_activa >= 0
	%Cuenta.text = ("%d de %d cartas" % [numero,total]) if filtrando else ("%d carta" % total if total==1 else "%d cartas" % total)
	%PieMazo.text = "Elige una carta para continuar" if current_mode=="selection" else "Busca por nombre, efecto o escuela"
	if numero > 8: %PieMazo.text += "    ·    Desplaza para ver más"
	_populate_grid(cards_to_show)
	if reparto: reparto.repartir()
	else:_enfocar.call_deferred()

func _update_tab_visuals() -> void:
	for btn in tab_container.get_children():
		btn.set_pressed_no_signal(btn.name.to_upper() == current_tab)
		separadores[btn.name].actualizar()

func _update_tab_labels() -> void:
	for btn in tab_container.get_children():
		var nombre := "%s  %d" % [btn.name,piles[btn.name.to_upper()].size()]
		separadores[btn.name].nombre = nombre
		btn.accessibility_name = nombre

func close() -> void:
	palanca.parar()
	if _closing or not visible: return
	_closing = true
	_finalizar_reparto()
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
		card_node.draw.connect(_contorno.bind(card_node))
		
		# Si estamos en modo selección, conectar clic
		card_node.focus_mode = Control.FOCUS_ALL
		preload("res://scripts/ui/gallery_hover.gd").attach(card_node)
		card_node.focus_entered.connect(_on_card_hovered.bind(card_node))
		card_node.inspection_requested.connect(_inspect)
		card_node.gui_input.connect(_on_card_gui_input.bind(card_node))

func _inspect(card: CardVisual) -> void:
	palanca.parar()
	if _closing or reparto: return
	_on_card_hovered(card)
	AudioManager.folio("alzar")
	inspection_requested.emit(card)

func _on_card_hovered(card_node: CardVisual) -> void:
	if _closing or reparto or lectura_actual == card_node: return
	palanca.parar()
	if is_instance_valid(lectura_actual): lectura_actual.queue_redraw()
	lectura_actual = card_node
	card_node.queue_redraw()
	_inspection_placeholder.hide()
	inspection_card.show()
	inspection_card.view_mode = CardVisual.ViewMode.DETAIL
	inspection_card.card_data = card_node.base_card_data
	inspection_card.current_strength = current_strength
	inspection_card.update_sanity_values(current_sanity, current_threshold)
	inspection_card.custom_minimum_size = Vector2(366,516)
	inspection_card.size = inspection_card.custom_minimum_size
	inspection_card.pivot_offset = inspection_card.size * .5
	inspection_card.mouse_filter = Control.MOUSE_FILTER_PASS
	inspection_type.text = "%s    ·    %02d / %02d" % [current_tab,card_node.get_index()+1,grid_container.get_child_count()]
	_limpiar_lectura()
	var reading := CardReadingPanel.new()
	reading.lectura_progresiva = true
	reading.custom_minimum_size = Vector2(426,758)
	keyword_container.add_child(reading)
	reading.display(inspection_card)
	if animacion_carta: animacion_carta.kill()
	inspection_card.modulate.a = 1.
	inspection_card.scale = Vector2.ONE
	if MapRitualDesign.motion_enabled:
		animacion_carta = create_tween().set_parallel(true)
		animacion_carta.tween_property(inspection_card,"modulate:a",1.,.17).from(.48)
		animacion_carta.tween_property(inspection_card,"scale",Vector2.ONE,.21).from(Vector2.ONE*.965).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _contorno(card_node: CardVisual):
	if lectura_actual != card_node: return
	var filo := RitualDesign.box(Color.TRANSPARENT,RitualDesign.GOLD,2,0)
	filo.shadow_size = 8
	filo.shadow_color = Color("c69b5844")
	filo.set_corner_radius_all(12)
	card_node.draw_style_box(filo,Rect2(Vector2.ZERO,card_node.size).grow(3))

func _on_card_gui_input(event: InputEvent, card_node: CardVisual) -> void:
	if _closing or reparto: return
	if (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed) or event.is_action_pressed("ui_accept"):
		_on_card_hovered(card_node)
		AudioManager.folio("alzar")
		get_viewport().set_input_as_handled()
		if current_mode == "selection" and not _selection_made:
			_selection_made = true
			card_selected.emit(card_node.base_card_data)
			close()
