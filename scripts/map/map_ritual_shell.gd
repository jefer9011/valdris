class_name MapRitualShell
extends Control
## La presentación del mapa. Los botones solicitan acciones al controlador.
signal deck_requested
signal codex_requested
signal exit_requested
signal center_requested
signal destination_requested
signal motion_changed(enabled: bool)
var status_stack: VBoxContainer
var relic_stack: VBoxContainer
var detail_kicker: Label
var detail_title: Label
var detail_state: Label
var detail_body: Label
var detail_gate: Label
var miniaturas
var detail_icon: TextureRect
var route_progress: Label
var enter_button: Button
var menu_button: Button
var legend_button: Button
var center_button: Button
var map_title: Label
var toast: Label
var modal: Control
var modal_panel: PanelContainer
var modal_stack: VBoxContainer
var close_button: Button
var return_focus: Control
var keyboard_hint:Label
var motion_enabled := true
var _modal_tween: Tween
var _toast_tween: Tween
var menu_open := false

func _ready() -> void:
	theme = RitualDesign.get_theme()
	motion_enabled = MapRitualDesign.motion_enabled
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()

func _panel(rect: Rect2) -> PanelContainer:
	var panel := PanelContainer.new()
	add_child(panel)
	MapRitualDesign.place(panel,rect)
	return panel
func _stack(parent: Node,gap: int = 12) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",gap)
	parent.add_child(box)
	return box
func _text(parent: Node,text: String,font_size: int,color: Color = RitualDesign.IVORY,serif: bool = false) -> Label:
	var label := RitualDesign.label(text,font_size,color,serif)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label
