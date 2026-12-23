extends Node2D
## Proyección de la deuda sobre la toma que está interpretando La Escucha.
## No usa el generador aleatorio del combate ni recibe eventos de entrada.
const Regla = preload("res://scripts/combat/reves.gd")
const ORO = Color("ca9d60")
const SANGRE = Color("9c352e")
var reloj := 0.0
var progreso := 1.0
var origen := Vector3.ZERO
var destino := Vector3.ZERO
var toma: Texture2D
var region: Rect2
var variante := 0
var agua := false
var anterior: Texture2D
var antes: Rect2
var pausa := 0.0
var bronce: Texture2D

func iniciar(r: Dictionary, tipo: int, pozo := false) -> void:
	variante = clampi(tipo, 0, 3)
	agua = pozo
	bronce = load("res://art/escucha/b0idle_0.png")
	destino = Regla.forma(r)
	origen = destino
	if agua:
		# En el umbral se ve ceder el último cabo al alcanzar el agua.
		origen.x = 1.0
		progreso = 0.
		for sufijo in ["_0", "_1"]:
			atlas.append(load("res://art/escucha/b%didle%s.png" % [variante, sufijo]))
	set_process(agua)

var atlas: Array[Texture2D] = []
func _process(delta: float) -> void:
	var f := int(reloj * 40 / 4.245) % 40
	actualizar(atlas[f / 20], Rect2(Vector2(f % 4, (f % 20) / 4) * Vector2(372, 504), Vector2(372, 504)), delta)

func cambiar(r: Dictionary) -> void:
	var nuevo := Regla.forma(r)
	if destino == nuevo: return
	origen = postura()
	destino = nuevo
	progreso = 0.
	queue_redraw()

func postura() -> Vector3:
	return origen.lerp(destino, smoothstep(0., 1., progreso))

func actualizar(textura: Texture2D, cuadro: Rect2, delta: float) -> void:
	if toma == null or pausa >= 0.42:
		anterior = textura if toma == null else toma
		antes = cuadro if toma == null else region
		pausa = 0.
	toma = textura
	region = cuadro
	reloj += delta
	pausa += delta
	progreso = minf(1., progreso + delta / (1.25 if agua else 0.68))
	_mover_lino(delta)
	queue_redraw()

func hilo(a: Vector2, b: Vector2, c: Vector2, color: Color, grosor: float) -> void:
	var puntos := PackedVector2Array()
	for i in 17:
		var f := i / 16.
		puntos.append(a.lerp(b, f).lerp(b.lerp(c, f), f))
	draw_polyline(puntos, Color(.09, .035, .03, color.a), grosor + 1.6, true)
	draw_polyline(puntos, color, grosor, true)
	for i in range(1, 16, 3):
		draw_line(puntos[i], puntos[i + 1], Color(1., .84, .60, color.a * .48), .95, true)

func recorte(tex: Texture2D, marco: Rect2, rect: Rect2, lugar: Rect2, alfa := 1.) -> void:
	var k := marco.size / Vector2(372, 504)
	draw_texture_rect_region(tex, lugar, Rect2(marco.position + rect.position * k, rect.size * k), Color(1., 1., 1., alfa))

