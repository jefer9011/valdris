extends Control
## Tres láminas del reino. La presentación no usa el generador aleatorio del combate.
const ART = ["res://art/trigo/campo.png","res://art/escenarios/capitan.png","res://art/escenarios/testigo.png"]
const CHAPTER = ["Las afueras","Salón del Velo","Tribunal Sumergido"]
const GOLD = [Color("ffcd86"),Color("f5da92"),Color("a1e8dd")]
const Journal=preload("res://scripts/ui/ritual/journal.gd")
var plate:TextureRect
var menu:VBoxContainer
var selection:VBoxContainer
var title:Label
var picker:HBoxContainer
var variant:=0
var clock:=0.
var fading:Tween
var dust:Control
var seal:Label
var options:VBoxContainer

func setup(host):
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	menu=host.get_node("VBoxContainer")
	selection=host.slot_container
	title=menu.get_node("Logo")
	menu.add_theme_constant_override("separation",26)
	menu.mouse_filter=MOUSE_FILTER_IGNORE
	title.add_theme_font_override("font",RitualDesign.heading_font())
	title.add_theme_constant_override("shadow_offset_y",5)
	title.add_theme_color_override("font_shadow_color",Color("05040abb"))
	plate=TextureRect.new()
	plate.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	plate.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(plate)
	plate.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	plate.mouse_filter=MOUSE_FILTER_IGNORE
	dust=Control.new()
	add_child(dust)
	dust.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	dust.mouse_filter=MOUSE_FILTER_IGNORE
	dust.draw.connect(_sky)
	preload("res://scripts/ui/ritual/firmamento.gd").mount(dust,104.,22.)
	_make_wisps()
	seal=RitualDesign.label("",19,RitualDesign.GOLD,true)
	seal.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	menu.add_child(seal)
	menu.move_child(seal,0)
	var tutorial:=Button.new()
	tutorial.name="Tutorial"
	tutorial.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	tutorial.text="Tutorial de Clea"
	tutorial.pressed.connect(host._practice)
	host.main_container.add_child(tutorial)
	host.main_container.move_child(tutorial,1)
	var ensayo := Button.new()
	ensayo.name = "EnsayoEscucha"
	ensayo.text = "La Escucha · ensayo"
	ensayo.tooltip_text = "Recuerdos, vínculos, testimonios y rescate. No modifica tus partidas."
	ensayo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ensayo.pressed.connect(func(): preload("res://scripts/combat/escucha.gd").ensayo(host, ensayo))
	host.main_container.add_child(ensayo)
	host.main_container.move_child(ensayo, 2)
	var libro := Button.new()
	libro.name = "Bestiario"
	libro.text = "Bestiario de ensayo"
	libro.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	libro.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/ui/bestiario.tscn"))
	host.main_container.add_child(libro)
	host.main_container.move_child(libro, 3)
	for b in host.main_container.get_children():
		Journal.link(b)
		b.custom_minimum_size=Vector2(330,56)
		b.add_theme_font_size_override("font_size",26)
		preload("res://scripts/ui/ritual/firmamento.gd").mount(b,24.)
	host.main_container.get_node("EnterButton").text="Adentrarse"
	host.main_container.get_node("ExitButton").text="Salir"
	picker=HBoxContainer.new()
	add_child(picker)
	picker.set_anchors_preset(PRESET_CENTER_BOTTOM)
	picker.grow_horizontal=GROW_DIRECTION_BOTH
	picker.offset_left=-330
	picker.offset_right=330
	picker.offset_top=-94
	picker.offset_bottom=-36
	picker.alignment=BoxContainer.ALIGNMENT_CENTER
	for i in 3:
		var b:=Button.new()
		picker.add_child(b)
		b.text=["I","II","III"][i]
		b.accessibility_name=CHAPTER[i]
		b.tooltip_text=CHAPTER[i]
		Journal.link(b)
		b.custom_minimum_size=Vector2(86,54)
		b.add_theme_font_size_override("font_size",24)
		b.pressed.connect(choose.bind(i))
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
	choose(0)

