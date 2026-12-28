extends Control
## Malla de cintas. El color de cada vértice codifica edad, pigmento y especie.
var rng:=RandomNumberGenerator.new()
var puntos:=PackedVector2Array()
var coords:=PackedVector2Array()
var datos:=PackedColorArray()
var indices:=PackedInt32Array()

func sembrar(origen:Vector2):
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_IGNORE
	material.set_shader_parameter("tamano",size)
	rng.seed=1729
	var centro:=size*origen
	for i in 19:
		var ang:=TAU*(i+rng.randf_range(-.33,.33))/19.
		var rumbo:=Vector2.from_angle(ang)
		var largo:=minf(size.x/maxf(.01,absf(rumbo.x))*(1.-origen.x if rumbo.x>0 else origen.x),size.y/maxf(.01,absf(rumbo.y))*(1.-origen.y if rumbo.y>0 else origen.y))
		_rama(centro,ang,largo*1.19,.01+rng.randf()*.15,.48,1.)
	# Plantas más cercanas al borde del encuadre.
	for i in 16:
		var pie:=Vector2(size.x*rng.randf(),size.y*1.09 if i%3 else -size.y*.09)
		_rama(pie,(-PI*.5 if pie.y>0 else PI*.5)+rng.randf_range(-.82,.82),size.y*rng.randf_range(.58,1.23),rng.randf_range(.22,.49),.31,1.32)
	queue_redraw()

func _par(pos:Vector2,lado:Vector2,t:float,atrib:Color):
	var i:=puntos.size()
	puntos.append(pos-lado)
	puntos.append(pos+lado)
	coords.append(Vector2(0,t))
	coords.append(Vector2(1,t))
	datos.append(atrib)
	datos.append(atrib)
	if t>0.:indices.append_array(PackedInt32Array([i-2,i-1,i,i,i-1,i+1]))

func _rama(p:Vector2,a:float,l:float,inicio:float,lapso:float,escala:float):
	var fase:=rng.randf()*TAU
	var ancho:=size.y*escala*rng.randf_range(.009,.033)
	var color:=Color(inicio,rng.randf(),lapso,1.)
	var brotes:=[]
	for j in 55:
		var t:=j/54.
		var dir:=Vector2.from_angle(a+.57*sin(12.*t+fase)+.22*sin(27.*t+fase))
		if j>0:p+=dir*l/54.
		_par(p,dir.orthogonal()*ancho*(1.-t*.96)*(1.+.13*sin(t*31.+fase)),t,color)
		if j%5==2:brotes.append([p,dir.angle()+(-1. if j%2 else 1.)*rng.randf_range(.45,1.31),inicio+t*lapso])
	for b in brotes:
		_hoja(b[0],b[1],b[2],escala)

func _hoja(p:Vector2,a:float,inicio:float,escala:float):
	var largo:=size.y*escala*rng.randf_range(.095,.26)
	var ancho:=largo*rng.randf_range(.101,.258)
	var curva:=rng.randf_range(-1.25,1.25)
	var color:=Color(inicio,rng.randf(),.72,1.)
	for j in 23:
		var t:=j/22.
		var dir:=Vector2.from_angle(a+curva*t*t)
		if j>0:p+=dir*largo/22.
		_par(p,dir.orthogonal()*ancho*pow(maxf(0.,sin(PI*t)),.78)*(1.23-.57*t)*rng.randf_range(.9,1.04),t,color)

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Color(0,0,0))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),indices,puntos,datos,coords)
	draw_rect(Rect2(Vector2.ZERO,size),Color.WHITE)
