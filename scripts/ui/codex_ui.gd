class_name CodexUI
extends ColorRect

## Tres capítulos comparten el mismo pliego y conservan su posición de lectura.

signal closed

@onready var stats_label: Label = %StatsLabel
@onready var achievements_container: VBoxContainer = %AchievementsList
@onready var cards_container: GridContainer = %RescuedCardsGrid
@onready var detail_overlay: ColorRect = %DetailOverlay
@onready var detail_container: CenterContainer = %DetailContainer

const Sinergias = preload("res://scripts/ui/sinergias_codice.gd")
const CARD_SCENE = preload("res://scenes/cards/card_visual.tscn")

var _fuentes: Array[CardData] = []
var _en_partida := false
var _closing: bool = false
var _detail_card_data: CardData = null

const Hoja = preload("res://scripts/ui/hoja_visor.gd")
var giro
var capitulo := 0
var historial := ""
var _pendientes: Array[String] = []
var posiciones := [0, 0, 0]
@onready var tabs := [%Logros, %Cartas, %SynergyButton]

var navegacion=preload("res://scripts/ui/foco_archivo.gd").new()
var pie_original:String
var detalle_indice:=-1
var fundido:Tween
var lector:CardReadingPanel
var referencias:Array[Button]=[]

func _pie_lectura():
	if not is_instance_valid(lector) or not _detail_card_data:return
	if not navegacion.mando:
		%Pie.text="Esc   Volver al Códice"
		return
	var t=navegacion.teclas
	var pistas:=PackedStringArray()
	if cards_container.get_child_count()>1:pistas.append("← →   Cartas")
	if lector.scroll.get_v_scroll_bar().visible:pistas.append("↑ ↓   Apartados")
	if not referencias.is_empty():pistas.append("%s / %s   Vínculos"%[t[4],t[5]])
	pistas.append("%s   Volver"%t[1])
	%Pie.text="     ·     ".join(pistas)

func _soltar_vinculo():
	var foco=get_viewport().gui_get_focus_owner()
	if foco is Button and foco in referencias:foco.release_focus()

func _vinculo(paso:int):
	if referencias.is_empty():return
	lector.detener_lectura()
	var foco=get_viewport().gui_get_focus_owner()
	var i:=referencias.find(foco) if foco is Button else -1
	if i<0 and paso<0:i=0
	var enlace:=referencias[posmod(i+paso,referencias.size())]
	enlace.grab_focus()
	var grupo:Control=enlace
	while grupo!=lector.content and not grupo is PanelContainer:grupo=grupo.get_parent()
	lector.scroll.ensure_control_visible(grupo if grupo.size.y<lector.scroll.size.y else enlace)

func _apartado(paso:int):
	_soltar_vinculo()
	lector.detener_lectura()
	var barra:=lector.scroll.get_v_scroll_bar()
	var fin:=maxi(0,roundi(barra.max_value-barra.page))
	var actual:=lector.scroll.scroll_vertical
	var marcas:Array[int]=[0,fin]
	for bloque in lector.content.get_children():
		if bloque is VBoxContainer and bloque.get_index()>1:
			marcas.append(clampi(roundi(bloque.position.y),0,fin))
	marcas.sort()
	if paso<0:marcas.reverse()
	for y in marcas:
		if (y-actual)*paso>0:
			lector.scroll.scroll_vertical=actual+paso*mini(absi(y-actual),maxi(1,int(barra.page)-42))
			return

func _instalar_foco(carta:CardVisual):
	var marca:=Control.new()
	marca.mouse_filter=Control.MOUSE_FILTER_IGNORE
	marca.z_index=12
	carta.add_child(marca)
	marca.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	marca.hide()
	marca.draw.connect(_marcar.bind(marca))
	carta.focus_entered.connect(marca.show)
	carta.focus_exited.connect(marca.hide)

