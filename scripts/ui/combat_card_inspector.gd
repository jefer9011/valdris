extends Node
## Visor compartido por la mano, las pilas y las recompensas de combate.
## La identidad de cada ejemplar es su nodo, incluso si comparte el recurso.

const Laton=preload("res://scripts/ui/laton_carta.gd")
var pie:=HBoxContainer.new()
var ui: CombatUI
var cards: Array[CardVisual] = []
var index := -1
var temporary := false
var _previous_focus: Control
var archivo:DeckViewer
var _fade: Tween
const CARD := preload("res://scenes/cards/card_visual.tscn")

func setup(combat_ui: CombatUI) -> void:
	ui = combat_ui
	ui.detail_prev_btn.pressed.connect(step.bind(-1))
	ui.detail_next_btn.pressed.connect(step.bind(1))
	ui.detail_overlay.gui_input.connect(_on_backdrop)
	ui.detail_overlay.color=Color("09070aed")
	Laton.flecha(ui.detail_prev_btn,-1)
	Laton.flecha(ui.detail_next_btn,1)
	ui.detail_overlay.get_node("CloseLabel").hide()
	ui.detail_overlay.add_child(pie)
	pie.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	pie.grow_horizontal=Control.GROW_DIRECTION_BOTH
	pie.grow_vertical=Control.GROW_DIRECTION_BEGIN
	pie.offset_bottom=-62
	pie.offset_top=-104
	pie.add_theme_constant_override("separation",30)
	pie.alignment=BoxContainer.ALIGNMENT_CENTER
	pie.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.detail_prev_btn.offset_left = -704
	ui.detail_prev_btn.offset_right = -624
	ui.detail_next_btn.offset_left = 624
	ui.detail_next_btn.offset_right = 704
	set_process_input(false)

func open(source: CardVisual, transient := false) -> void:
	if ui.detail_overlay.visible or not source.is_visible_in_tree(): return
	cards.clear()
	for child in source.get_parent().get_children():
		if child is CardVisual and child.visible and child.card_data and not child.is_leaving and not child.is_queued_for_deletion():
			cards.append(child)
	index = cards.find(source)
	if index < 0: return
	var padre:Node=source.get_parent()
	while padre and not padre is DeckViewer:padre=padre.get_parent()
	archivo=padre as DeckViewer
	if archivo:
		archivo.inspeccionando=true
		for panel in archivo.keyword_container.get_children():
			if panel is CardReadingPanel:
				panel.detener_lectura()
				panel.set_process_input(false)
	temporary = transient
	_previous_focus = get_viewport().gui_get_focus_owner()
	if is_instance_valid(_previous_focus): _previous_focus.release_focus()
	ui.detail_overlay.show()
	set_process_input(true)
	_render()
	ui.detail_overlay.modulate.a = 0.0
	_fade = create_tween()
	_fade.tween_property(ui.detail_overlay, "modulate:a", 1.0, 0.12)
	if _con_tapas():
		_controles(0.)
		_tapas(false)
		_fade.tween_interval(.34)
		_fade.tween_method(_controles,0.,1.,.19)
	else:_controles(1.)

var giro
var cerrando:=false

func _con_tapas()->bool:
	return MapRitualDesign.motion_enabled and DisplayServer.get_name()!="headless" and not temporary

func _controles(alpha:float):
	for control in [pie,ui.detail_prev_btn,ui.detail_next_btn]:
		control.modulate.a=alpha

func _tapas(salir:bool):
	var centro:CenterContainer=ui.detail_overlay.get_node("CenterContainer")
	giro=preload("res://scripts/ui/hoja_visor.gd").new()
	ui.detail_overlay.add_child(giro)
	giro.encuadernar(centro,salir,_cerrado if salir else _controles.bind(1.))
	AudioManager.folio("cerrar_libro" if salir else "abrir_libro")

func step(direction: int) -> void:
	if cerrando or cards.size()<2 or direction==0:return
	index = posmod(index + direction, cards.size())
	_pasar(direction,false)

