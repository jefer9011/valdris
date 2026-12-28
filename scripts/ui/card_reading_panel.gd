class_name CardReadingPanel
extends PanelContainer
## Visor común de combate, códice y mazo. La orla no captura el puntero.
const Escuela=preload("res://scripts/cards/escuela.gd")
var content:VBoxContainer
var scroll:=ScrollContainer.new()
var titulo:=Label.new()
var escuela:=Label.new()
var marco=preload("res://scripts/ui/orla_escuela.gd").new()
var compacto:=false

const Palanca = preload("res://scripts/ui/palanca_lectura.gd")
var lectura_progresiva:=false
var eje_lectura:=0.
var lector:=-1
var resto:=0.
var ayuda_lectura:=Label.new()

func detener_lectura():
	eje_lectura=0.
	resto=0.
	lector=-1
	set_process(false)

func _notification(what:int):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:detener_lectura()

func _input(e:InputEvent):
	if not e is InputEventJoypadMotion or e.axis!=JOY_AXIS_RIGHT_Y:return
	if not is_visible_in_tree() or not scroll.get_v_scroll_bar().visible:return
	if absf(e.axis_value)<=Palanca.UMBRAL:
		if e.device==lector:detener_lectura()
		return
	var foco=get_viewport().gui_get_focus_owner()
	if foco is Button and content.is_ancestor_of(foco):foco.release_focus()
	var fuerza:=remap(absf(e.axis_value),Palanca.UMBRAL,1.,0.,1.)
	if lectura_progresiva:
		# Movimiento fino cerca del centro, misma velocidad a fondo.
		fuerza=absf(Palanca.curva(e.axis_value))
		if signf(e.axis_value)!=signf(eje_lectura):resto=0.
	lector=e.device
	eje_lectura=signf(e.axis_value)*fuerza
	set_process(true)
	get_viewport().set_input_as_handled()

func _process(delta:float):
	if not is_visible_in_tree() or not scroll.get_v_scroll_bar().visible:
		detener_lectura()
		return
	resto+=eje_lectura*minf(delta,.05)*Palanca.VELOCIDAD
	var paso:=int(resto)
	resto-=paso
	scroll.scroll_vertical+=paso

func _actualizar_ayuda():
	ayuda_lectura.visible=scroll.get_v_scroll_bar().visible and not Input.get_connected_joypads().is_empty()

func _conexion(id:int,conectado:bool):
	if not conectado and id==lector:detener_lectura()
	_actualizar_ayuda()

func _ready():
	detener_lectura()
	visibility_changed.connect(detener_lectura)
	Input.joy_connection_changed.connect(_conexion)
	theme=RitualDesign.get_theme()
	compacto=custom_minimum_size.x<400 and size.x<400
	mouse_filter=MOUSE_FILTER_STOP
	var margen:=MarginContainer.new()
	add_child(margen)
	for lado in ["left","right"]:margen.add_theme_constant_override("margin_"+lado,16 if compacto else 42)
	margen.add_theme_constant_override("margin_top",125 if compacto else 176)
	margen.add_theme_constant_override("margin_bottom",25 if compacto else 44)
	margen.add_child(scroll)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	preload("res://scripts/ui/laton_carta.gd").barra(scroll)
	content=VBoxContainer.new()
	content.add_theme_constant_override("separation",18)
	content.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var interior:=MarginContainer.new()
	interior.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	interior.add_theme_constant_override("margin_right",12)
	interior.add_theme_constant_override("margin_bottom",12)
	scroll.add_child(interior)
	interior.add_child(content)
	marco.marco(self,4,"")
	for l in [titulo,escuela]:
		l.mouse_filter=MOUSE_FILTER_IGNORE
		marco.add_child(l)
	titulo.add_theme_font_override("font",RitualDesign.heading_font())
	titulo.add_theme_color_override("font_color",Color("f3dfbc"))
	titulo.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	titulo.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	titulo.offset_left=78 if compacto else 126
	titulo.offset_top=47 if compacto else 65
	titulo.offset_bottom=107 if compacto else 142
	titulo.offset_right=-36
	escuela.position=Vector2(titulo.offset_left,23 if compacto else 39)
	escuela.add_theme_font_size_override("font_size",13 if compacto else 15)

	ayuda_lectura.text="Palanca derecha  ↑ ↓   Leer"
	ayuda_lectura.mouse_filter=MOUSE_FILTER_IGNORE
	ayuda_lectura.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	ayuda_lectura.add_theme_font_size_override("font_size",15 if compacto else 17)
	ayuda_lectura.add_theme_color_override("font_color",RitualDesign.GOLD)
	marco.add_child(ayuda_lectura)
	ayuda_lectura.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	ayuda_lectura.offset_top=-25 if compacto else -38
	ayuda_lectura.offset_bottom=0
	scroll.get_v_scroll_bar().visibility_changed.connect(_actualizar_ayuda)
	_actualizar_ayuda()

