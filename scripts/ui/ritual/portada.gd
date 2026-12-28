extends Control
## La piedra. Los botones del juego conservan el foco, las señales y la accesibilidad.
const Journal = preload("res://scripts/ui/ritual/journal.gd")
const Escenario = preload("res://scripts/ui/ritual/piedra/escenario.gd")
var escena := Escenario.new()
var menu: VBoxContainer
var selection: VBoxContainer
var entradas: VBoxContainer
var title: Label
var options: VBoxContainer
var variant := 0
var palabra := ""
var botones: Array[Button] = []

func setup(host) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(escena)
	menu = host.get_node("VBoxContainer")
	menu.mouse_filter = MOUSE_FILTER_IGNORE
	selection = host.slot_container
	entradas = host.main_container
	title = menu.get_node("Logo")
	title.text = "Expediciones"
	title.add_theme_font_override("font",RitualDesign.heading_font())
	title.add_theme_font_size_override("font_size",54)
	title.add_theme_color_override("font_color",Color("eed8a3"))
	menu.add_theme_constant_override("separation",26)
	entradas.add_theme_constant_override("separation",0)
	entradas.get_node("EnterButton").text = "Adentrarse"
	entradas.get_node("ExitButton").text = "Salir"
	var tutorial:=Button.new()
	tutorial.name="Tutorial"
	tutorial.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	tutorial.text="El primer juramento · Tutorial"
	tutorial.pressed.connect(host._practice)
	host.main_container.add_child(tutorial)
	host.main_container.move_child(tutorial,1)
	var ensayo := Button.new()
	ensayo.name = "EnsayoEscucha"
	ensayo.text = "La Escucha"
	ensayo.tooltip_text = "Recuerdos, vínculos, testimonios y rescate. No modifica tus partidas."
	ensayo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ensayo.pressed.connect(_escuchar.bind(host, ensayo))
	host.main_container.add_child(ensayo)
	host.main_container.move_child(ensayo, 2)
	var libro := Button.new()
	libro.name = "Bestiario"
	libro.text = "Bestiario"
	libro.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	libro.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/ui/bestiario.tscn"))
	host.main_container.add_child(libro)
	host.main_container.move_child(libro, 3)
	for b: Button in entradas.get_children():
		var i := botones.size()
		botones.append(b)
		b.accessibility_name = b.text
		b.self_modulate.a = 0.
		b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		b.focus_mode = FOCUS_ALL
		b.add_theme_font_size_override("font_size",18)
		b.mouse_entered.connect(_apuntar.bind(b))
		b.focus_entered.connect(escena.elegir.bind(i))
		b.button_down.connect(escena.confirmar)
	for i in 5:
		var b := botones[i]
		b.focus_neighbor_top = b.get_path_to(botones[posmod(i-1,5)])
		b.focus_neighbor_bottom = b.get_path_to(botones[(i+1)%5])
	var config:=Button.new()
	config.text="Preparar expedición   +"
	Journal.link(config)
	selection.add_child(config)

	options=VBoxContainer.new()
	selection.add_child(options)

	for item in [host.profile,host.school,host.ring_trial,host.trial,host.captain_trial,host.dancer_trial,host.debt_trial]:
		item.reparent(options,false)
		item.add_theme_font_size_override("font_size",19)
		item.add_theme_color_override("font_color",RitualDesign.IVORY)
	selection.move_child(config,3)
	selection.move_child(options,4)
	options.hide()
	config.pressed.connect(func():
		options.visible=not options.visible
		config.text="Preparar expedición   −" if options.visible else "Preparar expedición   +")
	for i in 3:
		var slot:=selection.get_node("Slot%d/SelectButton"%i) as Button
		polish(slot)
		preload("res://scripts/ui/ritual/firmamento.gd").mount(slot,30.)
		slot.custom_minimum_size=Vector2(610,76)
		slot.alignment=HORIZONTAL_ALIGNMENT_LEFT
		var remove:=selection.get_node("Slot%d/DeleteButton"%i) as TextureButton
		remove.tooltip_text="Borrar partida y progreso"
	Journal.link(selection.get_node("BackButton"))
	selection.get_node("BackButton").text="Volver"
	selection.visibility_changed.connect(_layout)
	resized.connect(_layout)
	_layout()
	botones[0].grab_focus()

