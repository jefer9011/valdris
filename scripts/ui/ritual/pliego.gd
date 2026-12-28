extends Control
## Pliegos del Anillo Verde. La ilustración, el relato y las decisiones comparten una sola orla.
const D = preload("res://scripts/ui/ritual/ritual_design.gd")
const Green = preload("res://scripts/map/verde.gd")
const RECURSOS={"blood":"vida","heal":"vida","balm":"vida","pray":"cordura","incense":"cordura","sanity":"cordura","coin":"oro","treasure":"oro"}
const GOLD = Color("d9ae68")
const PAPER = Color("f1dfbf")
const RULE = Color("87643d")
const INK = Color("100f10")
var role := ""
var kind := ""
var phase := 0.
var tone := GOLD

static func overlay(parent:Control, mode:String, key:String, color:Color):
	var art = new()
	art.role = mode
	art.kind = key
	art.tone = color
	art.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(art)
	art.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	art.set_process(mode == "breath" or (mode=="option" and key in ["blood","pray","coin","heal","balm","incense","sanity","treasure"]))
	return art

static func frame(panel:PanelContainer, color:Color):
	panel.custom_minimum_size = Vector2(1610,936)
	var edge = D.box(INK, Color(RULE,.78),1,12)
	edge.shadow_size = 54
	edge.shadow_color = Color.BLACK
	panel.add_theme_stylebox_override("panel",edge)
	panel.theme = D.get_theme()
	var ground=ColorRect.new()
	ground.mouse_filter=MOUSE_FILTER_IGNORE
	var surface=ShaderMaterial.new()
	surface.shader=preload("res://scripts/ui/ritual/tinta.gdshader")
	ground.material=surface
	panel.add_child(ground)
	var ink = overlay(panel,"frame","",color)
	ink.z_index = 3

# El orden coincide con los motivos de bruma_rio. Los umbrales usan los mismos grabados.
const ENGRAVINGS = ["callador","luto","grajo","campana","pozo","mercader","oraculo","teatro","barca","velo","bronce","aula","A","P"]
const PRINTS = {"X":"A","Y":"pozo","Z":"campana","Q":"mercader"}
static func illuminate(art:TextureRect,key:String):
	var index:=ENGRAVINGS.find(PRINTS.get(key,key))
	if index<0:return
	var ink:=ShaderMaterial.new()
	ink.shader=preload("res://scripts/map/bruma_rio.gdshader")
	ink.set_shader_parameter("scene_id",index)
	ink.set_shader_parameter("clock",-1.)
	if art.texture is AtlasTexture:
		var page:=art.texture as AtlasTexture
		ink.set_shader_parameter("region",Vector2(page.region.position.x,page.region.size.x)/page.atlas.get_width())
	art.material=ink

static func side(row:HBoxContainer, art:TextureRect, key:String, motion:bool):
	row.add_theme_constant_override("separation",0)
	art.custom_minimum_size=Vector2(608,912)
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.clip_contents=true
	row.add_child(art)
	if motion:illuminate(art,key)
	var hearth := ["R","hoguera_campana","hoguera_barca"].find(key)
	if motion and hearth>=0:
		var glow:=ShaderMaterial.new()
		glow.shader=preload("res://scripts/ui/ritual/lumbre.gdshader")
		glow.set_shader_parameter("lugar",hearth)
		art.material=glow
	if motion and (hearth>=0 or key in ["T","botica_polilla","botica_agua"]):
		overlay(art,"breath",key,GOLD)
	preload("res://scripts/ui/ritual/ambiente.gd").attach(art,PRINTS.get(key,key),motion)
	var margins=MarginContainer.new()
	margins.size_flags_horizontal=SIZE_EXPAND_FILL
	for edge in ["left","right"]:margins.add_theme_constant_override("margin_"+edge,66)
	for edge in ["top","bottom"]:margins.add_theme_constant_override("margin_"+edge,22)
	row.add_child(margins)
	var stack=VBoxContainer.new()
	stack.alignment=BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation",18 if hearth>=0 or key=="T" else 14)
	margins.add_child(stack)
	return stack