func _marcar(marca:Control):
	var oro:=Color("ffdc8a")
	var borde:=RitualDesign.box(Color.TRANSPARENT,oro,3,0)
	borde.set_corner_radius_all(13)
	marca.draw_style_box(borde,Rect2(Vector2.ZERO,marca.size).grow(-2))
	var x:=marca.size.x*.5
	var sello:=PackedVector2Array([Vector2(x-16,3),Vector2(x+16,3),Vector2(x,19)])
	marca.draw_colored_polygon(sello,oro)
	marca.draw_circle(Vector2(x,8),3,Color("301a0a"))

func enfocar(boton:=-1):
	if not visible or _closing or detail_overlay.visible or not navegacion.mando:return
	if %Libro.get_viewport()!=get_viewport():return
	var lista:Container=achievements_container if capitulo==0 else cards_container
	var scroll:ScrollContainer=%AchievementsScroll if capitulo==0 else %CardsScroll
	navegacion.mover(capitulo,lista,scroll,tabs[capitulo],boton)
	var t=navegacion.teclas
	%Pie.text="%s / %s   Capítulos     ·     %s   Volver"%[t[4],t[5],t[1]]
	if capitulo!=0 and cards_container.get_child_count():%Pie.text+="     ·     %s   Ampliar"%t[2]

var palanca := preload("res://scripts/ui/palanca_lectura.gd").new()

func _ready() -> void:
	add_child(palanca)
	visibility_changed.connect(palanca.parar)
	pie_original=%Pie.text
	theme = RitualDesign.get_theme()
	for titulo in [%Title, %Leyenda, %AchievementsHeading, %CollectionSummary, %StatsLabel, %Pie]:
		titulo.add_theme_font_override("font", RitualDesign.heading_font())
		titulo.add_theme_color_override("font_color", RitualDesign.GOLD if titulo in [%Leyenda,%Pie] else RitualDesign.IVORY)
	for scroll in [%AchievementsScroll, %CardsScroll]:
		preload("res://scripts/ui/laton_carta.gd").barra(scroll)
	for indice in tabs.size():
		var boton: Button = tabs[indice]
		boton.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		preload("res://scripts/ui/separador_codice.gd").new().montar(boton,indice)
		boton.toggled.connect(_alternar.bind(indice))
	var cierre := preload("res://scripts/ui/ritual/cierre_libro.gd")
	cierre.montar(%CloseButton)
	cierre.montar(%DetailCloseButton,"Volver al códice")
	%StatsLabel.max_lines_visible = 3
	%StatsLabel.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	%CloseButton.pressed.connect(_on_close_pressed)
	%DetailCloseButton.pressed.connect(_hide_card_detail)
	visible = false
	detail_overlay.visible = false
	detail_overlay.z_index = 50
	%Pie.z_index = 51
	%Pie.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail_overlay.gui_input.connect(_on_detail_overlay_gui_input)

func _alternar(activo: bool, indice: int):
	if activo: _pasar(indice)
	else: tabs[indice].set_pressed_no_signal(indice == capitulo)

func _ilustrar(carta: CardVisual):
	if capitulo == 0 or not is_instance_valid(carta) or detail_overlay.visible: return
	if navegacion.mando and not carta.has_focus() and get_viewport().gui_get_focus_owner() is CardVisual:return
	var data := carta.base_card_data
	%Papel.grabado(data.art_texture)
	%Leyenda.text = data.card_name
	if capitulo == 2:
		var nombres := PackedStringArray()
		for grupo in Sinergias.grupos(data,_fuentes).values():
			for otra in grupo.cartas:
				if not nombres.has(otra.card_name): nombres.append(otra.card_name)
		stats_label.text = "Combina con " + "  ·  ".join(nombres.slice(0,3))
		if nombres.size() > 3: stats_label.text += "  y %d más" % (nombres.size()-3)
	else:
		stats_label.text = data.description.replace("Exhaust","Se agota")

