extends Node
## El eje derecho desplaza el contenido sin confirmar elecciones.
const VELOCIDAD := 620.
const UMBRAL := .22
var dispositivo := -1
var fuerza := 0.
var resto := 0.
var destino: ScrollContainer
var fila: Control

static func curva(valor: float) -> float:
	var u := clampf((absf(valor) - UMBRAL) / (1. - UMBRAL), 0., 1.)
	return signf(valor) * lerpf(u, u*u, .55)

func _ready():
	parar()
	Input.joy_connection_changed.connect(_conexion)

func _conexion(id: int, conectado: bool):
	if not conectado and dispositivo == id: parar()

func _notification(what: int):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT: parar()

func parar():
	set_process(false)
	dispositivo = -1
	destino = null
	fila = null
	resto = 0.
	fuerza = 0.

func entrada(e: InputEvent, lista: ScrollContainer = null, opciones: Control = null) -> bool:
	if not e is InputEventJoypadMotion:
		if e is InputEventJoypadButton and e.pressed: _reubicar_foco()
		if e is InputEventMouseButton or e is InputEventKey or e is InputEventJoypadButton: parar()
		return false
	if e.axis != (JOY_AXIS_RIGHT_X if opciones else JOY_AXIS_RIGHT_Y):
		if e.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y] and absf(e.axis_value) >= .6: parar()
		return false
	if dispositivo != -1 and dispositivo != e.device: return false
	var nueva := curva(e.axis_value)
	if nueva == 0.:
		_reubicar_foco()
		parar()
		return false
	if lista and not lista.get_v_scroll_bar().visible: return false
	if not lista and (not opciones or opciones.get_child_count() == 0): return false
	var cambio := signf(nueva) != signf(fuerza)
	if cambio or destino != lista: resto = 0.
	dispositivo = e.device
	destino = lista
	fila = opciones
	fuerza = nueva
	if fila and cambio:
		_avanzar()
		resto = -.35
	set_process(true)
	get_viewport().set_input_as_handled()
	return true

# Mantener la columna y evitar que confirmar elija una carta fuera de pantalla.
func _reubicar_foco():
	if not is_instance_valid(destino) or not destino.is_visible_in_tree(): return
	var foco := get_viewport().gui_get_focus_owner()
	if not foco or not destino.is_ancestor_of(foco): return
	var area := destino.get_global_rect()
	var centro := foco.get_global_rect().get_center()
	if area.has_point(centro): return
	var mejor: Control
	var distancia := INF
	for item in foco.get_parent().get_children():
		if not item is Control or item.focus_mode != Control.FOCUS_ALL or not item.is_visible_in_tree(): continue
		var rect: Rect2 = item.get_global_rect()
		if rect.position.y < area.position.y or rect.end.y > area.end.y: continue
		var d := centro.distance_squared_to(rect.get_center())
		if d < distancia:
			distancia = d
			mejor = item
	if mejor: mejor.grab_focus()
	else: foco.release_focus()

func _avanzar():
	var indice := -1
	var foco := get_viewport().gui_get_focus_owner()
	for i in fila.get_child_count():
		if fila.get_child(i)._select_btn == foco: indice = i
	var ultimo := fila.get_child_count() - 1
	if indice < 0: indice = 0 if fuerza > 0. else ultimo
	else: indice = clampi(indice + int(signf(fuerza)), 0, ultimo)
	var boton: Button = fila.get_child(indice)._select_btn
	if not boton.disabled and not boton.has_focus(): boton.grab_focus()

func _process(delta: float):
	var dt := minf(delta, .05)
	if is_instance_valid(fila) and fila.is_visible_in_tree() and fila.get_child_count():
		resto += absf(fuerza) * dt * 3.4
		if resto >= 1.:
			resto -= 1.
			_avanzar()
		return
	if not is_instance_valid(destino) or not destino.is_visible_in_tree() or not destino.get_v_scroll_bar().visible:
		parar()
		return
	resto += fuerza * dt * VELOCIDAD
	var paso := int(resto)
	resto -= paso
	destino.scroll_vertical += paso