const Pulso=preload("res://scripts/ui/ritual/pulso.gd")

static func heading(stack:VBoxContainer,cycle:String,title:String,body:String,color:Color,animate:=false):
	var line=HBoxContainer.new()
	stack.add_child(line)
	var tag=D.label(cycle,17,color)
	tag.size_flags_horizontal=SIZE_EXPAND_FILL
	line.add_child(tag)
	Pulso.fila(line,["vida","cordura","oro"]).name="Recursos"
	var rule=Control.new()
	rule.custom_minimum_size.y=14
	stack.add_child(rule)
	overlay(rule,"rule","",color)
	var head=D.label(title,53 if title.length()<27 else 44,PAPER,true)
	head.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(head)
	var response=preload("res://scripts/ui/ritual/susurro.gd").new()
	response.write(body,27 if body.length()<210 else (25 if body.length()<330 else 22),animate)
	stack.add_child(response)
	return response

static func emblem(o:Dictionary):
	if o.get("card","")!="": return "gift"
	if o.get("gold",0)!=0:return "coin"
	if o.get("hp",0)!=0:return "blood"
	if o.get("mind",0)!=0:return "pray"
	return "eye"

static func choice(b:Button,title:String,note:String,color:Color,mark:String=""):
	b.accessibility_name=title+" "+note
	b.mouse_default_cursor_shape=CURSOR_POINTING_HAND
	b.custom_minimum_size.y=88
	var blank=StyleBoxEmpty.new()
	for state in ["normal","hover","focus","pressed","disabled"]:
		b.add_theme_stylebox_override(state,blank)
	var stamp=overlay(b,"option",mark,color)
	for sig in [b.mouse_entered,b.mouse_exited,b.focus_entered,b.focus_exited,b.button_down,b.button_up]:
		sig.connect(stamp.queue_redraw)
	var box=VBoxContainer.new()
	b.add_child(box)
	box.mouse_behavior_recursive=Control.MOUSE_BEHAVIOR_DISABLED
	box.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	box.offset_left=81
	box.offset_right=-45
	box.alignment=BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation",3)
	var nameplate=D.label(title,27 if title.length()<46 else 23,PAPER,true)
	box.add_child(nameplate)
	if note:
		Pulso.detalle(box,note,19 if note.length()<58 else 17,color if not b.disabled else D.BLOOD,RECURSOS.get(mark,""))
	if b.disabled:nameplate.modulate.a=.63

func _process(delta):
	phase+=delta
	queue_redraw()

func _diamond(at:Vector2,r:float,c:Color):
	draw_colored_polygon(PackedVector2Array([at+Vector2.UP*r,at+Vector2.RIGHT*r*.58,at+Vector2.DOWN*r,at+Vector2.LEFT*r*.58]),c)

