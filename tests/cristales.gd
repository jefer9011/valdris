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
var cantidad:=4
var salud:=58
var previo:=0
var recibido:=0
var registro:=0
var simultaneas:=0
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
	if c.enemy.current_health!=salud:
		salud=c.enemy.current_health
		registro+=1
		print("VIDRIO ",j," ",salud," ",b.shards())
	if c.is_player_turn and b.shards()!=clampi(registro,0,4) and c.turn_count==1 and b.actions_taken==0:
		push_error("FALLO158 rotura fuera del impacto")
	if b.shards()==4 and b.fired==0 and b.clock-b.fracture_times[3]>.41:
		if b.perch(0).distance_to(b.perch(1))>68. and b.perch(1).distance_to(b.perch(2))>68. and b.perch(2).distance_to(b.perch(3))>68.:
			simultaneas+=1
	if b.projectile>=0. and b.handed not in golpes:
		revisar(b.fired==golpes.size()+1 and b.handed==golpes.size(),"Una salida por cristal")
		golpes.append(b.handed)
	if b.actions_taken>0:
		var actual:int=c.player_current_health+c.player_block
		if actual<previo:recibido+=previo-actual
		previo=actual
	if not pelicula.is_empty():
		RenderingServer.force_draw(false)
		var im:=get_viewport().get_texture().get_image()
		if im.save_jpg(pelicula.path_join("%05d.jpg"%j),.96)!=OK:get_tree().quit(4)
	j+=1

func esperar(n:int):
	for i in n:await get_tree().process_frame

func jugar(nombre:String):
	for carta in c.combat_ui.hand_container.get_children():
		if carta is CardVisual and carta.card_data.id=="bv_"+nombre and not carta.is_leaving:
			var prev:int=c.cards_played_this_turn
			await c.play_card(carta,c.enemy if nombre in ["golpe","quiebre"] else c.player_visual)
			revisar(c.cards_played_this_turn==prev+1,"Carta "+nombre)
			return
	revisar(false,"Falta "+nombre)

func probar():
	if not OS.get_environment("N163").is_empty():cantidad=int(OS.get_environment("N163"))
	seed(158)
	revisar(B.iniciar("portadora",0,0),"Inicio")
	RunState.current_deck.clear()
	for x in ["quiebre","quiebre","quiebre","quiebre","quiebre"]:
		RunState.current_deck.append(load("res://resources/letania/"+x+".tres"))
	c=load(B.COMBATE).instantiate()
	add_child(c)
	for t in 720:
		if c.fsm.current_state==CombatStateMachine.State.PLAYER_TURN:break
		await esperar(1)
	await esperar(38)
	revisar(c.is_player_turn and c.enemy.current_health==58 and c.player_current_health==50,"PV")
	c.bv.preparada=cantidad==4
	inicio=true
	await esperar(24)
	for i in cantidad:
		await jugar("quiebre")
		await esperar(21)
		revisar(c.ring.shards()==i+1,"Carga "+str(i))
	var estado:Dictionary=c.ring.encounter_save()
	c.ring.encounter_load({})
	c.ring.encounter_load(estado)
	revisar(c.ring.shards()==cantidad,"Carga restaurada")
	var intencion:Dictionary=c.ring.intent(c.enemy)
	revisar(intencion.hits==cantidad and intencion.value==3,"Previsión")
	var lectura:Dictionary=c.ring.reading(c.enemy,intencion)
	revisar(lectura.value==("0" if cantidad==0 else "3 × %d"%cantidad),"Lectura")
	previo=c.player_current_health+c.player_block
	await esperar(30)
	await c._on_end_turn_pressed()
	for k in 1300:
		if c.is_player_turn and c.turn_count==2:break
		await esperar(1)
	await esperar(26)
	inicio=false
	revisar(c.turn_count==2 and c.ring.broken==cantidad and c.ring.shards()==0,"Cierre")
	print("CRISTAL163 ",cantidad," disparos ",golpes," daño ",recibido," espera ",simultaneas)
	revisar(golpes==range(cantidad) and recibido==cantidad*3,"Daño total y orden")
	if cantidad==4:revisar(simultaneas>60,"Cuatro cristales distinguibles")
	var siguiente:Dictionary=c.ring.intent(c.enemy)
	revisar(siguiente.value==(15 if cantidad>0 else 12) and siguiente.has("sweep")==(cantidad>=2),"Cristal molido y Ausentes")
	print("CIERRE158 ",j," ",c.player_current_health," ",c.enemy.current_health)
	remove_child(c)
	c.queue_free()
	await esperar(3)
	revisar(RunState.bestiario.is_empty() and not RunState.practice,"Salida")
	print("FIN163 ",cuenta," ",errores)
	get_tree().quit(int(errores>0))