func _build() -> void:
	var header := _panel(Rect2(24,24,1872,82))
	header.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	header.offset_left = 24;header.offset_right = -24;header.offset_top = 24;header.offset_bottom = 106
	header.add_theme_stylebox_override("panel",RitualDesign.box(RitualDesign.INK,RitualDesign.BRONZE,1,12))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",14)
	header.add_child(row)
	var name := _text(row,"Valdris",34,RitualDesign.IVORY,true)
	name.custom_minimum_size.x = 148
	var subtitle := _text(row,"CARTA DE EXPEDICIÓN",16,RitualDesign.GOLD)
	subtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var deck := MapRitualDesign.button("MAZO",preload("res://art/ui/map/deck.svg"))
	row.add_child(deck);deck.pressed.connect(func(): deck_requested.emit())
	var codex := MapRitualDesign.button("CÓDICE",preload("res://art/ui/map/codex.svg"))
	row.add_child(codex)
	preload("res://scripts/ui/ritual/sello_codice.gd").montar(codex)
	codex.pressed.connect(func(): codex_requested.emit())
	legend_button = MapRitualDesign.button("SÍMBOLOS",preload("res://art/ui/map/legend.svg"))
	row.add_child(legend_button);legend_button.pressed.connect(open_legend)
	menu_button = MapRitualDesign.button("MENÚ · ESC",preload("res://art/ui/map/menu.svg"))
	row.add_child(menu_button);menu_button.pressed.connect(open_menu)
	if RunState.letania:
		subtitle.text="✧    CARTA CELESTE"
		for button in [deck,codex,legend_button,menu_button]:
			preload("res://scripts/ui/ritual/journal.gd").link(button)
			button.custom_minimum_size.x=158
			button.text=button.text.capitalize()

	var side := _panel(Rect2(24,126,324,930))
	side.anchor_bottom = 1;side.offset_bottom = -24
	var side_scroll := ScrollContainer.new()
	side_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side.add_child(side_scroll)
	var stack := _stack(side_scroll,15)
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text(stack,"LA PORTADORA",12,RitualDesign.GOLD)
	_text(stack,"Clea",32,RitualDesign.IVORY,true)
	route_progress = _text(stack,"TRAMO 01 / 15",14,RitualDesign.MUTED)
	status_stack = _stack(stack,12)
	_text(stack,"RELIQUIAS",12,RitualDesign.GOLD)
	var relic_scroll := ScrollContainer.new()
	relic_scroll.custom_minimum_size.y = 66
	relic_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	stack.add_child(relic_scroll)
	relic_stack = _stack(relic_scroll,6)
	relic_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var divider := HSeparator.new();stack.add_child(divider)
	detail_kicker = _text(stack,"DESTINO",12,RitualDesign.GOLD)
	detail_icon = TextureRect.new()
	detail_icon.custom_minimum_size = Vector2(44,44)
	detail_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	detail_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	stack.add_child(detail_icon)
	detail_title = _text(stack,"Elige una senda",25,RitualDesign.IVORY,true)
	detail_state = _text(stack,"RUTAS ABIERTAS",12,RitualDesign.GOLD)
	detail_body = _text(stack,"Enfoca un símbolo para conocer su destino. Solo puedes viajar a los nodos conectados a tu posición.",17,RitualDesign.MUTED)
	detail_gate = _text(stack,"",14,RitualDesign.MUTED)
	enter_button = MapRitualDesign.button("VIAJAR AL DESTINO")
	enter_button.theme_type_variation = "RitualPrimary"
	enter_button.disabled = true
	stack.add_child(enter_button);enter_button.pressed.connect(func(): destination_requested.emit())
	var spacer := Control.new();spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL;stack.add_child(spacer)
	_text(stack,"La ciudad recuerda cada paso.",15,RitualDesign.MUTED,true)

	var route_header := _panel(Rect2(372,126,1524,70))
	route_header.anchor_right = 1;route_header.offset_right = -24
	route_header.add_theme_stylebox_override("panel",RitualDesign.box(RitualDesign.INK,RitualDesign.BRONZE,1,8))
	var route_row := HBoxContainer.new();route_row.add_theme_constant_override("separation",14);route_header.add_child(route_row)
	map_title = _text(route_row,"Las ruinas de Valdris",27,RitualDesign.IVORY,true)
	map_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_button = MapRitualDesign.button("MI POSICIÓN",preload("res://art/ui/map/location.svg"))
	route_row.add_child(center_button);center_button.pressed.connect(func(): center_requested.emit())
	var footer := _panel(Rect2(372,1000,1524,56))
	footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	footer.offset_left = 372;footer.offset_right = -24;footer.offset_top = -80;footer.offset_bottom = -24
	footer.add_theme_stylebox_override("panel",RitualDesign.box(RitualDesign.INK,RitualDesign.BRONZE,1,10))
	var footrow := HBoxContainer.new();footrow.add_theme_constant_override("separation",18);footer.add_child(footrow)
	var direction := _text(footrow,"↑ HACIA EL UMBRAL",13,RitualDesign.GOLD)
	direction.autowrap_mode = TextServer.AUTOWRAP_OFF
	direction.custom_minimum_size.x = 180
	var hint := _text(footrow,"Rueda: explorar  ·  Tab: elegir destino  ·  Intro: viajar",14,RitualDesign.MUTED)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.autowrap_mode = TextServer.AUTOWRAP_OFF
	toast = _text(footrow,"",14,RitualDesign.GOLD)
	toast.autowrap_mode = TextServer.AUTOWRAP_OFF
	var debug_space := Control.new();debug_space.custom_minimum_size.x = 84;footrow.add_child(debug_space)
	_build_modal()
	for panel in [header,side,route_header,footer,modal_panel]:
		var ink:=RitualDesign.box(Color("100f0ded"),Color("90734288"),0,14)
		ink.border_width_bottom=1
		panel.add_theme_stylebox_override("panel",ink)
		preload("res://scripts/ui/ritual/firmamento.gd").mount(panel,12.)
		panel.get_node("Firmamento").modulate.a=.19
	for action in [center_button,enter_button]:
		preload("res://scripts/ui/ritual/journal.gd").link(action)
	center_button.text="Mi posición"
	enter_button.text="Viajar al destino"
	keyboard_hint=hint

func _build_modal() -> void:
	modal = Control.new();add_child(modal)
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new();modal.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0,0,0,.8)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var center := CenterContainer.new();modal.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal_panel = PanelContainer.new();center.add_child(modal_panel)
	modal_panel.custom_minimum_size.x = 710
	modal_stack = _stack(modal_panel,18)
	modal.hide()

func _clear_modal() -> void:
	for child in modal_stack.get_children():
		modal_stack.remove_child(child);child.queue_free()