func polish(b:Button):
	Journal.link(b)
	for state in ["normal","hover","pressed","focus"]:
		var box:=RitualDesign.reading_panel(RitualDesign.GOLD,15)
		box.bg_color=Color("130f19bd") if state=="normal" else Color("473021d9")
		if state=="focus":box.draw_center=false
		box.set_border_width_all(1)
		box.border_color=Color("bf965b19") if state=="normal" else Color("ffe2a660")
		b.add_theme_stylebox_override(state,box)

func choose(i:int):
	variant=i
	plate.texture=load(ART[i])
	if fading:fading.kill()
	plate.modulate.a=0
	fading=create_tween()
	fading.tween_property(plate,"modulate:a",1.,.68)
	for j in 3:
		var tab:=picker.get_child(j) as Button
		tab.modulate.a=1. if i==j else .78
		var tab_style:=RitualDesign.reading_panel(GOLD[i],0)
		tab_style.bg_color=Color("100b1491")
		if j!=i:tab_style.set_border_width_all(0)
		tab.add_theme_stylebox_override("normal",tab_style)
	_layout()

func _layout():
	if not is_instance_valid(picker):return
	var archive:=selection.visible
	picker.visible=not archive
	_place_sky(archive)
	title.text="Expediciones" if archive else "V A L D R I S"
	title.add_theme_font_size_override("font_size",54 if archive else 96)
	title.add_theme_color_override("font_color",GOLD[variant].lightened(.24))
	seal.text="✧     ARCHIVO DEL REINO     ✧" if archive else "───    "+CHAPTER[variant].to_upper()+"    ───"
	seal.add_theme_color_override("font_color",GOLD[variant])
	var center:float=.5 if archive else [.50,.275,.725][variant]
	menu.anchor_left=center
	menu.anchor_right=center
	menu.offset_left=-365
	menu.offset_right=365
	menu.offset_top=-240 if archive else -225
	menu.offset_bottom=240 if archive else 175

func _process(dt):
	clock+=dt
	if menu and clock<1.4:
		menu.modulate.a=smoothstep(.02,.82,clock)
	if dust:dust.queue_redraw()

func _sky():
	var focus:=menu.get_rect().get_center()
	dust.draw_rect(Rect2(Vector2.ZERO,size),Color("08051066" if selection.visible else "08051036"))
	for n in 32:
		dust.draw_circle(focus,210+n*17,Color(.024,.014,.04,.044),true,-1,true)
	var tint:Color=GOLD[variant]
	if not selection.visible:
		var center:=menu.position+seal.position+Vector2(seal.size.x*.5,-64)
		var ink:=Color(tint,.67+.12*sin(clock*1.4))
		for radius in [27,33]:
			dust.draw_arc(center,radius,.16,PI-.16,48,ink,1.4,true)
			dust.draw_arc(center,radius,PI+.16,TAU-.16,48,ink,1.4,true)
		for k in 12:
			var axis:=Vector2.from_angle(TAU*k/12.)
			dust.draw_line(center+axis*34,center+axis*(49 if k%3==0 else 39),ink,1.6,true)
		for side in [-1,1]:
			var edge:=center+Vector2(55*side,0)
			dust.draw_line(edge,edge+Vector2(72*side,0),Color(tint,.4),1,true)
		var pulse:=5.+sin(clock*1.4)
		dust.draw_colored_polygon([center+Vector2.UP*24,center+Vector2.RIGHT*pulse,center+Vector2.DOWN*24,center+Vector2.LEFT*pulse],ink)
	if not selection.visible:_constellations()
	for i in 154:
		var t:float=clock*(.018+.004*(i%8))
		var y:=fposmod(i*.618-t,1.)
		var x:=fposmod(i*.317+sin(t*7+i)*.024+t*[.64,-.07,-.26][variant],1.)
		var point:=Vector2(x,y)*size
		var r:=1.1+(i%5)*.42
		var alpha:=sin(y*PI)*(.48+.32*sin(i+clock*1.5))
		dust.draw_circle(point,r*3.5,Color(tint,alpha*.11),true,-1,true)
		dust.draw_circle(point,r,Color(tint,alpha),true,-1,true)

