extends RefCounted
## El mismo papel, tipos y orla para los encuentros y el botín.
const Metal=preload("res://scripts/ui/ritual/metal.gd")
static func frame(panel:PanelContainer,pad:=32):
	var edge:=RitualDesign.box(Color("171114fb"),Color("b28c56"),1,pad)
	edge.shadow_color=Color("060409aa")
	edge.shadow_size=30
	panel.add_theme_stylebox_override("panel",edge)
	if panel.has_meta("orla"):return
	panel.set_meta("orla",true)
	var wash:=GradientTexture2D.new()
	wash.gradient=Gradient.new()
	wash.gradient.colors=PackedColorArray([Color("43281cc0"),Color("120f12f0"),Color("2f1d19aa")])
	wash.gradient.offsets=PackedFloat32Array([0,.57,1])
	wash.fill_to=Vector2(1,.75)
	panel.draw.connect(func():
		var page:=Rect2(Vector2.ZERO,panel.size)
		panel.draw_texture_rect(wash,page.grow(-2),false)
		panel.draw_rect(page.grow(-11),Color("795838"),false,1.0,true)
		for x in [11.,panel.size.x-11.]:
			for y in [11.,panel.size.y-11.]:
				var p:=Vector2(x,y)
				panel.draw_colored_polygon(PackedVector2Array([p+Vector2.UP*6,p+Vector2.RIGHT*6,p+Vector2.DOWN*6,p+Vector2.LEFT*6]),Metal.GOLD)
	)
static func link(b:Button):
	Metal.button(b)
	b.add_theme_font_size_override("font_size",20)
	b.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	for state in ["hover","focus","pressed"]:
		var line:=RitualDesign.box(Color("c4915024"),Metal.GOLD,0,0)
		line.border_width_bottom=2
		b.add_theme_stylebox_override(state,line)
static func choice(b:Button,title:String,note:String):
	Metal.button(b)
	b.accessibility_name=title+" "+note
	var v:=VBoxContainer.new()
	v.mouse_behavior_recursive=Control.MOUSE_BEHAVIOR_DISABLED
	b.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left=22
	v.offset_right=-16
	v.alignment=BoxContainer.ALIGNMENT_CENTER
	v.add_child(RitualDesign.label("✧   "+title,24,Metal.IVORY,true))
	if note:
		var detail:=RitualDesign.label(note,20,Color("dcc6aa"))
		detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		v.add_child(detail)
	b.custom_minimum_size.y=86
	if b.disabled:v.modulate.a=.48
