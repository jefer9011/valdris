extends Control
## Friso de ayuda de la oferta. La entrada sigue a cargo de Mando.
const ORO := Color("c3985f")
const LUZ := Color("ffdf9d")
const SOMBRA := Color("725037")
const MARFIL := Color("f1dfc1")
var acciones: Array = []
var cambio: Tween

func _ready():
	mouse_filter = MOUSE_FILTER_IGNORE
	hide()

func presentar(pasar: bool, botones: Array, ancho: float):
	var lista := [["↑", "Volver a la carta"], [botones[0], "Continuar sin carta"]] if pasar else [
		["↔", "Cartas"], [botones[2], "Ampliar"], [botones[0], "Elegir"], ["↓", "Pasar"]]
	var nuevo := not visible or lista != acciones
	if nuevo:
		acciones = lista
		var total := 176. + (lista.size() - 1) * 52.
		for par in lista: total += _ancho(par)
		size = Vector2(ceilf(total), 62)
		show()
		queue_redraw()
		if cambio: cambio.kill()
		modulate.a = 1.
		if MapRitualDesign.motion_enabled:
			cambio = create_tween()
			cambio.tween_property(self, "modulate:a", 1., .14).from(.35).set_trans(Tween.TRANS_SINE)
	scale = Vector2.ONE * minf(1., (ancho - 24.) / size.x)
	position = Vector2(roundf((ancho - size.x * scale.x) * .5), 10.)

func _ancho(par: Array) -> float:
	return _insignia(par[0]) + 12. + ceilf(RitualDesign.heading_font().get_string_size(par[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x)

func _insignia(tecla: String) -> float:
	return 54. if tecla.length() > 1 or tecla == "↔" else 38.

func _rombo(p: Vector2, w: float, h: float, color: Color):
	draw_colored_polygon(PackedVector2Array([p-Vector2(w,0),p-Vector2(0,h),p+Vector2(w,0),p+Vector2(0,h)]), color)

func _draw():
	if acciones.is_empty(): return
	var y := size.y * .5
	# Dos filetes biselados rematan en puntas de lanza.
	for lado in [1., -1.]:
		var inicio := 0. if lado > 0 else size.x
		var p := Vector2(inicio,y)
		var v := Vector2(lado,0)
		draw_line(p+v*3,p+v*72,ORO,1.5,true)
		_rombo(p+v*11,10,3,ORO)
		_rombo(p+v*49,10,15,ORO)
		_rombo(p+v*49,8,12,Color("21161a"))
		_rombo(p+v*49,4,7,LUZ)
		for signo in [-1.,1.]:
			var u := Vector2(0,signo)
			draw_polyline(PackedVector2Array([p+v*28,p+v*49+u*20,p+v*61+u*20,p+v*68+u*26,p+v*114+u*26]),ORO,1.3,true)
			draw_line(p+v*73+u*23,p+v*134+u*23,SOMBRA,1.,true)
	for alto in [5.,size.y-5.]:
		draw_line(Vector2(114,alto),Vector2(size.x-114,alto),SOMBRA,1.)
	var x := 88.
	for i in acciones.size():
		var par: Array = acciones[i]
		if i:
			_rombo(Vector2(x+26,y),3,6,ORO)
			x += 52.
		var w := _insignia(par[0])
		var centro := Vector2(x+w*.5,y)
		if par[0] in ["↔","↓","↑"]:
			var dir := Vector2.RIGHT if par[0]=="↔" else (Vector2.DOWN if par[0]=="↓" else Vector2.UP)
			var radio := 22. if dir.x else 14.
			draw_line(centro-dir*radio,centro+dir*radio,ORO,2.,true)
			_punta(centro+dir*radio,dir)
			if dir.x: _punta(centro-dir*radio,-dir)
			else: _rombo(centro-dir*radio,3,4,ORO)
		else:
			var fuente := ThemeDB.fallback_font
			var puntos := 18 if w>38 else 22
			draw_set_transform(centro,0,Vector2(w/38.,1))
			draw_circle(Vector2.ZERO,19,Color("302021"))
			draw_arc(Vector2.ZERO,18,0,TAU,48,ORO,1.7,true)
			draw_arc(Vector2.ZERO,15,0,TAU,48,SOMBRA,1.,true)
			draw_arc(Vector2.ZERO,18,PI,PI*1.6,20,LUZ,1.4,true)
			draw_set_transform(Vector2.ZERO)
			draw_string(fuente,Vector2(x,y+7),par[0],HORIZONTAL_ALIGNMENT_CENTER,w,puntos,LUZ)
		draw_string(RitualDesign.heading_font(),Vector2(x+w+12,y+9),par[1],HORIZONTAL_ALIGNMENT_LEFT,-1,26,MARFIL)
		x += _ancho(par)

func _punta(p: Vector2, d: Vector2):
	var base := p-d*12
	var ala := d.orthogonal()*6
	draw_colored_polygon(PackedVector2Array([p,base+ala,base+d*4,base-ala]),LUZ)