func _pagina(indice: int):
	capitulo = indice
	for i in tabs.size():
		tabs[i].set_pressed_no_signal(i == indice)
		tabs[i].get_child(0).actualizar()
	%AchievementsScroll.visible = indice == 0
	%AchievementsHeading.visible = indice == 0
	%CardsScroll.visible = indice != 0
	%CollectionSummary.visible = indice != 0
	estampando = ""
	_logro_cursor = ""
	_logro_foco = ""
	_resaltar_logro("")
	%Papel.grabado(null)
	%Title.text = ["Códice del Anillo Verde","Cartas rescatadas","Sinergias"][indice]
	if indice == 0:
		%Leyenda.text = "Huellas de tus viajes"
		stats_label.text = historial
		%EmptyCollection.hide()
	else:
		_mostrar_cartas(indice == 2)
		if cards_container.get_child_count():
			_ilustrar(cards_container.get_child(0))
		else:
			%Leyenda.text = "El archivo permanece vacío"
			stats_label.text = ""
	var scroll := %AchievementsScroll if indice == 0 else %CardsScroll
	scroll.set_deferred("scroll_vertical", posiciones[indice])
	enfocar.call_deferred()

func _animar() -> bool:
	return MapRitualDesign.motion_enabled and DisplayServer.get_name() != "headless"

func _hoja():
	giro = Hoja.new()
	giro.formato = %Libro.custom_minimum_size
	add_child(giro)
	return giro

func _pasar(indice: int):
	palanca.parar()
	if _closing or detail_overlay.visible or indice == capitulo: return
	var interrumpido: bool = is_instance_valid(giro) and not giro.is_queued_for_deletion()
	if interrumpido: giro.terminar()
	var previo := capitulo
	posiciones[previo] = %AchievementsScroll.scroll_vertical if previo == 0 else %CardsScroll.scroll_vertical
	var antes: TextureRect
	if _animar() and visible and not interrumpido:
		var imagen := get_viewport().get_texture().get_image()
		if imagen:
			var zona: Rect2 = %Libro.get_global_rect()
			var escala := Vector2(imagen.get_size()) / get_viewport_rect().size
			antes = TextureRect.new()
			antes.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			antes.custom_minimum_size = zona.size
			var pagina:=imagen.get_region(Rect2i(zona.position*escala,zona.size*escala))
			pagina.convert(Image.FORMAT_RGBA8)
			antes.texture = ImageTexture.create_from_image(pagina)
			add_child(antes)
	_pagina(indice)
	AudioManager.folio("broche", .94 + indice * .035)
	AudioManager.folio("hoja",1.04 if indice > previo else .96)
	if antes:
		var hoja=_hoja()
		hoja.aviso=enfocar
		hoja.iniciar(%Centro,antes,%Libro,signi(indice-previo),false)

func open() -> void:
	if not is_node_ready(): await ready
	if is_instance_valid(giro): giro.terminar()
	_closing = false
	navegacion.iniciar(self)
	%Pie.text=pie_original
	posiciones.fill(0)
	_update_content()
	_pagina(0)
	visible = true
	modulate.a = 1.
	if _animar():
		%Tabs.hide()
		%Pie.hide()
		_hoja().encuadernar(%Centro,false,_abierto)
		AudioManager.folio("abrir_libro")
	else: _abierto()

func _abierto():
	enfocar.call_deferred()
	%Tabs.show()
	%Pie.show()

func _on_close_pressed() -> void:
	palanca.parar()
	if _closing or not visible: return
	if is_instance_valid(giro): giro.terminar()
	_closing = true
	detail_overlay.hide()
	%Tabs.hide()
	%Pie.hide()
	if _animar():
		AudioManager.folio("cerrar_libro")
		_hoja().encuadernar(%Centro,true,_cerrado)
	else: _cerrado()

func _cerrado():
	hide()
	closed.emit()

