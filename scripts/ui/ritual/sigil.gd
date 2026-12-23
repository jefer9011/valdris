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
		"coda":
			# Nota musical.
			draw_circle(c+Vector2(-4,7)*u,4.5*u,tint.lightened(.3),true,-1,true)
			draw_line(c+Vector2(0,7)*u,c+Vector2(0,-11)*u,tint.lightened(.43),2*u,true)
			draw_polyline([c+Vector2(0,-11)*u,c+Vector2(8,-7)*u,c+Vector2(8,-2)*u],tint.lightened(.43),2*u,true)
			return
		"fury","desperate":
			points=[Vector2(0,-12),Vector2(5,-3),Vector2(9,-6),Vector2(8,5),Vector2(0,12),Vector2(-8,5),Vector2(-7,-5),Vector2(-3,-1)]
		"charged":
			points=[Vector2(3,-12),Vector2(-7,2),Vector2(0,2),Vector2(-3,12),Vector2(8,-3),Vector2(1,-3)]
		"mirror","mirror_broken":
			points=[Vector2(0,-12),Vector2(9,-6),Vector2(9,6),Vector2(0,12),Vector2(-9,6),Vector2(-9,-6)]
		"taunt":
			points=[Vector2(-10,-6),Vector2(10,-6),Vector2(10,4),Vector2(2,4),Vector2(-4,10),Vector2(-4,4),Vector2(-10,4)]
		"late_reap":
			# Hoz.
			var arc:=PackedVector2Array()
			for j in 17:arc.append(c+Vector2.from_angle(-PI*.95+j*PI*.7/16.)*11*u)
			draw_polyline(arc,tint.lightened(.43),2.2*u,true)
			draw_line(c+Vector2(-2,0)*u,c+Vector2(6,12)*u,tint.lightened(.43),2*u,true)
			return
		"phase_two","voices","core":
			# Máscara.
			points=[Vector2(-10,-9),Vector2(10,-9),Vector2(9,3),Vector2(0,12),Vector2(-9,3)]
		"sanity":
			points=[Vector2(-12,0),Vector2(-5,-6),Vector2(0,-7),Vector2(5,-6),Vector2(12,0),Vector2(5,6),Vector2(0,7),Vector2(-5,6)]
		_:points=[Vector2(-10,0),Vector2(-3,-3),Vector2(0,-12),Vector2(3,-3),Vector2(10,0),Vector2(3,3),Vector2(0,12),Vector2(-3,3)]
	for i in points.size():points[i]=c+points[i]*u
	draw_colored_polygon(points,Color(tint,.32))
	points.append(points[0])
	draw_polyline(points,tint.lightened(.43),1.8*u,true)
	if kind=="vulnerable":
		# Escudo agrietado.
		draw_polyline([c+Vector2(-3,-10)*u,c+Vector2(2,-1)*u,c+Vector2(-2,1)*u,c+Vector2(3,10)*u],tint.lightened(.6),2.2*u,true)
	if kind in ["sanity","voices"]:
		draw_circle(c,3.2*u,tint.lightened(.55),true,-1,true)
	if kind in ["phase_two","core"]:
		for side in [-1.,1.]:draw_line(c+Vector2(side*6,-3)*u,c+Vector2(side*2,-2)*u,tint.lightened(.55),1.8*u,true)
	if kind=="mirror_broken":
		draw_polyline(PackedVector2Array([c+Vector2(3,-12)*u,c+Vector2(-3,-2)*u,c+Vector2(3,0)*u,c+Vector2(-3,12)*u]),tint.lightened(.45),2*u,true)
	if kind=="mirror":draw_line(c+Vector2(-4,5)*u,c+Vector2(5,-6)*u,tint.lightened(.6),1.6*u,true)
	if kind=="block":
		draw_colored_polygon([c+Vector2(0,-10)*u,c+Vector2(9,-6)*u,c+Vector2(7,4)*u,c+Vector2(0,11)*u],Color("29639c"))
		draw_line(c+Vector2(0,-7)*u,c+Vector2(0,8)*u,tint.lightened(.46),1.5*u,true)
		draw_line(c+Vector2(-7,-4)*u,c+Vector2(7,-4)*u,tint.lightened(.46),1.5*u,true)
	if count!="":draw_string(RitualDesign.heading_font(),Vector2(30,22),count,0,-1,18,Color("e4faff"))
