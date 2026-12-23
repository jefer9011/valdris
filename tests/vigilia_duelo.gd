extends Node
const B=preload("res://scripts/combat/bestiario.gd")
var c
var j:=0
var errores:=0
var ruta:=OS.get_environment("LAMINAS")
var pelicula:=OS.get_environment("VIDEO")
var inicio:=false
var ultimo:=""
var golpes:=[]
var cuenta:=0
func _ready():
	if not OS.get_user_data_dir().contains("ValdrisValidation"):
		get_tree().quit(2)
		return
	probar.call_deferred()

func revisar(ok:bool,caso:String):
	cuenta+=1
	if not ok:
		errores+=1
		push_error("FALLO158 "+caso)

func _process(_dt):
	if not inicio:return
	var a=c.player_visual.clea
	var b=c.ring
	var estado=str(c.turn_count," ",c.player_current_health," ",c.player_block," ",c.enemy.current_health," ",c.energy," ",a.action," / ",b.clip)
	if estado!=ultimo:
		print("MARCA158 ",j," ",estado)
		ultimo=estado
	if b.active==0 and b.clip not in golpes:golpes.append(b.clip)
	if not pelicula.is_empty() or (not ruta.is_empty() and j in [0,34,80,115,139,168,209,247,290,318,410,555,710]):
		RenderingServer.force_draw(false)
		var im:=get_viewport().get_texture().get_image()
		if not pelicula.is_empty():
			if im.save_jpg(pelicula.path_join("%05d.jpg"%j),.96)!=OK: get_tree().quit(4)
		else:im.save_png(ruta.path_join("%04d.png"%j))
	j+=1

func esperar(n:int):
	for i in n:await get_tree().process_frame

func jugar(nombre:String):
	for carta in c.combat_ui.hand_container.get_children():
		if carta is CardVisual and carta.card_data.id=="bv_"+nombre and not carta.is_leaving:
			var prev:int=c.cards_played_this_turn
			await c.play_card(carta,c.enemy if nombre=="golpe" else c.player_visual)
			revisar(c.cards_played_this_turn==prev+1,"Carta "+nombre)
			return
	revisar(false,"Falta "+nombre)

func probar():
	seed(158)
	revisar(B.iniciar("palido",2,0),"Inicio")
	RunState.current_deck.clear()
	for x in ["golpe","golpe","escudo","escudo","escudo"]:
		RunState.current_deck.append(load("res://resources/letania/"+x+".tres"))
	c=load(B.COMBATE).instantiate()
	add_child(c)
	for t in 720:
		if c.fsm.current_state==CombatStateMachine.State.PLAYER_TURN:break
		await esperar(1)
	await esperar(38)
	revisar(c.is_player_turn and c.enemy.current_health==58 and c.player_current_health==50,"PV")
	inicio=true
	for turno in 3:
		await esperar(108 if turno==0 else 18)
		revisar(c.ring.pick(c.ring.feet()-Vector2(0,120))==c.enemy,"Blanco")
		if turno!=2:
			await jugar("golpe")
			await esperar(24)
		if turno==0 or turno==2:
			await jugar("escudo")
			await esperar(57)
		await c._on_end_turn_pressed()
		for k in 1300:
			if c.is_player_turn and c.turn_count>turno+1:break
			await esperar(1)
		revisar(c.is_player_turn and c.turn_count==turno+2,"Turno siguiente")
	await esperar(50)
	inicio=false
	revisar(golpes.has("golpe0") or golpes.has("fuerte0"),"Herida")
	for clave in ["estocada1","tajo0","sentencia1"]:
		revisar(golpes.has(clave),clave)
	print("CIERRE158 ",j," ",c.player_current_health," ",c.enemy.current_health," ",golpes)
	remove_child(c)
	c.queue_free()
	await esperar(3)
	revisar(RunState.bestiario.is_empty() and not RunState.practice,"Salida")
	print("FIN158 ",cuenta," ",errores)
	get_tree().quit(int(errores>0))