const ESCENAS_LOGRO := {
	"AC_MARTIR":"ultima_plegaria", "AC_BASTION":"egida_de_rey",
	"AC_VERDUGO":"cosecha_roja", "AC_DESCENSO":"mirada_del_rey",
	"AC_DEVOTO":"plegaria_menor", "AV_PERFECTO":"escudo_de_la_fe"
}
var _laminas := {}
var _logro_cursor := ""
var _logro_foco := ""
var _logro_visible := ""
var estampando := ""

func preparar_lacre(id: String):
	estampando = id
	_refrescar_logro()

func revelar_lacre(id: String):
	if _logro_visible == id: %Papel.revelar_lamina()

func terminar_lacre(id: String):
	if estampando != id: return
	estampando = ""
	_refrescar_logro()


func _lamina(id: String) -> Texture2D:
	if not _laminas.has(id):
		var ruta := "res://art/codice/%s.res" % id
		if ESCENAS_LOGRO.has(id): ruta = "res://art/cards/%s.png" % ESCENAS_LOGRO[id]
		_laminas[id] = load(ruta)
	return _laminas[id]

func _puntero_logro(event: InputEvent, id: String):
	# Desplazar la lista con el mando también mueve filas bajo un cursor inmóvil.
	if event is InputEventMouseMotion and not event.relative.is_zero_approx() and _logro_cursor != id:
		_leer_logro(id,true,true)

func _entrar_logro(id: String):
	if _logro_foco.is_empty() or not _logro_cursor.is_empty():
		_leer_logro(id,true,true)

func _leer_logro(id: String, cursor: bool, entrar: bool):
	if capitulo != 0 or _closing: return
	if cursor:
		if not entrar and _logro_cursor != id: return
		_logro_cursor = id if entrar else ""
	else:
		_logro_foco = id if entrar else ""
		if entrar: _logro_cursor = ""
	# Al cruzar el borde entre dos filas se conserva el grabado hasta recibir la entrada.
	if entrar: _refrescar_logro()
	else: _refrescar_logro.call_deferred()

func _refrescar_logro():
	if capitulo != 0 or _closing or not visible: return
	var id := _logro_cursor if _logro_cursor != "" else _logro_foco
	if not estampando.is_empty(): id = estampando
	if id == _logro_visible: return
	_resaltar_logro(id)
	var tapada := not id.is_empty() and (id not in ProgressionManager.unlocked_achievements or id in ProgressionManager.unread_achievements)
	%Papel.grabado(null if id.is_empty() else _lamina(id),true,tapada,id.hash())
	%Leyenda.text = "Huellas de tus viajes" if id.is_empty() else ProgressionManager.JOURNAL[id].title

func _resaltar_logro(id: String):
	for panel in achievements_container.get_children():
		if panel is PanelContainer and (panel.name == _logro_visible or panel.name == id):
			panel.add_theme_stylebox_override("panel",panel.get_meta("destacado" if panel.name == id else "normal"))
	_logro_visible = id