func _pasar(sentido:int,arte:bool):
	if is_instance_valid(giro):giro.terminar()
	if _fade and _fade.is_running():
		_fade.kill()
		_controles(1.)
		ui.detail_overlay.modulate.a=1.
	var centro:CenterContainer=ui.detail_overlay.get_node("CenterContainer")
	var antes:=centro.get_child(0) if centro.get_child_count() else null
	var animar:=MapRitualDesign.motion_enabled and DisplayServer.get_name()!="headless" and antes!=null
	_render(animar)
	if not ui.detail_overlay.visible:return
	AudioManager.folio("hoja",.94 if arte else 1.08)
	if animar:
		giro=preload("res://scripts/ui/hoja_visor.gd").new()
		ui.detail_overlay.add_child(giro)
		giro.iniciar(centro,antes,centro.get_child(1),sentido,arte)

func _clear_row() -> void:
	var center := ui.detail_overlay.get_node("CenterContainer")
	for child in center.get_children():
		center.remove_child(child)
		child.queue_free()

func _render(conservar:=false) -> void:
	var source := cards[index]
	if not is_instance_valid(source) or not source.is_visible_in_tree() or source.is_queued_for_deletion():
		close()
		return
	if not conservar:_clear_row()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.detail_overlay.get_node("CenterContainer").add_child(row)
	var art=source.base_card_data.art_texture if source.base_card_data else null
	if full_art and art:
		var image:=TextureRect.new()
		image.texture=art
		image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		var ratio:=float(art.get_width())/art.get_height()
		var h:=minf(810.,1040./ratio)
		image.custom_minimum_size=Vector2(h*ratio,h)
		image.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://scripts/ui/ritual/arte41.gdshader")
		image.material=mat
		row.add_child(image)
		preload("res://scripts/ui/ritual/astro41.gd").mount(image,"painting")
	else:
		var detail: CardVisual = CARD.instantiate()
		row.add_child(detail)
		source.copy_for_inspection(detail)
		if source.base_card_data and source.base_card_data.uses_folio():
			preload("res://scripts/ui/ritual/astro41.gd").mount(detail,"detail").z_index=20
		var reading := CardReadingPanel.new()
		reading.lectura_progresiva=true
		reading.custom_minimum_size = Vector2(580, clampf(ui.detail_overlay.size.y-300,700,800))
		row.add_child(reading)
		reading.display(detail,"%02d  /  %02d"%[index+1,cards.size()])
	var many := cards.size() > 1
	ui.detail_prev_btn.visible = many
	ui.detail_next_btn.visible = many
	for hijo in pie.get_children():
		pie.remove_child(hijo)
		hijo.queue_free()
	if many:
		var recorrer:=HBoxContainer.new()
		recorrer.mouse_filter=Control.MOUSE_FILTER_IGNORE
		recorrer.add_theme_constant_override("separation",0)
		pie.add_child(recorrer)
		_accion(["←"],"",step.bind(-1),recorrer)
		_accion(["→"],"Recorrer",step.bind(1),recorrer)
	if temporary:_accion(["Z"],"Soltar para volver",close)
	else:
		var mando=get_parent().get_node_or_null("Mando")
		var joy:bool=mando!=null and mando.pad>=0
		_accion([mando.names[0] if joy else "V"],"Ver carta" if full_art else "Ver arte",toggle_art)
		_accion([mando.names[1] if joy else "Esc"],"Volver",close)
	pie.offset_left=0
	pie.offset_right=0