func _draw() -> void:
	if toma == null: return
	var forma := postura()
	var viejo := forma.x
	var peso := forma.y
	var nueva := forma.z
	var eco := maxf(peso, viejo * nueva)
	var u := sin(reloj * 1.65)
	var escala := Vector2.ONE / 1.5
	var giro := _inclinacion(forma)
	var pivote := Vector2(186, 252)
	draw_set_transform(-pivote.rotated(giro) / 1.5, giro, escala)
	var cuello := _cuello()
	var corte := cuello.x - 26.
	var alto := cuello.y + 12.
	var cara := Rect2(160, 0, 210, alto)
	if eco > 0.:
		recorte(anterior, antes, cara, Rect2(cara.position + Vector2(38, 37 + 4*u) * eco, cara.size), .93 * eco)
		var pliegue := Rect2(0, 85, corte, 415)
		recorte(anterior, antes, pliegue, Rect2(pliegue.position + Vector2(-30, 12), pliegue.size), .39 * eco)
	var toca := Rect2(0, 0, 372, alto)
	recorte(toma, region, toca, toca)
	# Recoger la cintura por franjas. La parte libre de la falda aún respira.
	var y := alto
	while y < 504.:
		var h := minf(504. - y, 6. if nueva > 0. or absf(pulso) > .01 else 504.)
		var pinza := nueva * exp(-pow((y - 296.) / 36., 2))
		var ancho := corte * (1. - .34 * pinza)
		var x := (corte - ancho) * .74 + 13. * pinza + nueva * u * maxf(0., y - 305.) * .04 + _onda(y)
		recorte(toma, region, Rect2(0, y, corte, h), Rect2(x, y, ancho, h + .26))
		y += h
	var hombro := Vector2(132, 132 + 3*u)
	var cintura := _cintura()
	var angulo := pendulo
	var campana := cuello + Vector2.DOWN.rotated(-angulo) * (119. - 48.*viejo - 27.*peso)
	suspension.pintar(self, ORO, 1.7)
	if viejo > 0.:
		var oro := Color(ORO, viejo)
		antiguo.pintar(self, oro, 2.8)
		hilo(hombro, Vector2(142, campana.y + 49), campana, oro, 1.4)
		hilo(hombro-Vector2(16,23), hombro+Vector2(12,15), hombro+Vector2(-8,67), oro, 2.)
		hilo(hombro-Vector2(6,7), hombro+Vector2(-12,12), hombro+Vector2(9,-2), oro, 3.)
		if peso > 0.:
			hilo(Vector2(100,212), Vector2(191,330), campana, Color(ORO,peso), 3.)
			hilo(Vector2(99,278), Vector2(238,409), campana, Color(ORO,peso), 2.2)
	if nueva > 0.:
		var rojo := Color(SANGRE, nueva)
		nuevo.pintar(self, rojo, 3.)
		suelto.pintar(self, rojo, 1.4)
		for i in 3:
			hilo(cintura+Vector2(-39, i*9-26), cintura+Vector2(0, i*8+12), cintura+Vector2(34, i*9-26), rojo, 3.)
		for i in 4:
			var punta := cintura + Vector2(-23 + i*16 + sin(reloj*1.6+i*.6)*14 + 18.*sin(reloj*3.2-i*.46)*pulso + 34.*pulso, 113-i*16-16.*pulso)
			draw_colored_polygon(PackedVector2Array([cintura-Vector2(8,1), cintura+Vector2(9,2), punta]), Color(.46,.08,.08,nueva))
			hilo(cintura, cintura.lerp(punta,.55)-Vector2(10,0), punta, rojo, 1.7)
		draw_circle(cintura, 9., Color(.23,.04,.03,nueva))
		hilo(cintura-Vector2(7,8), cintura+Vector2(-5,12), cintura+Vector2(11,-5), rojo, 2.8)
		hilo(cintura+Vector2(-8,6), cintura-Vector2(3,13), cintura+Vector2(10,8), rojo, 1.9)
		draw_arc(cintura, 8., .2, 5.9, 14, rojo, 3., true)
	draw_texture_rect_region(bronce, Rect2(campana - Vector2(16, 4), Vector2(33, 36)), Rect2(243, 178, 22, 24))
	if progreso < 1. and (origen.x > destino.x or origen.y > destino.y):
		var p := Vector2(146 + 78*progreso, 177 + 290*progreso*progreso)
		hilo(p-Vector2(61,23),p+Vector2(0,34),p+Vector2(74,-9),Color(ORO,sin(PI*progreso)),2.5)

const Lino = preload("res://scripts/combat/lino.gd")
const CUELLOS := [Vector2(254,143),Vector2(272,129),Vector2(237,155),Vector2(273,142)]
var suspension := Lino.new()
var antiguo := Lino.new()
var nuevo := Lino.new()
var suelto := Lino.new()
var pendulo := 0.
var velocidad := 0.
var impulso := 10.
var pulso := 0.
var asentado := false

func tiron() -> void:
	impulso = 0.
	velocidad -= 2.8

func _cuello() -> Vector2:
	return CUELLOS[variante]

func _inclinacion(f: Vector3) -> float:
	return f.x * .038 + maxf(f.y, f.x * f.z) * .052 - pulso * .092

func _onda(y: float) -> float:
	var t := impulso - (y - 285.) * .0018
	if t <= 0. or t >= 1.65: return 0.
	return -18. * smoothstep(168., 288., y) * sin(t*10.) * exp(-t*2.7)

func _cintura() -> Vector2:
	return Vector2(176. + 3.*sin(reloj*1.65) + _onda(298.), 298.)

func nudo_local() -> Vector2:
	return (_cintura() - Vector2(186,252)).rotated(_inclinacion(postura())) / 1.5

func _mover_lino(delta: float) -> void:
	impulso = minf(10., impulso + delta)
	pulso = sin(impulso * 8.2) * exp(-impulso * 2.45)
	var f := postura()
	var equilibrio := (.17 - .13*f.x)*sin(reloj*2.45) - .53*f.x - .29*f.y + .31*f.z
	if not asentado:
		pendulo = equilibrio
		asentado = true
	# La campana se frena antes cuando queda recogida bajo la toca.
	var tiempo := minf(delta, .16)
	while tiempo > 0.:
		var dt := minf(tiempo, 1./120.)
		velocidad += (55. * sin(equilibrio - pendulo) - (4.3 + 3.*f.x)*velocidad - 24.*pulso) * dt
		pendulo += velocidad * dt
		tiempo -= dt
	var cuello := _cuello()
	var campana := cuello + Vector2.DOWN.rotated(-pendulo) * (119. - 48.*f.x - 27.*f.y)
	suspension.avanzar(cuello - Vector2(4,12), campana, .6, delta)
	if f.x > 0.:
		antiguo.avanzar(Vector2(132, 132 + 3*sin(reloj*1.65)), campana, 16. + 7.*f.y, delta)
	if f.z > 0.:
		var tenso := smoothstep(.15,.39,impulso) - smoothstep(.52,.95,impulso)
		nuevo.avanzar(_cintura(), campana, 38. - 32.*tenso, delta)
		suelto.avanzar(_cintura(), campana, 62. - 43.*tenso, delta)