func _record(id:String) -> void:
	var info:Dictionary = ProgressionManager.JOURNAL[id]
	var earned := ProgressionManager.unlocked_achievements.has(id)
	var goal:int = info.get("total",1)
	var progress:int = goal if earned else clampi(ProgressionManager.stats.get(info.get("stat",""),0),0,goal)
	var tint := RitualDesign.GOLD if earned else Color("a88a69")
	var panel := PanelContainer.new()
	panel.name = id
	panel.mouse_filter = MOUSE_FILTER_PASS
	panel.gui_input.connect(_puntero_logro.bind(id))
	panel.mouse_entered.connect(_entrar_logro.bind(id))
	panel.mouse_exited.connect(_leer_logro.bind(id,true,false))
	panel.focus_entered.connect(_leer_logro.bind(id,false,true))
	panel.focus_exited.connect(_leer_logro.bind(id,false,false))
	panel.focus_mode = FOCUS_ALL
	var base := RitualDesign.box(Color("47221538") if earned else Color.TRANSPARENT,Color(tint,.37),0,6)
	base.border_width_bottom = 1
	panel.add_theme_stylebox_override("panel",base)
	var destacado := RitualDesign.box(Color("75451e54"),RitualDesign.GOLD,0,6)
	destacado.border_width_left = 2
	destacado.border_width_bottom = 1
	panel.set_meta("normal",base)
	panel.set_meta("destacado",destacado)
	achievements_container.add_child(panel)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation",14)
	panel.add_child(fila)
	if earned:
		var sello := preload("res://scripts/ui/ritual/lacre_logro.gd").new()
		fila.add_child(sello)
		sello.montar(id,self,%AchievementsScroll,_pendientes.find(id))
	else:
		var numero := RitualDesign.label("%02d" % (ProgressionManager.JOURNAL.keys().find(id)+1),23,tint,true)
		numero.custom_minimum_size = Vector2(96,70)
		numero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		numero.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		fila.add_child(numero)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	column.size_flags_vertical = SIZE_SHRINK_CENTER
	column.add_theme_constant_override("separation",6)
	fila.add_child(column)
	var heading := HBoxContainer.new()
	column.add_child(heading)
	var titulo := RitualDesign.label(info.title,24,RitualDesign.GOLD if earned else Color("d2bfa8"),true)
	titulo.size_flags_horizontal = SIZE_EXPAND_FILL
	titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.add_child(titulo)
	if not earned and goal > 1:
		heading.add_child(RitualDesign.label("%d / %d" % [progress,goal],16,tint))
	var hint := RitualDesign.label(info.goal,18,Color("ebd9bb") if earned else Color("b9a794"),true)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(hint)
	if goal > 1 and not earned:
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.max_value = goal
		bar.value = progress
		bar.custom_minimum_size.y = 3
		for part in ["fill","background"]:
			bar.add_theme_stylebox_override(part,RitualDesign.box(tint if part=="fill" else Color("393036"),Color.TRANSPARENT,0,0))
		column.add_child(bar)

func _update_content() -> void:
	var s := ProgressionManager.stats
	historial = "Victorias  %d     ·     Caídas  %d\nEnemigos  %d     ·     Bloqueo  %d\nDaño  %d     ·     El Ojo  %d" % [
		s.runs_completed,s.runs_failed,s.enemies_killed,s.total_block_gained,s.total_damage_dealt,s.times_insane]
	for child in achievements_container.get_children():
		achievements_container.remove_child(child)
		child.queue_free()
	var count := 0
	for id in ProgressionManager.JOURNAL:
		if id in ProgressionManager.unlocked_achievements: count += 1
	find_child("AchievementsHeading",true,false).text = "Logros   ·   %d de %d" % [count,ProgressionManager.JOURNAL.size()]
	_pendientes = ProgressionManager.unread_achievements.duplicate()
	if not _pendientes.is_empty():
		achievements_container.add_child(RitualDesign.label("RECIÉN INSCRITOS",15,RitualDesign.GOLD))
		for id in _pendientes:
			if ProgressionManager.JOURNAL.has(id):_record(id)
	for vows in [false,true]:
		var section := "JURAMENTOS   ·   RESCATE" if vows else "PROEZAS   ·   ANILLO VERDE"
		achievements_container.add_child(RitualDesign.label(section,15,RitualDesign.GOLD))
		for earned in [true,false]:
			for id in ProgressionManager.JOURNAL:
				if id not in _pendientes and ProgressionManager.ACHIEVEMENT_CARDS.has(id) == vows and ProgressionManager.unlocked_achievements.has(id) == earned:
					_record(id)
	for fila in achievements_container.get_children():
		if fila is PanelContainer:
			for elemento in fila.find_children("*","Control",true,false):
				elemento.mouse_filter = MOUSE_FILTER_IGNORE
	achievements_container.get_parent().scroll_vertical = 0

	_en_partida = RunState.current_map != null and not RunState.current_deck.is_empty()
	_mostrar_cartas(false)

