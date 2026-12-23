extends RefCounted
## Lino sin masa en los extremos. Las fibras intermedias retienen su velocidad.
const PASO := 1.0 / 120.0
const TRAMOS := 12
var puntos := PackedVector2Array()
var previos := PackedVector2Array()
var acumulado := 0.0
var fase := 0.0

func anudar(a: Vector2, b: Vector2, flecha: float) -> void:
	puntos.resize(TRAMOS + 1)
	for i in TRAMOS + 1:
		var u := float(i) / TRAMOS
		puntos[i] = a.lerp(b, u) + Vector2.DOWN * (4. * flecha * u * (1. - u))
	previos = puntos.duplicate()
	acumulado = 0.
	fase = 0.

func avanzar(a: Vector2, b: Vector2, holgura: float, delta: float) -> void:
	if puntos.is_empty(): anudar(a, b, sqrt(maxf(0., holgura * a.distance_to(b) * .38)))
	acumulado += clampf(delta, 0., .1)
	var pasos := int(acumulado / PASO)
	acumulado -= pasos * PASO
	var inicio := puntos[0]
	var fin := puntos[TRAMOS]
	# Interpolar las anclas al cambiar de pose para que no lancen la cuerda.
	for n in pasos:
		var f := float(n + 1) / pasos
		var p := inicio.lerp(a, f)
		var q := fin.lerp(b, f)
		var tramo := (p.distance_to(q) + holgura) / TRAMOS
		fase += PASO
		for i in range(1, TRAMOS):
			var x := puntos[i]
			var aire := Vector2(128. * sin(fase * 2.6 - i * .29), 1470.)
			puntos[i] = x + (x - previos[i]).limit_length(6.) * .967 + aire * PASO * PASO
			previos[i] = x
		puntos[0] = p
		puntos[TRAMOS] = q
		for vuelta in 6:
			for j in TRAMOS:
				var i := j if vuelta % 2 == 0 else TRAMOS - j - 1
				var d := puntos[i + 1] - puntos[i]
				var corregir := d - d.limit_length(tramo)
				if i > 0: puntos[i] += corregir * (1. if i == TRAMOS - 1 else .5)
				if i < TRAMOS - 1: puntos[i + 1] -= corregir * (1. if i == 0 else .5)
	puntos[0] = a
	puntos[TRAMOS] = b

func pintar(lienzo: CanvasItem, tono: Color, ancho: float) -> void:
	if puntos.is_empty() or tono.a <= .001: return
	lienzo.draw_polyline(puntos, Color(.10, .035, .021, tono.a * .93), ancho + 1.6, true)
	lienzo.draw_polyline(puntos, tono, ancho, true)
	for i in TRAMOS:
		var canto := (puntos[i+1] - puntos[i]).orthogonal().normalized() * ancho * .23
		lienzo.draw_line(puntos[i]+canto, puntos[i].lerp(puntos[i+1], .58)+canto, Color(1.,.79,.51,tono.a*.54), .86, true)