func _draw():
	var w=size.x
	var h=size.y
	if role=="breath":
		if kind in ["hoguera_campana","hoguera_barca"]:
			var bell:=kind=="hoguera_campana"
			for i in 24:
				var t:=fposmod(i*.618+phase*(.23+.032*(i%5)),1.)
				var down:=bell and i%2==0
				var y:=lerpf(.42 if down else .86,.647,t) if bell else .38-.26*t
				var x:=(.504 if bell else .448)+sin(i*4.1)*.089*(1.-t)+.017*sin(6.*t+i)
				var at:=size*Vector2(x,y)
				draw_line(at,at+Vector2(1,(-1 if down else 1)*(2+i%4)),Color(tone,.84*sin(PI*t)),1.6,true)
			return
		if kind=="botica_agua":
			for i in 7:
				var t=fposmod(phase*.21+i*.283,1.)
				var p=size*Vector2(.48+sin(i*27.)*.28,.67+.013*i)
				var path=PackedVector2Array()
				for j in 25:path.append(p+Vector2(3.*j,sin(phase*2.+j*.27)*1.8+4.*t))
				draw_polyline(path,Color(tone,.32*sin(PI*t)),1.25,true)
			return
		var fire=kind=="R"
		var origin=size*(Vector2(.49,.64) if fire else Vector2(.447,.53))
		if kind=="botica_polilla":origin=size*Vector2(.705,.613)
		var wave=.72+.19*sin(phase*3.1)+.09*sin(phase*6.7)
		for j in 18:
			draw_circle(origin,(j+1)*(10. if fire else 3.5)*wave,Color(Color("ffae37"),(.009 if fire else .014)*wave))
		if fire:
			for i in 29:
				var t=fposmod(i*.618+phase*(.12+.019*(i%5)),1.)
				var p=origin+Vector2(sin(i*3.8)*118.*(1.-t)+28.*sin(i+4.*t),55.-t*448.)
				draw_line(p,p+Vector2(1,3+i%4),Color(tone,sin(t*PI)*.86),1.+i%2,true)
		return
	if role=="frame":
		draw_rect(Rect2(5,5,w-10,h-10),Color(tone,.24),false,1.)
		for x in [1,-1]:
			for y in [1,-1]:
				var corner=Vector2(7 if x==1 else w-7,7 if y==1 else h-7)
				draw_polyline(PackedVector2Array([corner+Vector2(70*x,0),corner+Vector2(27*x,0),corner+Vector2(0,27*y),corner+Vector2(0,70*y)]),tone,1.5,true)
				_diamond(corner+Vector2(7*x,7*y),5,tone)
		return
	if role=="rule":
		draw_line(Vector2(0,7),Vector2(w,7),Color(tone,.5),1.)
		for x in [0.,w*.5,w]:_diamond(Vector2(x,7),6,tone)
		return
	var b=get_parent() as Button
	var lit=not b.disabled and (b.has_focus() or b.is_hovered())
	var c=Color(tone,.43 if b.disabled else (1. if lit else .78))
	if lit:
		for j in 48:
			var a=float(j)/48.
			draw_rect(Rect2(Vector2(w*a,0),Vector2(w/48.+.1,h)),Color(c,(.22 if b.button_pressed else .145)*(1.-a)))
		draw_line(Vector2.ZERO,Vector2(w*.64,0),Color(c,.38),1.)
		draw_line(Vector2(1,0),Vector2(1,h),c,3.)
		_diamond(Vector2(w-23,h*.5),9,c)
	draw_line(Vector2(0,h-1),Vector2(w,h-1),Color(tone,.46 if lit else .22))
	var p=Vector2(39,h*.5)
	draw_arc(p,23,.32,PI-.32,30,c,1.,true)
	draw_arc(p,23,PI+.32,TAU-.32,30,c,1.,true)
	for x in [-1,1]:_diamond(p+Vector2(23*x,0),4,c)
	if RECURSOS.has(kind):
		Pulso.pintar(self,p,35 if lit else 31,RECURSOS[kind],phase)
	elif kind in ["gift","pact"]:
		draw_texture_rect(Green.icon("A"),Rect2(p-Vector2(16,16),Vector2(32,32)),false,c)
	elif kind=="remove":
		for i in [-1,0,1]:
			var a=PackedVector2Array()
			for k in 16:a.append(p+Vector2(i*7+sin(k*.37+i)*2.,12-k*1.6))
			draw_polyline(a,c,1.4,true)
		draw_line(p+Vector2(-12,12),p+Vector2(12,-12),c,2.,true)
	elif kind in ["return","skip"]:
		draw_arc(p,11,0,TAU,28,c,1.5,true)
		_diamond(p,7,c)
	else:
		for s in [-1,1]:
			var a=PackedVector2Array()
			for k in 21:a.append(p+Vector2((k-10)*1.65,s*sin(PI*k/20.)*8.))
			draw_polyline(a,c,1.5,true)
		_diamond(p,11,c)