func _mostrar_cartas(sinergias: bool) -> void:
	for child in cards_container.get_children():
		cards_container.remove_child(child)
		child.queue_free()
	%CardsScroll.scroll_vertical = 0
	_fuentes.clear()
	if sinergias and _en_partida:
		var vistas := {}
		for carta in RunState.current_deck:
			if carta and not vistas.has(carta.id):
				vistas[carta.id] = true
				_fuentes.append(carta)
	else:
		for card_id in ProgressionManager.unlocked_cards:
			var rescatada = CardPoolManager.get_card(card_id)
			if rescatada:
				_fuentes.append(rescatada)
	for data in _fuentes:
		if sinergias and Sinergias.grupos(data, _fuentes).is_empty():
			continue
		var card_inst = CARD_SCENE.instantiate()
		cards_container.add_child(card_inst)
		var preview:CardData = data.duplicate()
		preview.folio_face = true
		card_inst.card_data = preview
		card_inst.view_mode = CardVisual.ViewMode.GRID
		card_inst.inspection_requested.connect(_show_card_detail)
		card_inst.mouse_entered.connect(_ilustrar.bind(card_inst))
		card_inst.focus_entered.connect(_ilustrar.bind(card_inst))
		_instalar_foco(card_inst)
		card_inst.focus_mode = Control.FOCUS_ALL
		preload("res://scripts/ui/gallery_hover.gd").attach(card_inst)
		card_inst.gui_input.connect(func(event: InputEvent):
			if event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT): _show_card_detail(card_inst)
		)
	%EmptyCollection.visible = cards_container.get_child_count() == 0
	%EmptyCollection.text = "No hay combinaciones entre estas cartas." if sinergias else "Aún no has rescatado cartas. Los logros abrirán este archivo."
	var origen := "Mazo actual" if _en_partida else "Rescatadas"
	var titulo := origen if sinergias else "Colección"
	%CollectionSummary.text = "%s   ·   %d" % [titulo, cards_container.get_child_count()]

func _show_card_detail(card_node: CardVisual) -> void:
	palanca.parar()
	if not is_instance_valid(card_node) or not is_instance_valid(card_node.card_data):
		return

	var cambiando:=detail_overlay.visible
	_soltar_vinculo()
	referencias.clear()
	AudioManager.folio("hoja" if cambiando else "alzar")
	detalle_indice=card_node.get_index()
	navegacion.indices[capitulo]=detalle_indice
	if fundido:fundido.kill()
	_detail_card_data = card_node.base_card_data
	for child in detail_container.get_children():
		detail_container.remove_child(child)
		child.queue_free()

	var row := HBoxContainer.new();row.add_theme_constant_override("separation",28)
	detail_container.add_child(row)
	var detail_card = CARD_SCENE.instantiate()
	row.add_child(detail_card)
	detail_card.card_data = _detail_card_data
	detail_card.view_mode = CardVisual.ViewMode.DETAIL
	detail_card.current_strength = 0
	detail_card.mouse_filter = Control.MOUSE_FILTER_PASS
	preload("res://scripts/ui/gallery_hover.gd").attach(detail_card)
	detail_card.update_sanity_values(RunState.player_current_sanity, SanityManager.Threshold.DORADO)
	var reading := CardReadingPanel.new();reading.custom_minimum_size = Vector2(556,700)
	if %SynergyButton.button_pressed:
		reading.custom_minimum_size = Vector2(590, 784)
	row.add_child(reading)
	reading.lectura_progresiva=true
	lector=reading
	reading.display(detail_card,"%02d  /  %02d"%[detalle_indice+1,cards_container.get_child_count()])
	if %SynergyButton.button_pressed:
		Sinergias.mostrar(reading, _detail_card_data, _fuentes, _en_partida)

		for enlace in reading.content.find_children("*","Button",true,false):
			referencias.append(enlace)
	detail_overlay.visible = true
	reading.scroll.get_v_scroll_bar().visibility_changed.connect(_pie_lectura)
	_pie_lectura()
	detail_overlay.modulate.a = 1.0 if cambiando else 0.0
	fundido = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
	if cambiando:
		if MapRitualDesign.motion_enabled:fundido.tween_property(row,"modulate:a",1.,.12).from(.7)
		else:fundido.kill()
	else:fundido.tween_property(detail_overlay,"modulate:a",1.,.18)