func _accion(teclas:Array,texto:String,accion:Callable,grupo:HBoxContainer=pie):
	var boton:=Button.new()
	boton.flat=true
	boton.focus_mode=Control.FOCUS_NONE
	boton.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	boton.accessibility_name=texto if texto!="" else "Anterior"
	grupo.add_child(boton)
	var fila:=HBoxContainer.new()
	fila.mouse_filter=Control.MOUSE_FILTER_IGNORE
	fila.add_theme_constant_override("separation",7)
	boton.add_child(fila)
	for tecla in teclas:
		var tecla_ui:=RitualDesign.label(tecla,18,Laton.ORO)
		tecla_ui.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		tecla_ui.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		tecla_ui.custom_minimum_size=Vector2(46 if tecla=="Esc" else 34,32)
		tecla_ui.add_theme_stylebox_override("normal",RitualDesign.box(Color("1b1514"),Laton.SOMBRA,1,3))
		fila.add_child(tecla_ui)
	var nombre:=RitualDesign.label(texto,22,Laton.PAPEL,true)
	nombre.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	fila.add_child(nombre)
	nombre.visible=texto!=""
	boton.custom_minimum_size=fila.get_combined_minimum_size()+Vector2(18,8)
	fila.position=Vector2(9,4)
	boton.pressed.connect(accion)
	boton.mouse_entered.connect(func():fila.modulate=Color(1.22,1.18,1.09))
	boton.mouse_exited.connect(func():fila.modulate=Color.WHITE)

var full_art:=false

func toggle_art():
	if cerrando or cards.is_empty() or not is_instance_valid(cards[index]):return
	full_art=not full_art
	_pasar(1 if full_art else -1,true)

func close(inmediato:=false) -> void:
	if not ui.detail_overlay.visible:return
	if cerrando:
		if inmediato and is_instance_valid(giro):giro.terminar()
		return
	if is_instance_valid(giro):giro.terminar()
	if _fade and _fade.is_valid():_fade.kill()
	if not inmediato and _con_tapas() and ui.detail_overlay.get_node("CenterContainer").get_child_count()>0:
		cerrando=true
		_tapas(true)
		_fade=create_tween()
		_fade.tween_method(_controles,pie.modulate.a,0.,.11)
		_fade.tween_interval(.36)
		_fade.tween_property(ui.detail_overlay,"modulate:a",0.,.14)
		return
	_cerrado()

func _cerrado():
	cerrando=false
	full_art=false
	if _fade and _fade.is_valid(): _fade.kill()
	set_process_input(false)
	ui.detail_overlay.hide()
	_clear_row()
	if is_instance_valid(archivo):
		archivo.inspeccionando=false
		for panel in archivo.keyword_container.get_children():
			if panel is CardReadingPanel:panel.set_process_input(true)
		if index>=0 and index<cards.size() and is_instance_valid(cards[index]) and _previous_focus is CardVisual:
			_previous_focus=cards[index]
			archivo.navegacion.indices[archivo.current_tab]=index
		archivo=null
	elif not temporary and index>=0 and index<cards.size() and is_instance_valid(cards[index]):
		var leida:=cards[index]
		if leida.view_mode==CardVisual.ViewMode.REWARD and is_instance_valid(_previous_focus) and _previous_focus is CardVisual and _previous_focus in cards:
			_previous_focus=leida
	cards.clear()
	index = -1
	temporary = false
	if is_instance_valid(_previous_focus) and _previous_focus.is_visible_in_tree():
		_previous_focus.grab_focus()
	_previous_focus = null

func _on_backdrop(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		ui.detail_overlay.accept_event()
		close()

func _input(event: InputEvent) -> void:
	# Mando filtra el eje horizontal. ui_right/ui_left también reciben sus muestras crudas.
	if event is InputEventJoypadMotion and event.axis == JOY_AXIS_LEFT_X: return
	# Interceptar antes del foco de botones, del archivo y del menú de pausa.
	var right: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT
	var released: bool = temporary and event is InputEventKey and event.keycode == KEY_Z and not event.pressed
	if right or released or event.is_action_pressed("ui_cancel"):
		close()
	elif event.is_action_pressed("ui_left"):
		step(-1)
	elif event.is_action_pressed("ui_right"):
		step(1)
	elif event.is_action_pressed("ui_accept") or (event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_V):
		toggle_art()
	else:
		return
	get_viewport().set_input_as_handled()
