extends Node2D
## Una ráfaga en coordenadas de la talla, compartida por el mapa y su ficha.
const DURACION := 1.14
var tipo: String
var edad := 0.
var motas: Array[Vector4] = []

func emitir(icono: TextureRect, clave: String, semilla: int) -> void:
	tipo = clave
	var azar := RandomNumberGenerator.new()
	azar.seed = semilla
	var total: int = {"B":18,"E":48,"T":58,"A":60,"R":68}[clave]
	for i in total:
		motas.append(Vector4(azar.randf(),azar.randf(),azar.randf(),azar.randf()))
	icono.add_child(self)

func _process(delta: float) -> void:
	edad += delta
	if edad >= (.52 if tipo=="B" else DURACION) or not MapRitualDesign.motion_enabled:
		queue_free()
		return
	queue_redraw()

func brillo(p: Vector2, radio: float, c: Color, a: float) -> void:
	draw_circle(p,radio*4.,Color(c,.065*a))
	draw_circle(p,radio*2.,Color(c,.18*a))
	draw_circle(p,radio,Color(c,a),true,-1.,true)

func hoja(p: Vector2, angulo: float, largo: float, ancho: float, c: Color) -> void:
	var eje := Vector2.from_angle(angulo)*largo
	var ala := eje.orthogonal().normalized()*ancho
	draw_colored_polygon(PackedVector2Array([p-eje,p+ala,p+eje*1.35,p-ala*.65]),c)
	draw_line(p-eje,p+eje*.8,Color(.94,.76,.44,c.a*.6),.56,true)

func _draw() -> void:
	var caja: Vector2 = get_parent().size
	var escala := minf(caja.x,caja.y)/120.
	draw_set_transform(caja*.5,0.,Vector2.ONE*escala)
	var t := edad/DURACION
	for i in motas.size():
		var r := motas[i]
		if tipo=="B":
			chispa(r,i)
			continue
		if tipo=="R" and i<44:
			llama(r)
			continue
		var inicio := r.x*.39
		var u := (t-inicio)/((1.-inicio)*(.68+.32*r.y))
		if u <= 0. or u >= 1.: continue
		var a := smoothstep(0.,.13,u)*(1.-smoothstep(.58,1.,u))
		var lado := -1. if i%2==0 else 1.
		var fase := r.z*TAU
		var p: Vector2
		match tipo:
			"E":
				# Polvo de óxido y escamas que se desprenden de los dos badajos.
				var origen:Vector2=[Vector2(-36.,3.),Vector2(32.,6.),Vector2(-27.,8.),Vector2(40.,0.)][i%4]
				p=origen+Vector2((r.z-.5)*6.,r.y*3.)
				p+=Vector2(lado*(5.+r.w*25.)*u+sin(8.*u+fase)*4.,48.*u*u-15.*u*r.y)
				if i%3==0:
					brillo(p,.56+r.y*.49,Color("e16a33"),a)
				else:
					hoja(p,fase+u*5.,1.6+r.w*1.8,.55+r.y,Color(.11,.067,.042,a))
			"R":
				# Las brasas salen del fuego y se enfrían con la altura.
				p=Vector2(13.*(r.z-.5)+sin(u*7.+fase)*u*11.+lado*r.w*18.*u,-12.-(38.+48.*r.y)*u)
				var c := Color("fff4bd").lerp(Color("ef4714"),minf(1.,u*1.6))
				draw_line(p,p+Vector2(-lado*r.w,2.+4.*r.w),Color(c,.52*a),1.,true)
				brillo(p,(1.42-u)*(.52+.4*r.w),c,a)
			"T":
				# El polen nace en los estambres de la amapola, a la derecha del tallo.
				var origen := Vector2(32.,-36.)
				var vuelo := Vector2(14.+r.w*32.,-35.+r.z*48.)*u
				p=origen+vuelo+Vector2(sin(fase+u*6.)*(3.+u*13.),u*u*34.+4.*sin(fase+u*3.))
				if i%9==0:
					hoja(p,fase+u*6.,1.4+r.y*1.7,.6+absf(sin(u*9.+fase)),Color(.64,.35,.09,a))
				else:
					brillo(p,.45+.65*r.z,Color("ffda76"),a*.92)
			"A":
				# El umbral aspira los hilos desde fuera de la piedra.
				var boca := Vector2(1.,3.)
				var eje := Vector2(1.,.79)
				var radio := (42.+r.w*39.)*pow(1.-u,1.5)
				var ang := fase+2.1*u
				p=boca+Vector2.from_angle(ang)*eje*radio
				var cola := boca+Vector2.from_angle(ang-.135*r.w)*eje*(radio+4.*(1.-u))
				var c := Color("aa9972").lerp(Color("ffefb7"),u)
				draw_line(cola,p,Color(c,a*.62),.8,true)
				brillo(p,.48+r.w*.7,c,a)

func chispa(r: Vector4, i: int) -> void:
	# Contacto entre los incisivos y el filo. Dos arranques apenas desfasados.
	var t := edad-.032-r.x*.046
	var vida := .18+.24*r.y
	if t<=0. or t>=vida: return
	var u := t/vida
	var origen := Vector2(-23.+r.z*11.,8.+r.z*2.)
	var ang := lerpf(-1.13,.49,r.w)
	var v := Vector2(-cos(ang),sin(ang))*(148.+r.y*104.)
	if i%5==0: v.x*=-.58
	var p := origen+v*t+Vector2.DOWN*255.*t*t
	var cola := p-(v+Vector2.DOWN*510.*t)*(.051-.032*u)
	var c := Color("fffbd6").lerp(Color("ff8124"),u*.88)
	var a := 1.-smoothstep(.23,1.,u)
	draw_line(cola,p,Color(c,a*.96),1.22,true)
	brillo(p,1.08-.57*u,c,a)
	if i==0:
		brillo(origen,3.,Color("fff1bf"),1.-smoothstep(.0,.085,t))

func llama(r: Vector4) -> void:
	# Lenguas de fuego con base ancha, núcleo claro y punta arrastrada por el aire.
	var u := (edad-.68*r.x)/(.27+.18*r.y)
	if u<=0. or u>=1.: return
	var a := smoothstep(.0,.15,u)*(1.-smoothstep(.52,1.,u))
	var fase := r.z*TAU
	var x := (r.w-.5)*18.*(1.-.52*u)+sin(fase+u*5.)*3.*u
	var p := Vector2(x+sin(edad*12.)*u*4.,-4.-u*(24.+r.y*25.))
	var ancho := (2.2+3.*r.z)*(1.-.62*u)
	var alto := (9.+12.*r.y)*(1.-.33*u)
	var punta := Vector2(4.*sin(fase+u*6.),-alto)
	var medio := Vector2(-punta.x*.35,-alto*.38)
	var borde := Color(1.,.18,.016,0.)
	var nucleo := Color("fff4a4").lerp(Color("ff4d08"),u)
	nucleo.a=.82*a
	var centro := Color(1.,.37,.018,.52*a)
	var base := p+Vector2(0.,alto*.26)
	var izq := p+medio-Vector2(ancho,0.)
	var der := p+medio+Vector2(ancho,0.)
	var cima := p+punta
	var puntos := PackedVector2Array([base,izq,cima,der,base])
	for j in 4:
		draw_polygon(PackedVector2Array([p+medio*.65,puntos[j],puntos[j+1]]),
			PackedColorArray([nucleo,centro if j==0 else borde,centro if j==3 else borde]))