func _hide_card_detail() -> void:
	if not _detail_card_data:return
	if fundido:fundido.kill()
	AudioManager.folio("volver")
	_soltar_vinculo()
	referencias.clear()
	lector.detener_lectura()
	lector=null
	_detail_card_data = null
	fundido = create_tween().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	fundido.tween_property(detail_overlay, "modulate:a", 0.0, 0.12)
	fundido.tween_callback(func():
		detail_overlay.visible = false
		%Pie.text=pie_original
		enfocar()
		for child in detail_container.get_children():
			child.queue_free()
	)

func _on_detail_overlay_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT or event.button_index == MOUSE_BUTTON_RIGHT:
			_hide_card_detail()
			get_viewport().set_input_as_handled()

func _input(event: InputEvent) -> void:
	if not visible or _closing: return
	if event is InputEventMouseMotion and event.relative.length()>2 and not detail_overlay.visible:
		navegacion.mando=false
		%Pie.text=pie_original
	if not detail_overlay.visible and not is_instance_valid(giro):
		if palanca.entrada(event, %AchievementsScroll if capitulo == 0 else %CardsScroll): return
	var key:int=navegacion.entrada(event)
	if key>=0 or key==-2:
		get_viewport().set_input_as_handled()
		if key>=0 and is_instance_valid(giro) and not giro.is_queued_for_deletion():
			giro.terminar()
		if detail_overlay.visible:
			if not _detail_card_data:return
			_pie_lectura()
			if key in [JOY_BUTTON_B,JOY_BUTTON_X]:_hide_card_detail()
			elif key in [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN]:_apartado(1 if key==JOY_BUTTON_DPAD_DOWN else -1)
			elif key in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:_vinculo(1 if key==JOY_BUTTON_RIGHT_SHOULDER else -1)
			elif key in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT] and cards_container.get_child_count()>1:
				var i:=posmod(detalle_indice+(1 if key==JOY_BUTTON_DPAD_RIGHT else -1),cards_container.get_child_count())
				_show_card_detail(cards_container.get_child(i))
		elif key==JOY_BUTTON_B:_on_close_pressed()
		elif key in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
			_pasar(posmod(capitulo+(1 if key==JOY_BUTTON_RIGHT_SHOULDER else -1),tabs.size()))
		elif key in [JOY_BUTTON_A,JOY_BUTTON_X]:
			var foco=get_viewport().gui_get_focus_owner()
			if capitulo!=0 and foco is CardVisual and foco.get_parent()==cards_container:_show_card_detail(foco)
			else:enfocar()
		elif key>=JOY_BUTTON_DPAD_UP and key<=JOY_BUTTON_DPAD_RIGHT:enfocar(key)
		return
	if event.is_action_pressed("ui_cancel"):
		if detail_overlay.visible: _hide_card_detail()
		else: _on_close_pressed()
	elif not detail_overlay.visible and event.is_pressed() and not event.is_echo():
		var paso := 0
		if event is InputEventKey:
			if event.keycode == KEY_Q: paso = -1
			if event.keycode == KEY_E: paso = 1
		if not paso: return
		_pasar(posmod(capitulo + paso, 3))
	else: return
	get_viewport().set_input_as_handled()