func regla(texto:String,px:int)->RichTextLabel:
	var l:=RichTextLabel.new()
	l.bbcode_enabled=true
	l.fit_content=true
	l.scroll_active=false
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter=MOUSE_FILTER_IGNORE
	l.add_theme_font_override("normal_font",RitualDesign.heading_font())
	l.add_theme_font_size_override("normal_font_size",px-3 if compacto else px)
	l.add_theme_color_override("default_color",Color("ede1cc"))
	l.add_theme_constant_override("line_separation",5)
	l.text=KeywordRegistry.rich(texto)
	return l

const Laton=preload("res://scripts/ui/laton_carta.gd")

func bloque(titulo_bloque:String,tinta:Color,icono:="")->VBoxContainer:
	var bloque_ui:=VBoxContainer.new()
	bloque_ui.add_theme_constant_override("separation",7)
	content.add_child(bloque_ui)
	var cabecera:=HBoxContainer.new()
	cabecera.add_theme_constant_override("separation",10)
	bloque_ui.add_child(cabecera)
	if not icono.is_empty():
		var sello:=Control.new()
		sello.custom_minimum_size=Vector2(26,26)
		sello.mouse_filter=MOUSE_FILTER_IGNORE
		sello.draw.connect(Laton.glifo.bind(sello,icono,tinta))
		cabecera.add_child(sello)
	var nombre:=RitualDesign.label(titulo_bloque,15 if compacto else 18,tinta,true)
	nombre.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	cabecera.add_child(nombre)
	var hilo:=ColorRect.new()
	hilo.color=Color(tinta,.38)
	hilo.size_flags_horizontal=SIZE_EXPAND_FILL
	hilo.size_flags_vertical=SIZE_SHRINK_CENTER
	hilo.custom_minimum_size.y=1
	hilo.mouse_filter=MOUSE_FILTER_IGNORE
	cabecera.add_child(hilo)
	return bloque_ui

func section(t:String,texto:String):
	if texto.is_empty():return
	var caja:=bloque(t,RitualDesign.GOLD)
	var l:=RitualDesign.label(texto,18,RitualDesign.IVORY)
	l.add_theme_constant_override("line_spacing",4)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	caja.add_child(l)

func tramos(caja:VBoxContainer,mente:int):
	var tabla:=GridContainer.new()
	tabla.columns=2
	tabla.add_theme_constant_override("h_separation",15)
	tabla.add_theme_constant_override("v_separation",4)
	caja.add_child(tabla)
	for nivel in Glosario.SANITY_LEVELS:
		var tramo:=[nivel.min,100 if nivel.min==75 else nivel.min+24,nivel.name.capitalize()]
		var vigente:bool=mente>=tramo[0] and mente<=tramo[1]
		var tono:=Color("e2c3ff") if vigente else Color("c6b7a0")
		tabla.add_child(RitualDesign.label("%d–%d"%[tramo[0],tramo[1]],17,tono))
		tabla.add_child(RitualDesign.label(tramo[2]+("   ◆" if vigente else ""),17,tono))

