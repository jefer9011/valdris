extends Control
## Glifo de un estado, centrado y escalado al tamaño del control.
var kind:=""
var tint:Color
var count:=""
func _ready():
	mouse_filter=MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func _draw():
	var c:=size*.5
	var u:=minf(size.x,size.y)/34.
	var points:PackedVector2Array
	match kind:
		"block","vulnerable":
			points=[Vector2(-10,-7),Vector2(0,-11),Vector2(10,-7),Vector2(8,5),Vector2(0,12),Vector2(-8,5)]
		"strength":points=[Vector2(0,-11),Vector2(11,1),Vector2(5,0),Vector2(5,10),Vector2(-5,10),Vector2(-5,0),Vector2(-11,1)]
		# Débil: flecha hacia abajo, lo contrario de Fuerza.
		"weak":points=[Vector2(0,11),Vector2(11,-1),Vector2(5,0),Vector2(5,-10),Vector2(-5,-10),Vector2(-5,0),Vector2(-11,-1)]
		"bound":
			# Dos lazadas de cuerda cruzadas.
			for side in [-1.,1.]:
				var loop:=PackedVector2Array()
				for j in 25:
					var a:=TAU*j/24.
					loop.append(c+(Vector2(side*4,0)+Vector2(cos(a)*6,sin(a)*10).rotated(side*.55))*u)
				draw_colored_polygon(loop,Color(tint,.22))
				draw_polyline(loop,tint.lightened(.43),1.8*u,true)
			draw_line(c+Vector2(-11,9)*u,c+Vector2(11,-9)*u,tint.lightened(.6),1.6*u,true)
			return
		_:points=[Vector2(-10,0),Vector2(-3,-3),Vector2(0,-12),Vector2(3,-3),Vector2(10,0),Vector2(3,3),Vector2(0,12),Vector2(-3,3)]
	for i in points.size():points[i]=c+points[i]*u
	draw_colored_polygon(points,Color(tint,.32))
	points.append(points[0])
	draw_polyline(points,tint.lightened(.43),1.8*u,true)
	if kind=="vulnerable":
		# Escudo agrietado.
		draw_polyline([c+Vector2(-3,-10)*u,c+Vector2(2,-1)*u,c+Vector2(-2,1)*u,c+Vector2(3,10)*u],tint.lightened(.6),2.2*u,true)
	if kind=="block":
		draw_colored_polygon([c+Vector2(0,-10)*u,c+Vector2(9,-6)*u,c+Vector2(7,4)*u,c+Vector2(0,11)*u],Color("29639c"))
		draw_line(c+Vector2(0,-7)*u,c+Vector2(0,8)*u,tint.lightened(.46),1.5*u,true)
		draw_line(c+Vector2(-7,-4)*u,c+Vector2(7,-4)*u,tint.lightened(.46),1.5*u,true)
	if count!="":draw_string(RitualDesign.heading_font(),Vector2(30,22),count,0,-1,18,Color("e4faff"))
