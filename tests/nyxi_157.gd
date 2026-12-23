extends Node
const B = preload("res://scripts/combat/bestiario.gd")
var fallos := 0
var total := 0
var salida := OS.get_environment("LAMINAS")
var dispositivo := 0
func _ready() -> void:
	if not OS.get_user_data_dir().contains("ValdrisValidation"):
		get_tree().quit(2)
		return
	probar.call_deferred()
func tic(n:=3) -> void:
	for i in n: await get_tree().process_frame
func ver(ok: bool, texto: String) -> void:
	total+=1
	if not ok:
		fallos+=1
		push_error("FALLO157 "+texto)
	else: print("OK157 ",texto)
func pulsar(k:int,n:=4) -> void:
	for down in [true,false]:
		var e:=InputEventJoypadButton.new()
		e.button_index=k
		e.device=dispositivo
		e.pressed=down
		Input.parse_input_event(e)
		await tic(2)
	await tic(n)
func eje(k:int,v:float) -> void:
	var e:=InputEventJoypadMotion.new()
	e.axis=k
	e.device=dispositivo
	e.axis_value=v
	Input.parse_input_event(e)
	await tic()
func foto(titulo:String) -> void:
	if salida.is_empty():return
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_png(salida.path_join(titulo+".png"))
func probar() -> void:
	var v=load(B.ESCENA).instantiate()
	add_child(v)
	await tic(10)
	v.get_node("Mando")._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await pulsar(JOY_BUTTON_DPAD_DOWN)
	ver(v.rivales[0].has_focus() and B.rival==0,"Sin navegación nativa en segundo plano")
	v.get_node("Mando")._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	v.rivales[0].grab_focus()
	await pulsar(JOY_BUTTON_RIGHT_SHOULDER)
	ver(B.grupo==1 and v.rivales[0].has_focus(),"R avanza a Élites")
	await pulsar(JOY_BUTTON_LEFT_SHOULDER)
	ver(B.grupo==0,"L vuelve al Anillo")
	await eje(JOY_AXIS_LEFT_Y,.2)
	ver(v.rivales[0].has_focus(),"Zona muerta")
	await eje(JOY_AXIS_LEFT_Y,.79)
	await eje(JOY_AXIS_LEFT_Y,.92)
	await tic(30)
	ver(v.rivales[1].has_focus() and B.rival==1,"Un movimiento elige una sola ficha")
	await eje(JOY_AXIS_LEFT_X,.71)
	ver(v.rivales[1].has_focus(),"Diagonal sin salto de columna")
	await eje(JOY_AXIS_LEFT_X,0.)
	await eje(JOY_AXIS_LEFT_Y,0.)
	await pulsar(JOY_BUTTON_DPAD_RIGHT)
	ver(v.salas.has_focus(),"Derecha pasa al escenario")
	await pulsar(JOY_BUTTON_A)
	await pulsar(JOY_BUTTON_DPAD_RIGHT)
	ver(v.selector.visible and B.sala==1,"Vista previa de escenario")
	v.get_node("Mando")._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await pulsar(JOY_BUTTON_DPAD_LEFT)
	v.get_node("Mando")._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	ver(v.selector.visible and B.sala==1 and v.salas.has_focus(),"Retomar una sala pendiente sin cambiarla")
	v.get_node("Mando")._connection(dispositivo,false)
	await tic()
	ver(not v.selector.visible and B.sala==0,"Desconectar revierte una elección pendiente")
	v.get_node("Mando")._connection(dispositivo,true)
	await tic()
	v.queue_free()
	await tic()
	ver(B.iniciar("pesador",2,3),"Juez con Cordura en el trigal")
	RunState.current_deck.clear()
	for i in 5: RunState.current_deck.append(load("res://resources/letania/voz.tres"))
	var c=load(B.COMBATE).instantiate()
	add_child(c)
	var m=c.get_node("Mando")
	for j in 600:
		if c.fsm.current_state==CombatStateMachine.State.PLAYER_TURN: break
		await tic(1)
	await tic(22)
	await pulsar(JOY_BUTTON_DPAD_RIGHT)
	await pulsar(JOY_BUTTON_DPAD_RIGHT)
	var antes=m.card
	var ix:int=m.index
	var energia:int=c.energy
	ver(is_instance_valid(antes),"Carta elegida")
	c._on_card_tooltip_requested("","",0.,antes)
	ver(TooltipManager.data.primary==m.names[2]+" para ampliar.","La ayuda muestra el botón del mando")
	var raton:=InputEventMouseMotion.new()
	raton.relative=Vector2(7,0)
	raton.position=m.pointer_at_switch+raton.relative
	m._input(raton)
	await tic()
	ver(m.pad==dispositivo and m.card==antes,"Puntero 7 px conserva la carta")
	await pulsar(JOY_BUTTON_DPAD_RIGHT)
	ver(m.index==ix+1,"Primer paso tras movimiento leve")
	await pulsar(JOY_BUTTON_A)
	ver(m.aim.size()==1 and c.targeting_line.current_target==c.enemy,"Apuntar al Juez")
	antes=m.card
	m._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await tic()
	ver(m.aim.is_empty() and not c.targeting_line.is_active and m.pad<0,"Suspensión segura")
	m._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	await tic()
	ver(m.pad==dispositivo and m.card==antes and c.energy==energia,"Regreso sin gastar energía")
	m._connection(dispositivo,false)
	await tic()
	m._connection(dispositivo,true)
	await tic()
	ver(m.pad==dispositivo and m.card==antes and c.energy==energia,"Reconexión conserva la selección")
	raton.relative=Vector2(38,0)
	raton.position=m.pointer_at_switch+raton.relative
	m._input(raton)
	await tic()
	ver(m.pad<0 and m.card==null,"Puntero intencional recupera el ratón")
	c._on_card_tooltip_requested("","",0.,antes)
	ver(TooltipManager.data.primary=="Clic derecho para ampliar.","La ayuda vuelve al ratón")
	c.queue_free()
	await tic()
	print("FIN157 ",total," ",fallos)
	get_tree().quit(int(fallos>0))
