extends RefCounted
## Una posición por capítulo o pila. Solo conserva índices entre reconstrucciones.
var indices := {}
var mando := false
var eje := Vector2.ZERO

func entrada(e:InputEvent) -> int:
	if e is InputEventMouseButton or e is InputEventKey:
		mando = false
		eje = Vector2.ZERO
	if e is InputEventJoypadButton and e.pressed:
		teclas=nombres(e.device)
		mando = true
		return e.button_index
	if e is InputEventJoypadMotion and e.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:
		var i := int(e.axis)
		if absf(e.axis_value)<.32: eje[i]=0
		if absf(e.axis_value)<.6 or eje[i]!=0 or eje[1-i]!=0: return -2
		eje[i]=signf(e.axis_value)
		teclas=nombres(e.device)
		mando=true
		if i==0: return JOY_BUTTON_DPAD_LEFT if eje[i]<0 else JOY_BUTTON_DPAD_RIGHT
		return JOY_BUTTON_DPAD_UP if eje[i]<0 else JOY_BUTTON_DPAD_DOWN
	return -1

func mover(pagina,lista:Container,scroll:ScrollContainer,respaldo:Control,boton:=-1):
	if not mando or not lista.is_visible_in_tree():return
	var items:=lista.get_children().filter(func(n):return n is Control and n.visible and n.focus_mode==Control.FOCUS_ALL)
	if items.is_empty():
		respaldo.grab_focus()
		return
	var columnas:int=lista.columns if lista is GridContainer else 1
	var i:=items.find(lista.get_viewport().gui_get_focus_owner())
	if i<0 or boton==-1:
		i=clampi(indices.get(pagina,0),0,items.size()-1)
	elif boton==JOY_BUTTON_DPAD_LEFT:i=maxi(0,i-1)
	elif boton==JOY_BUTTON_DPAD_RIGHT:i=mini(items.size()-1,i+1)
	elif boton==JOY_BUTTON_DPAD_UP:i=maxi(0,i-columnas) if i>=columnas else i
	elif boton==JOY_BUTTON_DPAD_DOWN and i-i%columnas+columnas<items.size():i=mini(items.size()-1,i+columnas)
	indices[pagina]=i
	items[i].grab_focus()
	scroll.ensure_control_visible(items[i])

var teclas:=["B","A","Y","X","L","R","ZR"]

func iniciar(visor:Node):
	indices.clear()
	eje=Vector2.ZERO
	var padre=visor.get_parent()
	while padre and not padre.has_node("Mando"):padre=padre.get_parent()
	var control=padre.get_node("Mando") if padre else null
	mando=control!=null and control.pad>=0
	if mando:teclas=control.names

static func nombres(pad:int)->Array:
	var device:=Input.get_joy_name(pad).to_lower()
	if "dualsense" in device or "ps5" in device or "playstation" in device:return ["×","○","□","△","L1","R1","R2"]
	elif Input.get_joy_guid(pad).to_lower().substr(8,4)=="7e05" or "nintendo" in device or "switch" in device or "nyxi" in device:return ["B","A","Y","X","L","R","ZR"]
	else:return ["×/A","○/B","□/X","△/Y","L1","R1","R2"]
