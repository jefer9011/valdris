extends Control
## Cubierta estampada a ciegas, centrada sobre la mitad derecha del pliego.
const L=preload("res://scripts/ui/laton_carta.gd")
const E=preload("res://scripts/cards/escuela.gd")
const ORO=Color("bf985a")
const VIEJO=Color("826039")
const CUERO=Color("301c19")
func _init():
	custom_minimum_size=Vector2(1220,846)
	mouse_filter=MOUSE_FILTER_IGNORE

func _draw():

	var rng:=RandomNumberGenerator.new()
	rng.seed=4917
	draw_set_transform(Vector2(size.x*.5,0),0,size/Vector2(1220,846))
	draw_rect(Rect2(0,0,610,846),CUERO)
	for i in 62:
		var x:=i*10.
		draw_rect(Rect2(x,0,10,846),Color("130c0c",.45*exp(-x/40.)+.34*exp((x-610.)/36.)))
	for i in 1500:
		var a:=Vector2(rng.randf_range(3,607),rng.randf_range(0,845))
		draw_line(a,a+Vector2(rng.randf_range(-3,3),rng.randf_range(-1,5)),Color(ORO,rng.randf_range(.02,.13)),1.)
	for x in [7,14,36,43,48,588,599]:
		draw_line(Vector2(x,0),Vector2(x,846),Color.BLACK,.9 if x!=36 else 5.)
		draw_line(Vector2(x+2,0),Vector2(x+2,846),Color(VIEJO,.69),1.)
	for y in [71,147,690,766]:
		draw_rect(Rect2(0,y,38,14),Color("170f0f"))
		draw_line(Vector2(0,y+1),Vector2(38,y+1),VIEJO,2.)
		draw_line(Vector2(0,y+10),Vector2(38,y+10),Color(VIEJO,.4),1.)
	for k in [0,6,15]:
		draw_rect(Rect2(58+k,27+k,520-k*2,792-k*2),ORO if k==6 else VIEJO,false,1.3)
	for x in [-1,1]:
		for y in [-1,1]:
			draw_set_transform(Vector2(928+x*242,423+y*376)*size/Vector2(1220,846),0,Vector2(-x,-y)*size/Vector2(1220,846))
			E.trazo(self,[Vector2(0,98),Vector2(0,25),Vector2(25,0),Vector2(98,0)],ORO,2.)
			E.trazo(self,[Vector2(7,64),Vector2(7,38),Vector2(38,7),Vector2(64,7)],VIEJO,1.)
			for n in [0,1,2]:
				draw_arc(Vector2(24+n*9,24+n*9),16+n*3,0,TAU,40,VIEJO,1.,true)
			L.rombo(self,Vector2(23,23),Vector2(7,10),ORO)
			E.estrella(self,Vector2(23,23),5.)
	draw_set_transform(Vector2(928,392)*size/Vector2(1220,846),0,size/Vector2(1220,846))
	for j in 96:
		var a:=Vector2.from_angle(j*TAU/96.)
		var r:=1./(absf(a.x)/174.+absf(a.y)/272.)
		draw_line(a*104.,a*(r-12.-rng.randf_range(0,22)),Color(ORO,.42 if j%4 else .95),1.1,true)
	for j in [0,8]:
		E.trazo(self,[Vector2(0,-272+j),Vector2(174-j,0),Vector2(0,272-j),Vector2(j-174,0),Vector2(0,j-272)],VIEJO if j else ORO,1.6)
	for r in [68,89,98,102]:
		draw_arc(Vector2.ZERO,r,0,TAU,120,ORO if r==89 else VIEJO,1.6,true)
	for s in [-1,1]:
		var linea:=PackedVector2Array()
		for j in 65:
			var t:=j/64.
			linea.append(Vector2(184*t-92,s*44*sin(t*PI)))
		E.trazo(self,linea,ORO,3.)
		L.rombo(self,Vector2(0,228*s),Vector2(7,22),ORO)
	draw_circle(Vector2.ZERO,32,ORO,true,-1,true)
	draw_circle(Vector2.ZERO,26,Color("120c0d"),true,-1,true)
	L.rombo(self,Vector2.ZERO,Vector2(5,21),ORO)
	draw_string(RitualDesign.heading_font(),Vector2(-202,354),"V A L D R I S",HORIZONTAL_ALIGNMENT_CENTER,404,34,ORO)
