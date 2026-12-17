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
	seal=RitualDesign.label("",19,RitualDesign.GOLD,true)
	seal.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	menu.add_child(seal)
	menu.move_child(seal,0)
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
	for i in 154:
		var t:float=clock*(.018+.004*(i%8))
		var y:=fposmod(i*.618-t,1.)
		var x:=fposmod(i*.317+sin(t*7+i)*.024+t*[.64,-.07,-.26][variant],1.)
		var point:=Vector2(x,y)*size
		var r:=1.1+(i%5)*.42
		var alpha:=sin(y*PI)*(.48+.32*sin(i+clock*1.5))
		dust.draw_circle(point,r*3.5,Color(tint,alpha*.11),true,-1,true)
		dust.draw_circle(point,r,Color(tint,alpha),true,-1,true)