# Coordenadas de las estrellas en la pintura de referencia (1920 × 1080).
# Espigas al viento, pliegues del dosel y arcos del astrolabio.
const FIGURES=[
	[[[8,198],[92,126],[155,142],[217,82],[320,65],[383,25],[497,40]],
	 [[1515,1035],[1624,978],[1699,1003],[1810,940],[1868,858],[1912,873]]],
	[[[1502,19],[1614,74],[1710,46],[1828,124],[1805,217],[1875,277],[1899,412]],
	 [[18,741],[78,838],[51,918],[160,980],[267,958],[327,1061]]],
	[[[16,284],[45,182],[132,116],[251,78],[360,109],[427,63],[560,44]],
	 [[1344,1066],[1488,996],[1570,1009],[1692,944],[1786,865],[1839,754],[1903,726]]]
]
var wisps:Array[ColorRect]=[]

func _make_wisps():
	for i in 2:
		var w:=ColorRect.new()
		w.mouse_filter=MOUSE_FILTER_IGNORE
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://scripts/ui/ritual/bruma.gdshader")
		mat.set_shader_parameter("clouds",preload("res://scripts/ui/ritual/firmamento.gd").cloud)
		mat.set_shader_parameter("seed_offset",.47*i)
		w.material=mat
		dust.add_child(w)
		wisps.append(w)

func _place_sky(archive:bool):
	dust.get_node("Firmamento").visible=archive
	for i in wisps.size():
		var w:=wisps[i]
		w.visible=not archive
		var path:Array=FIGURES[variant][i]
		var start:=_star_at(path.front())
		var end:=_star_at(path.back())
		w.size=Vector2(start.distance_to(end)*1.72,410 if variant==2 else 346)
		w.pivot_offset=w.size*.5
		var centroid:=Vector2.ZERO
		for pair in path:centroid+=_star_at(pair)
		w.position=centroid/path.size()-w.pivot_offset
		w.rotation=start.angle_to_point(end)

func _star_at(pair:Array)->Vector2:
	return Vector2(pair[0],pair[1])*size/Vector2(1920,1080)

func _constellations():
	var gold:=Color("ffda91")
	for side in 2:
		var path:Array=FIGURES[variant][side]
		var previous:=Vector2.ZERO
		for k in path.size():
			var t:=clock*.54+k*1.71+side*3.5
			var p:=_star_at(path[k])+Vector2(sin(t),cos(.78*t))*5.
			if k:
				var alpha:=.51+.16*sin(t)
				_draw_link(previous,p,Color(gold,alpha),side,k)
			var r:=(3.1 if k%3==1 else 1.85)+.48*cos(t*2.)
			dust.draw_circle(p,r*4.,Color(gold,.085),true,-1,true)
			dust.draw_circle(p,r,gold,true,-1,true)
			if k%3==1:
				for axis in [Vector2.RIGHT,Vector2.DOWN]:
					dust.draw_line(p-axis*r*3.,p+axis*r*3.,Color(gold,.83),1.3,true)
			previous=p

func _draw_link(a:Vector2,b:Vector2,tint:Color,side:int,index:int):
	var bend:Vector2=Vector2.from_angle(a.angle_to_point(b)+PI*.5)*[6.,-3.,10.][variant]*cos(index*.94+side)
	var last:=a
	for n in range(1,13):
		var u:=n/12.
		var point:=a.lerp(b,u)+bend*(4.*u*(1.-u))
		var beam:=maxf(0.,1.-abs(fposmod(clock*.52+side*2.-index-u+4.,8.)-4.)*2.)
		dust.draw_line(last,point,Color(tint,tint.a+.34*beam),1.4,true)
		last=point
