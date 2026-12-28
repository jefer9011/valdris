extends Control
## Fondo, marco y definiciones heredan un solo fundido.
const Laton = preload("res://scripts/ui/laton_carta.gd")
const T = preload("res://scripts/ui/theme/ui_tokens.gd")
const MARGEN := Vector2(6, 8)
var marco := Control.new()
var separadores := PackedFloat32Array()

func _init():
	mouse_filter = MOUSE_FILTER_IGNORE
	modulate.a = 0.
	var copia := BackBufferCopy.new()
	copia.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(copia)
	var fondo := ColorRect.new()
	fondo.mouse_filter = MOUSE_FILTER_IGNORE
	var tinta := ShaderMaterial.new()
	tinta.shader = preload("res://scripts/ui/tooltips/columna_carta.gdshader")
	fondo.material = tinta
	add_child(fondo)
	fondo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	marco.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(marco)
	marco.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	marco.draw.connect(_dibujar)

func distribuir(paneles: Array[Control], carta: Rect2, pantalla: Vector2, en_mano: bool):
	var ancho := 0.
	var y := MARGEN.y
	var lineas := PackedFloat32Array()
	for panel in paneles:
		if panel != paneles[0]:
			lineas.append(y + T.SATELLITE_GAP * .5)
			y += T.SATELLITE_GAP
		panel.position = Vector2(MARGEN.x, y)
		ancho = maxf(ancho, panel.size.x)
		y += panel.size.y
	size = Vector2(ancho + MARGEN.x * 2., y + MARGEN.y)
	if lineas != separadores:
		separadores = lineas
		marco.queue_redraw()
	var borde := float(T.VIEWPORT_MARGIN)
	if not en_mano:
		scale = Vector2.ONE * minf(1., minf((pantalla.y - 2.*borde)/size.y, (pantalla.x - 2.*borde)/size.x))
		return
	var derecha := pantalla.x - carta.end.x
	var izquierda := carta.position.x
	var hueco := maxf(derecha, izquierda) - borde - T.TOOLTIP_GAP_FROM_TARGET
	var factor := minf(1., minf((pantalla.y - 2.*borde)/size.y, maxf(1., hueco)/size.x))
	scale = Vector2.ONE * factor
	var x := carta.end.x + T.TOOLTIP_GAP_FROM_TARGET if derecha >= izquierda else carta.position.x - T.TOOLTIP_GAP_FROM_TARGET - size.x * factor
	position = Vector2(x, clampf(carta.end.y - size.y * factor, borde, maxf(borde, pantalla.y - borde - size.y * factor))).round()

var hilo := PackedVector2Array()

func enlazar_acolito(insignia: Rect2, lado: int, pantalla: Vector2):
	var margen := float(T.VIEWPORT_MARGIN)
	var hueco := insignia.position.x if lado < 0 else pantalla.x - insignia.end.x
	var espacio := hueco - margen - 14.
	if espacio < size.x and espacio > size.x * .82:
		scale = Vector2.ONE * minf(scale.x, espacio / size.x)
	var dim := size * scale
	var ancho := minf(62., hueco - dim.x - margen)
	var x := insignia.position.x - ancho - dim.x if lado < 0 else insignia.end.x + ancho
	var y := maxf(74., insignia.get_center().y - dim.y * .5)
	var origen := insignia.position + Vector2(27., 28.)
	if ancho < 10.:
		# En ventanillas estrechas, colocar la ayuda fuera del hombro.
		x = insignia.get_center().x + lado * 112. - (dim.x if lado < 0 else 0.)
		y = insignia.end.y + 26.
	position = Vector2(x,y).clamp(Vector2.ONE * margen, pantalla - dim - Vector2.ONE * margen).round()
	var borde := Vector2(size.x if lado < 0 else 0., minf(size.y * .5, 51.))
	var inicio := (origen + Vector2(-31., 3.) - position) / scale if lado < 0 else (insignia.end + Vector2(-3., -18.) - position) / scale
	_trazar(inicio, borde)

func enlazar_jauria(insignia: Rect2, pantalla: Vector2):
	# La lectura queda en el aire sobre el sabueso, sin tapar a sus vecinos.
	var margen := float(T.VIEWPORT_MARGIN)
	var alto := insignia.position.y - 76.
	scale = Vector2.ONE * minf(scale.x, (alto - 22.) / size.y)
	var dim := size * scale
	var x := insignia.get_center().x - dim.x * .5
	position = Vector2(clampf(x, margen, pantalla.x - margen - dim.x), maxf(76., insignia.position.y - 44. - dim.y)).round()
	enlazar_intencion(insignia, 0.)

func enlazar_intencion(insignia: Rect2, pie: float):
	var caja := get_global_rect()
	var punto := insignia.get_center()
	if insignia.size.x <= 210.: punto.x = insignia.position.x + 27.
	var ancla := punto.clamp(caja.position + Vector2(14,14), caja.end - Vector2(14,14))
	if caja.end.y <= insignia.position.y:
		ancla.y = caja.end.y
		punto.y = insignia.position.y - 2.
	elif caja.position.y >= insignia.end.y:
		ancla.y = caja.position.y
		punto.y = insignia.end.y + pie + 2.
	elif caja.end.x <= insignia.position.x:
		ancla.x = caja.end.x
		punto.x = insignia.position.x - 3.
	else:
		ancla.x = caja.position.x
		punto.x = insignia.end.x
	_trazar((punto - position) / scale, (ancla - position) / scale)

func _trazar(inicio: Vector2, borde: Vector2):
	if not hilo.is_empty() and hilo[0].is_equal_approx(inicio) and hilo[-1].is_equal_approx(borde): return
	hilo.clear()
	for i in 17:
		var t := i / 16.
		var curva := Vector2.RIGHT if absf(inicio.y - borde.y) > absf(inicio.x - borde.x) else Vector2.DOWN
		hilo.append(inicio.lerp(borde, t) + curva * (sin(t * PI) * 3.))
	marco.queue_redraw()

func _dibujar():
	if not hilo.is_empty():
		marco.draw_polyline(hilo, Color("e7b96720"), 3., true)
		marco.draw_polyline(hilo, Color("efd19199"), 1., true)
		Laton.rombo(marco, hilo[-1], Vector2(3., 2.), Laton.ORO)
	marco.draw_rect(Rect2(Vector2.ONE, size - Vector2.ONE * 2.), Color("91744e"), false, 1.)
	Laton.esquinas(marco, size, 33.)
	for y in [4., size.y - 4.]:
		Laton.rombo(marco, Vector2(size.x * .5, y), Vector2(6., 2.5), Laton.ORO)
	for y in separadores:
		marco.draw_line(Vector2(21., y), Vector2(size.x - 21., y), Color("b6925d80"), 1., true)
