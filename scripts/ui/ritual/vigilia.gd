extends Node2D
## Decoración entre la pintura y los combatientes. No consume el azar de la partida.
var battle
var seconds:=0.
var halo:GradientTexture2D
var frame:=-1
var sentence:=0.0
const BRONZE=Color("8e6239")
const INK=Color("171217")
func _ready():
	halo=GradientTexture2D.new()
	halo.gradient=Gradient.new()
	halo.gradient.offsets=PackedFloat32Array([0,.18,.52,1])
	halo.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.55),Color(1,1,1,.13),Color.TRANSPARENT])
	halo.width=128
	halo.height=128
	halo.fill=GradientTexture2D.FILL_RADIAL
	halo.fill_from=Vector2(.5,.5)
	halo.fill_to=Vector2(1,.5)
func _process(dt):
	seconds+=dt
	var judging:bool=battle.ring!=null and battle.ring.clip.begins_with("sentencia")
	sentence=move_toward(sentence,float(judging),dt*(3.5 if judging else 1.4))
	if int(seconds*20)!=frame:
		frame=int(seconds*20)
		queue_redraw()

func _draw():
	var width:=get_viewport_rect().size.x
	var tint:=Color("ffb559").lerp(Color("bc87ff"),sentence)
	for base in [Vector2(.092*width,533),Vector2(.34*width,507),Vector2(.637*width,506),Vector2(.934*width,531)]:
		votives(base,tint)
	pendant(Vector2(width*.34,206),tint,.95,false)
	pendant(Vector2(width*.85,233),tint,1.25,false)

func light(at:Vector2,r:Vector2,tone:Color,opacity:float):
	draw_texture_rect(halo,Rect2(at-r,2*r),false,Color(tone,opacity))

func votives(base:Vector2,tone:Color):
	var phase:=base.x*.047
	light(base,Vector2(100,32),tone,.17)
	draw_line(base-Vector2(55,0),base+Vector2(50,0),INK,4)
	for j in 9:
		var pos:=base+Vector2(j*11-47+4*sin(phase+j*22),3*cos(phase+j))
		var h:=9+27*absf(cos(phase+j*13.7))
		var peak:=pos-Vector2(0,h)
		var flicker:=sin(phase+j*7+seconds*6.8)*.15+cos(phase+j*19+seconds*11)*.11
		draw_line(pos,peak,Color("4a3526"),6)
		draw_line(pos-Vector2(1,0),peak-Vector2(1,0),Color("98724d"),2)
		draw_line(peak,peak+Vector2.DOWN*5,Color("e5b275"),4)
		peak.y-=4
		light(peak,Vector2(28,43),tone,.31+flicker*.5)
		draw_line(peak,peak+Vector2(4*flicker+5*sentence,-6*(1+flicker+sentence)),tone,3,true)
		draw_circle(peak,1.9,Color("ffedb2"))
		light(pos+Vector2(0,21),Vector2(4,29),tone,.25+flicker*.6)

func pendant(at:Vector2,tone:Color,s:float,ring:bool):
	var origin:=Vector2(at.x,-28)
	var angle:=sin(seconds*.93+at.x)*.031+sin(seconds*5+at.x)*.077*sentence
	var pos:=origin+(at-origin).rotated(angle)
	draw_line(origin,pos,INK,2,true)
	for j in range(0,int(at.y+28),10):
		draw_circle(origin+Vector2(0,j).rotated(angle),1.85,BRONZE)
	draw_set_transform(pos,-angle,Vector2.ONE*s)
	var ember:=Vector2(0,36)
	for sign_x in [-1,1]:
		var outer:=Vector2(19*sign_x,41)
		draw_line(Vector2.ZERO,outer,INK,2,true)
		draw_line(outer,Vector2(0,58),BRONZE,2,true)
		draw_line(Vector2(0,7),Vector2(sign_x*12,41),BRONZE,1,true)
	draw_line(Vector2(0,56),Vector2(0,79),BRONZE,1.6,true)
	draw_circle(Vector2(0,80),3,BRONZE)
	if ring:
		for radius in [23,29]:draw_arc(ember,radius,0,TAU,38,Color(BRONZE,.83),1.5,true)
		draw_arc(ember,12,0,TAU,22,tone,1.6,true)
	else:
		draw_colored_polygon([Vector2(-27,38),Vector2(27,38),Vector2(10,54),Vector2(0,60),Vector2(-10,54)],INK)
		for j in 4:draw_line(Vector2(-25+j*4,39+j*4),Vector2(25-j*4,39+j*4),BRONZE,1.6,true)
		ember.y-=3
	light(ember,Vector2(75,89),tone,.43+.08*sin(7*seconds+at.x))
	light(ember,Vector2(24,28),tone,.8)
	draw_circle(ember,3,Color("ffedb7"))
	draw_set_transform(Vector2.ZERO)

func banner(pos:Vector2,base:Color,ratio:float):
	draw_set_transform(pos,0,Vector2.ONE*ratio)
	var wave:=sin(seconds*1.55+pos.x)*5
	for i in 24:
		var x:=i*3.5-42
		var y:=225-absf(x)*1.1-10*absf(sin(i*2.17))
		var edge:=Vector2(x+wave,y)
		var pigment:=base.darkened(.39+.22*sin(i*.81))
		if i==1 or i==22:pigment=BRONZE.darkened(.38)
		draw_line(Vector2(x,0),edge,pigment,4)
		if i%4==0:draw_line(edge,edge+Vector2(3,13),pigment,1.7,true)
	var seal:=Vector2(wave*.59,116)
	draw_arc(seal,24,0,TAU,40,BRONZE,1.4,true)
	for i in 8:
		var d:=Vector2.from_angle(i*PI/4)
		draw_colored_polygon([seal-d.orthogonal()*3,seal+d*(33 if i%2==0 else 17),seal+d.orthogonal()*3],Color("947044"))
	draw_circle(seal,7,base.darkened(.57))
	draw_set_transform(Vector2.ZERO)
