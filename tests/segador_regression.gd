extends Node
const B=preload("res://scripts/combat/bestiario.gd")
const State=CombatStateMachine.State
var errores:=0
var c
var k
func check(ok:bool,msg:String):
	if not ok:
		push_error("CHECK FAILED "+msg)
		errores+=1
	else:print("OK245 ",msg)
func _ready():
	if not OS.get_user_data_dir().contains("ValdrisValidation"):
		get_tree().quit(2)
		return
	run.call_deferred()
func frames(n:int):
	for i in n:await get_tree().process_frame
func turno(bloqueo:int,danio:int):
	var salud:int=c.player_current_health
	var turno_anterior:int=c.turn_count
	c.player_block=bloqueo
	c.player_visual.update_block(bloqueo)
	await c._on_end_turn_pressed()
	for j in 1600:
		if c.turn_count>turno_anterior and c.fsm.current_state==State.PLAYER_TURN:break
		await frames(1)
	check(c.turn_count>turno_anterior and c.player_current_health==salud-danio,"Turno %d · pérdida %d, real %d"%[turno_anterior,danio,salud-c.player_current_health])
	await frames(8)
func run():
	Engine.time_scale=10.
	RunState.current_slot=98
	ProgressionManager.load_progression(98)
	RunState.reset_run_state()
	check(B.iniciar("segador",0,0),"Ensayo del Segador")
	c=load(B.COMBATE).instantiate()
	add_child(c)
	for j in 600:
		if c.fsm.current_state==State.PLAYER_TURN:break
		await frames(1)
	k=c.ring
	await frames(12)
	check(k.has_method("lectura_segador") and c.enemy.current_health==74,"Élite independiente")
	var lectura=c.combat_ui.ritual_layout.reading
	check(lectura._entry(0).value=="6 → 5","Lectura de ida y vuelta")
	c.enemy.weak_turns=1
	c.enemy.vulnerable_turns=2
	var detalle:String=lectura._entry(0).detail
	check("Débil  1" in detalle and "Vulnerable  2" in detalle,"Conserva los estados en la intención")
	c.enemy.weak_turns=0
	c.enemy.vulnerable_turns=0
	await turno(4,7)
	await turno(8,0)
	check(k.bound==2 and k.exposed and k.intent(c.enemy).value==27,"Nudo insuficientemente cubierto")
	c.enemy.take_damage(36,true,false)
	await frames(10)
	check(not k.despierto and k.intent(c.enemy).value==27,"A 38 PV no despierta")
	c.enemy.take_damage(1,true,false)
	await get_tree().create_timer(1.12).timeout
	check(k.despierto and k.brote==1. and k.intent(c.enemy).value==32,"Despierta a 37 PV")
	check(lectura._entry(0).value=="16 → 16","Entierro bifurcado")
	await turno(23,9)
	check(k.bound==1 and k.intent(c.enemy).name=="Vísperas","Vísperas")
	await turno(0,0)
	check(k.bound==0 and k.intent(c.enemy).value==19,"Segundo ciclo, +3 y +5 una sola vez")
	check(lectura._entry(0).value=="7 → 6 → 6","Lectura de tres contactos")
	await turno(9,10)
	await turno(9,0)
	check(k.bound==2 and not k.exposed and k.intent(c.enemy).value==29,"Con nueve, la raíz pierde tres")
	check(k.snapshot()=={"bound":2,"exposed":false},"Estado de la atadura")
	k.bound=0
	check(k.intent(c.enemy).value==22,"Sin atadura no hay bonificación")
	c.queue_free()
	await frames(6)
	if RunState.practice:RunState.end_practice()
	await AudioManager.prepare_shutdown()
	print("FIN245 ",errores)
	get_tree().quit(errores)
