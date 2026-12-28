extends Control
const GOLD=Color("edc67d")
const BLUE=Color("94e5ff")
const ICON=preload("res://scripts/ui/ritual/insignia.gd")
const Pulso=preload("res://scripts/ui/ritual/pulso.gd")
var reserva:=-1
var recarga:=0.
var llenado:=-1.
var role:String
var clock:=0.
var host:Control
var combat
var elapsed:=0.

static func mount(parent:Control,kind:String,battle=null):
	var a=load("res://scripts/ui/ritual/astro41.gd").new()
	a.role=kind
	a.combat=battle
	a.host=parent
	a.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(a)
	a.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	a.name="Astro41"
	return a

# La misma silueta en todas las constelaciones. El halo y las puntas se
# rasterizan una vez y se remuestrean con mipmaps a la escala del control.
static var brillo:ImageTexture
static func star(node:CanvasItem,p:Vector2,r:float,col:Color):
	if not brillo:
		var imagen=Image.create(64,64,false,Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var q=Vector2(x-31.5,y-31.5).abs()*(4.4/64.)
				var a=q/Vector2(.84,1.28)
				var d=maxf(a.x,a.y)+3.876*minf(a.x,a.y)
				var halo=.075*(1.-smoothstep(2.,2.2,q.length()))
				imagen.set_pixel(x,y,Color(1,1,1,maxf(halo,1.-smoothstep(.87,1.13,d))))
		imagen.generate_mipmaps()
		brillo=ImageTexture.create_from_image(imagen)
	var radio=Vector2.ONE*r*2.2
	node.draw_texture_rect(brillo,Rect2(p-radio,radio*2.),false,col)

func _process(dt):
	if not is_visible_in_tree():return
	clock+=dt
	elapsed+=dt
	if elapsed>.041:
		elapsed=0
		queue_redraw()

func _draw():
	var p:=size*.5
	var wave:=sin(clock*1.8)
	match role:
		"map_mind":
			var bar:=host as SanityBarUI
			var stage:=0 if bar.current_sanity>=75 else (1 if bar.current_sanity>=50 else (2 if bar.current_sanity>=25 else 3))
			_gauge(bar.current_sanity,bar.max_sanity,stage)
		"sanity":
			if is_instance_valid(combat):_mind(combat.sanity_manager)
		"painting":
			for i in 12:
				var a:=i*TAU/12.+clock*.06
				star(self,p+Vector2.from_angle(a)*size*.446,3.+2.*sin(i+clock),GOLD)
		"counters":
			if not is_instance_valid(combat) or not combat.bv:return
			var b=combat.bv
			ICON.symbol(self,Vector2(17,20),"star",GOLD,.65)
			ICON.symbol(self,Vector2(133,20),"wound",Color("fc9484"),.65)
			draw_string(get_theme_default_font(),Vector2(34,27),"Luz %d/3"%b.luz,0,-1,19,GOLD)
			draw_string(get_theme_default_font(),Vector2(150,27),"Heridas %d/6"%b.dolor,0,-1,19,Color("ffb5a1"))
			if b.serena or b.ascua:
				draw_string(get_theme_default_font(),Vector2(263,16 if b.serena and b.ascua else 26),"Sello" if b.serena else "Ascua",0,-1,14,GOLD)
				if b.serena and b.ascua:draw_string(get_theme_default_font(),Vector2(263,34),"Ascua",0,-1,14,GOLD)
		"energy":
			var current:int=host.get_meta("current",0)
			if current!=reserva:
				reserva=current
				recarga=clock
			Pulso.pintar(self,p-Vector2(0,15),33,"energia",clock,maxf(0.,1.-(clock-recarga)*3.))
			var limit:int=maxi(1,host.get_meta("capacity",3))
			var r:=minf(p.x,p.y)
			for j in 9:draw_circle(p+Vector2(-3,-6),r*(.76-j*.07),Color("68d7f608"))
			draw_arc(p,r*.94,0,TAU,72,GOLD,1.35,true)
			draw_arc(p,r*.76,0,TAU,72,Color(GOLD,.52),1.,true)
			for j in mini(limit,16):
				var a:=-PI*.5+j*TAU/minf(limit,16)
				var half:=PI/minf(limit,16)-.08
				var ink:=BLUE if j<current else Color("495060")
				draw_arc(p,r*.85,a-half,a+half,36,Color(ink,.19),8,true)
				draw_arc(p,r*.85,a-half,a+half,36,ink,3,true)
				star(self,p+Vector2.from_angle(a)*r*.85,4.5,GOLD if j<current else ink)
			for j in 32:
				draw_circle(p+Vector2.from_angle(j*TAU/32+clock*.12)*r*1.05,1,Color(GOLD,.66))
			star(self,p+Vector2.from_angle(clock*.38)*r*1.05,4.,GOLD)
		"faith","turn":
			var lit:bool=role=="faith" and combat.bv.preparada
			if lit:
				draw_rect(Rect2(Vector2.ZERO,size).grow(-2),Color(GOLD,.11))
			for sign_x in [-1,1]:
				var pt:=p+Vector2(sign_x*(p.x-15),0)
				star(self,pt,5.+wave,GOLD if role=="turn" or lit else Color(GOLD,.58))
			if lit:draw_line(Vector2(10,size.y-3),size-Vector2(10,3),GOLD,1.8,true)
		"passive":
			ICON.symbol(self,p,"crown",GOLD,minf(size.x,size.y)/44.)
			draw_arc(p,minf(p.x,p.y)-1,clock*.48,clock*.48+4.7,42,Color(GOLD,.84),1.4,true)
		"detail":
			if not MapRitualDesign.motion_enabled:return
			for j in 4:
				var pt:=Vector2(0 if j%2 else size.x,size.y*(.25+.5*(j/2)+.12*sin(clock*.72+j)))
				star(self,pt,7.+2.*sin(clock+j),GOLD)

func _mind(manager:SanityManager):
	if not is_instance_valid(manager):return
	_gauge(manager.current_sanity,manager.max_sanity,manager.get_threshold())

func _gauge(value:int,maximum:int,stage:int):
	var tint:Color=[GOLD,Color("9fdded"),Color("ff917a"),Color("d9acff")][stage]
	var state:String=Glosario.sanity_level(value).capitalize() if RunState.letania else ["Dorado","Murmullos","Rabia","Locura"][stage]
	var limit:=maxi(1,maximum)
	var font:=get_theme_default_font()
	var title:=RitualDesign.heading_font()
	Pulso.pintar(self,Vector2(15,16),32,"cordura",clock)
	draw_string(title,Vector2(34,25),"Cordura",0,-1,19,Color("f9e7c5"))
	draw_string(font,Vector2(103,25),str(value)+"/"+str(limit),HORIZONTAL_ALIGNMENT_CENTER,82,18,Color.WHITE)
	draw_string(font,Vector2(185,25),state,HORIZONTAL_ALIGNMENT_RIGHT,size.x-187,16,tint)
	var left:=6.
	var width:=size.x-12.
	var start:=Vector2(left,42)
	var end:=start+Vector2(width,0)
	var objetivo:=clampf(float(value)/limit,0.,1.)
	if llenado<0.:llenado=objetivo
	llenado=move_toward(llenado,objetivo,.04)
	var cursor:=start.lerp(end,llenado)
	draw_line(start,end,Color("584755"),10,true)
	draw_line(start,end,Color("191523"),8,true)
	if llenado>0.:
		draw_line(start,cursor,Color("853dbe"),8,true)
		Pulso.caudal(self,Rect2(start-Vector2(0,4),Vector2(cursor.x-left,8)),clock,Color("e9adff"))
		draw_line(start,cursor,Color("bc65ff24"),14,true)
	for threshold in [SanityManager.THRESHOLD_RABIA,SanityManager.THRESHOLD_MURMULLOS,SanityManager.THRESHOLD_DORADO]:
		if threshold>=limit:continue
		var pos:=start.lerp(end,float(threshold)/limit)
		draw_line(pos-Vector2(0,5),pos+Vector2(0,5),Color("100c17"),4,true)
		draw_line(pos-Vector2(0,7),pos+Vector2(0,7),GOLD,1.4,true)
	draw_circle(cursor,6.,Color("180e20"))
	star(self,cursor,7.+.65*sin(clock*2.),Color("fff0cf"))
