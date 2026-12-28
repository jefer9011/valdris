extends Control
## Dentro de VisualRoot para respetar la elevación y el solapamiento de la mano.
var tinta:Color
var rol:int
var pulso:float

func _ready():
	mouse_filter=MOUSE_FILTER_IGNORE
	focus_mode=FOCUS_NONE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_to_group("juramento258")

func pintar(color:Color,tipo:int,t:float,animado:bool):
	tinta=color
	rol=tipo
	pulso=.9+.10*sin(t*3.-1.4*rol) if animado else .9
	show()
	queue_redraw()

static func estrella(n:Control,p:Vector2,color:Color,f:float):
	for i in range(5,0,-1):
		n.draw_circle(p,i*4.,Color(color,.075*f))
	var a:=PackedVector2Array()
	for i in 8:
		a.append(p+Vector2.from_angle(i*PI/4.)*Vector2(9,14)*f*(.31 if i%2 else 1.))
	n.draw_colored_polygon(a,color)
	n.draw_circle(p,2.4,Color("fff6d5"))

func _draw():
	if size.x<1:return
	var centro:=Vector2(size.x*.46,-21.)
	var fuerza:=pulso*(.93 if rol==1 else 1.)
	for s in [-1,1]:
		var linea:=PackedVector2Array([centro+Vector2(s*15.,7),centro+Vector2(s*30.,15),centro+Vector2(s*size.x*.32,15)])
		for w in [13.,6.,2.5]:
			draw_polyline(linea,Color(tinta,fuerza*pow(2.5/w,1.4)),w,true)
	for i in 7:
		draw_line(Vector2(8,6+i*2),Vector2(size.x-10,6+i*2),Color(tinta,(7-i)*.035*fuerza),2.)
	if rol==2:
		for s in [-1.,1.]:
			var d:=Vector2(11,14*s)
			draw_line(centro-d,centro+d,Color("310e12"),6.,true)
			draw_line(centro-d,centro+d,tinta,4.,true)
	else:
		estrella(self,centro,tinta,fuerza*1.48)
		draw_circle(centro,3.,Color("fff6da"))
		for lado in [-1,1]:
			draw_circle(centro+Vector2(37*lado,6),2.5,tinta)