func _apuntar(b: Button) -> void:
	if entradas.visible and not escena.lectura:
		b.grab_focus()

func _escuchar(host: Node, origen: Button) -> void:
	escena.lectura = true
	preload("res://scripts/combat/escucha.gd").ensayo(host, origen)
	host.get_child(-1).tree_exited.connect(func(): escena.lectura = false, CONNECT_ONE_SHOT)

func polish(b:Button):
	Journal.link(b)
	for state in ["normal","hover","pressed","focus"]:
		var box:=RitualDesign.reading_panel(RitualDesign.GOLD,15)
		box.bg_color=Color("130f19bd") if state=="normal" else Color("473021d9")
		if state=="focus":box.draw_center=false
		box.set_border_width_all(1)
		box.border_color=Color("bf965b19") if state=="normal" else Color("ffe2a660")
		b.add_theme_stylebox_override(state,box)

# Los gatillos de portada modifican la densidad de la bruma sin añadir rótulos.
func choose(i: int) -> void:
	variant = posmod(i,3)
	escena.bruma.set_shader_parameter("densidad",[1.,1.6,.48][variant])

func _layout() -> void:
	if not is_instance_valid(selection): return
	var factor := minf(size.x/Escenario.TAM.x,size.y/Escenario.TAM.y)
	escena.scale = Vector2.ONE*factor
	escena.position = (size-Escenario.TAM*factor)*.5
	escena.archivo = selection.visible
	title.visible = selection.visible
	if selection.visible:
		menu.set_anchors_preset(PRESET_CENTER)
		menu.offset_left = -365
		menu.offset_right = 365
		menu.offset_top = -240
		menu.offset_bottom = 240
		preload("res://scripts/ui/ritual/foco_eleccion.gd").preparar(selection.get_node("Slot0/SelectButton"))
	else:
		var origen := escena.position+Vector2(109.,405.)*factor
		menu.set_anchors_preset(PRESET_TOP_LEFT)
		menu.offset_left = origen.x
		menu.offset_top = origen.y
		menu.offset_right = origen.x+402.*factor
		menu.offset_bottom = origen.y+281.*factor
		for i in 5:
			botones[i].custom_minimum_size = Vector2(401.,[60.,57.,54.,54.,56.][i])*factor
		if get_viewport().gui_get_focus_owner() not in botones:
			botones[0].grab_focus()
	escena.tinta.queue_redraw()

func _process(_dt: float) -> void:
	if entradas:
		escena.opacidad = entradas.modulate.a

func _input(event: InputEvent) -> void:
	if not entradas or not entradas.visible or escena.lectura: return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var p := escena.to_local(event.position)
		if p.distance_to(escena.amuleto())<46.:
			escena.llamar()
		elif p.distance_to(Vector2(1617,889))<31.:
			escena.sonido.silenciar()
		else: return
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.ctrl_pressed or event.meta_pressed or event.alt_pressed: return
		palabra = (palabra+OS.get_keycode_string(event.keycode)).right(3)
		match event.keycode:
			KEY_M: escena.sonido.silenciar()
			KEY_P: escena.pausa = not escena.pausa
			KEY_W, KEY_S: botones[posmod(escena.activa+(1 if event.keycode==KEY_S else -1),5)].grab_focus()
			KEY_ESCAPE: botones[0].grab_focus()
			_:
				if palabra != "REY": return
				palabra = ""
				escena.llamar(true)
	else: return
	get_viewport().set_input_as_handled()