func _show_modal() -> void:
	return_focus = get_viewport().gui_get_focus_owner()
	modal.show();modal.modulate.a = 0 if motion_enabled else 1
	if _modal_tween: _modal_tween.kill()
	if motion_enabled:
		_modal_tween = create_tween()
		_modal_tween.tween_property(modal,"modulate:a",1,.18)
	var controls: Array[Control] = []
	for child in modal_stack.find_children("*","BaseButton",true,false): controls.append(child)
	for i in controls.size():
		var next := controls[(i+1)%controls.size()]
		var previous := controls[(i+controls.size()-1)%controls.size()]
		controls[i].focus_next = controls[i].get_path_to(next)
		controls[i].focus_previous = controls[i].get_path_to(previous)
		controls[i].focus_neighbor_bottom = controls[i].get_path_to(next)
		controls[i].focus_neighbor_top = controls[i].get_path_to(previous)
		controls[i].focus_neighbor_left = NodePath(".")
		controls[i].focus_neighbor_right = NodePath(".")
	close_button.grab_focus()
func close_modal() -> void:
	if _modal_tween: _modal_tween.kill()
	modal.hide();menu_open = false
	if is_instance_valid(return_focus): return_focus.grab_focus()
func open_menu() -> void:
	if modal.visible: return
	_clear_modal();menu_open = true
	_text(modal_stack,"LA EXPEDICIÓN SE DETIENE",13,RitualDesign.GOLD)
	_text(modal_stack,"Entre las ruinas",38,RitualDesign.IVORY,true)
	_text(modal_stack,"Tu ruta, tu mazo y tus reliquias se conservan al guardar y salir.",18,RitualDesign.MUTED)
	close_button = MapRitualDesign.button("CONTINUAR LA EXPEDICIÓN")
	close_button.theme_type_variation = "RitualPrimary"
	modal_stack.add_child(close_button);close_button.pressed.connect(close_modal)
	var motion := MapRitualDesign.button("MOVIMIENTO AMBIENTAL: " + ("ACTIVO" if motion_enabled else "REDUCIDO"))
	motion.toggle_mode = true;motion.button_pressed = motion_enabled
	motion.custom_minimum_size.y = 48;modal_stack.add_child(motion)
	motion.toggled.connect(func(enabled):
		motion.text = "MOVIMIENTO AMBIENTAL: " + ("ACTIVO" if enabled else "REDUCIDO")
		motion_enabled = enabled;MapRitualDesign.motion_enabled = enabled;motion_changed.emit(enabled)
	)
	var exit := MapRitualDesign.button("GUARDAR Y SALIR AL MENÚ")
	modal_stack.add_child(exit);exit.pressed.connect(func(): exit.disabled = true;exit_requested.emit())
	_show_modal()
func open_legend() -> void:
	if modal.visible: return
	_clear_modal()
	_text(modal_stack,"LAS MARCAS DE LA CIUDAD",13,RitualDesign.GOLD)
	_text(modal_stack,"Símbolos de la ruta",38,RitualDesign.IVORY,true)
	var green=preload("res://scripts/map/verde.gd")
	var celestial:bool=green.green()
	var kinds:Array=["B","E","A","R","T","?","Q","V"] if celestial else [0,4,1,2,3]
	for kind in kinds:
		var row := HBoxContainer.new();row.add_theme_constant_override("separation",18);modal_stack.add_child(row)
		var icon := TextureRect.new();icon.texture = green.icon(kind) if celestial else MapRitualDesign.ICONS[kind]
		icon.custom_minimum_size = Vector2(44,44);icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE;icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.self_modulate = RitualDesign.GOLD if celestial else MapRitualDesign.accent(kind);row.add_child(icon)
		var marca:String=kind if celestial else miniaturas.TIPOS[kind]
		if miniaturas.textura(marca):
			icon.texture=miniaturas.textura(marca)
			icon.self_modulate=Color.WHITE
			icon.custom_minimum_size=Vector2(64,64)
		var column := _stack(row,5);column.custom_minimum_size.x = 530
		_text(column,green.ROOMS[kind][0] if celestial else MapRitualDesign.title(kind),22,RitualDesign.IVORY,true)
		_text(column,green.ROOMS[kind][2] if celestial else MapRitualDesign.description(kind),16,RitualDesign.MUTED)
	_text(modal_stack,"Dorado · selección     Azul · rutas abiertas\nLas rutas especiales aparecen según tu cordura.",16,RitualDesign.GOLD)
	close_button = MapRitualDesign.button("VOLVER AL MAPA")
	modal_stack.add_child(close_button);close_button.pressed.connect(close_modal)
	_show_modal()
func notify(message: String) -> void:
	toast.text = message;toast.modulate.a = 1
	if _toast_tween: _toast_tween.kill()
	_toast_tween = create_tween();_toast_tween.tween_interval(3)
	_toast_tween.tween_property(toast,"modulate:a",0,.3)