func display(card:CardVisual,pagina:=""):
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
	detener_lectura()
	scroll.scroll_vertical=0
	var identity:=card.base_card_data
	var data:=card.card_data
	var k:=Escuela.grupo(identity.id)
	var tinta:Color=Escuela.INK[k]
	marco.k=k
	marco.pag="" if compacto else pagina
	marco.queue_redraw()
	add_theme_stylebox_override("panel",RitualDesign.box(Color("120f11fa"),Color(tinta,.52),1,0))
	escuela.text="ESCUELA DE "+Escuela.NAMES[k].to_upper() if k!=4 else "NEUTRAL"
	escuela.add_theme_color_override("font_color",tinta)
	titulo.text=data.card_name
	titulo.add_theme_font_size_override("font_size",(21 if compacto else 29) if titulo.text.length()>19 else (24 if compacto else 34))
	var objetivo:String=["CLEA","UN ENEMIGO","TODOS","SIN OBJETIVO"][data.targeting_mode]
	if data.is_aoe:objetivo="TODOS"
	var linea:=RitualDesign.label("%s    /    %s ENERGÍA    /    %s"%[CardVisual.TYPE_NAMES[data.card_type],card.cost_label.text,objetivo],14 if compacto else 16,Color("ccbba1"))
	linea.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	content.add_child(linea)
	if identity!=data:section("CARTA BASE",identity.card_name)
	if card.is_madness_blocked:section("SELLADA POR EL OJO","Recupera 25 de Cordura para volver a jugarla.")
	var base:=data.description.replace("Exhaust","Se agota").strip_edges()
	var efecto:=bloque("EFECTO",RitualDesign.GOLD)
	if base.length()>105:
		for frase in base.split(". ",false):
			efecto.add_child(regla(frase if frase==base or base.ends_with(frase) else frase+".",21))
	else:efecto.add_child(regla(base,22))
	var actual:=card.description_label.get_parsed_text().strip_edges().replace("\n","   ·   ")
	var cambia:=actual.nocasecmp_to(base)!=0 or card.cost_label.text!=str(data.energy_cost)
	if cambia and not card.combat_preview.is_empty() and not card.is_madness_blocked:
		var fondo:=PanelContainer.new()
		fondo.add_theme_stylebox_override("panel",RitualDesign.box(Color(tinta,.065),Color(tinta,.32),1,15))
		efecto.add_child(fondo)
		var caja:=VBoxContainer.new()
		caja.add_theme_constant_override("separation",8)
		fondo.add_child(caja)
		caja.add_child(RitualDesign.label("AL JUGARLA AHORA",15,tinta))
		caja.add_child(regla(actual,20))
		if card.cost_label.text!=str(data.energy_cost):
			caja.add_child(regla("Coste base de %d de Energía"%data.energy_cost,18))
	var terminos:=KeywordRegistry.glosario(data,card.description_label.get_parsed_text(),card.is_madness_blocked)
	for palabra in terminos:
		var texto:String=terminos[palabra]
		if palabra=="Sagrada" and data.damage>0:texto+=" El Ídolo Sangrante añade 2 de daño a este ataque."
		var encabezado:String=palabra.to_upper()
		if palabra=="Cordura" and not card.combat_preview.is_empty():encabezado+=" · %d / 100"%card.current_sanity
		var atributo:=bloque(encabezado,KeywordRegistry.accent_color(palabra),palabra)
		atributo.add_child(regla(texto,19))
		if palabra=="Cordura":tramos(atributo,card.current_sanity if not card.combat_preview.is_empty() else -1)
	var versiones:=[identity.version_murmullos,identity.version_rabia,identity.version_locura]
	for i in versiones.size():
		var v:CardData=versiones[i]
		if v:section(["FIRME · CORDURA 50–74","RABIA · CORDURA 25–49","EL OJO · CORDURA 0–24"][i],v.card_name+"\n"+v.description.replace("Exhaust","Se agota"))
	section("RELATO",identity.flavor_text)
