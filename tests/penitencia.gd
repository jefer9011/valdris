extends Node
const B=preload("res://scripts/combat/bestiario.gd")
const G=preload("res://scripts/map/verde.gd")
var dir:=OS.get_environment("VIDEO")
var c
var n:=0
var activo:=false
var fallos:=0
func _ready():
	if not OS.get_user_data_dir().contains("ValdrisValidation"):get_tree().quit(2);return
	run.call_deferred()
func ver(ok:bool,caso:String):
	if not ok:
		fallos+=1
		push_error("FALLO166 "+caso)
func _process(_dt):
	if not activo:return
	if not dir.is_empty() and n%2==0:
		RenderingServer.force_draw(false)
		get_viewport().get_texture().get_image().save_jpg(dir.path_join("%05d.jpg"%[n/2]),.92)
	n+=1
func pausa(k:int):
	for i in k:await get_tree().process_frame
func ruta():
	var vistos:={}
	for semilla in 64:
		RunState.run_metrics.green_seed=semilla
		RunState.current_map=G.generate(semilla)
		var caminos:={}
		for i in RunState.current_map.nodes.size():
			var nodo=RunState.current_map.nodes[i]
			if nodo.visual_symbol=="K" and nodo.column==8:caminos[i]=i
			if not caminos.has(i):continue
			if nodo.visual_symbol=="K" and nodo.column>8:
				var previo=RunState.current_map.nodes[caminos[i]]
				ver(G.rival_for(nodo)==nodo.target_enemy,"Sin visitar")
				previo.is_visited=true
				var elegido:=G.rival_for(nodo)
				ver(elegido in G.PENITENTES and elegido==G.rival_for(nodo),"Relevo estable")
				vistos[elegido]=true
				nodo.target_enemy=elegido
				nodo.is_visited=true
				previo.is_visited=false
				ver(G.rival_for(nodo)==elegido,"Visitado")
				break
			for j in nodo.connections:caminos[j]=caminos[i]
		if vistos.size()==2:break
	ver(vistos.size()==2,"Ambos accesibles")
	print("RUTA166 ",vistos)
func carta(nombre:String):
	for x in c.combat_ui.hand_container.get_children():
		if x is CardVisual and x.card_data.id=="bv_"+nombre and not x.is_leaving:
			await c.play_card(x,c.enemy if nombre=="golpe" else c.player_visual)
			await pausa(8)
			return
	ver(false,"Carta "+nombre)
func run():
	ruta()
	var casos:=OS.get_environment("CASOS")
	if casos.is_empty():casos="golpea,llora,golpea_respuesta,llora_respuesta"
	for id in casos.split(",",false):
		var llave:=id.trim_suffix("_respuesta")
		var responder:=id.ends_with("_respuesta")
		ver(B.iniciar(llave,0,0),"Iniciar")
		RunState.current_deck.clear()
		for i in 5:RunState.current_deck.append(load("res://resources/letania/"+("golpe" if llave=="llora" else "escudo")+".tres"))
		c=load(B.COMBATE).instantiate()
		add_child(c)
		for i in 720:
			await pausa(1)
			if c.is_player_turn:break
		await pausa(28)
		ver(c.ring!=null and c.coro52==null and c.active_minions.is_empty(),"Independiente")
		ver(c.ring.pick(c.ring.feet()-Vector2(0,170))==c.enemy,"Selección")
		for fase in 3:
			activo=true
			await pausa(20)
			var hp:int=c.player_current_health
			var inicial:Dictionary=c.ring.intent(c.enemy)
			if fase==2 and responder:
				if llave=="llora":
					await carta("golpe")
					ver(c.ring.intent(c.enemy).value==21,"Aún lleno")
					await carta("golpe")
				else:await carta("escudo")
			var m:Dictionary=c.ring.intent(c.enemy)
			var valor:int=([12,7,8 if responder else 23] if llave=="golpea" else [10,6,5 if responder else 21])[fase]
			ver(m.value==valor,"Intención "+str(m))
			var dano:int=0 if fase==1 else maxi(0,c.enemy.get_intent_value(m)-c.player_block)
			print("GESTO166 ",id," ",n," ",inicial.name," -> ",m.name," ",m.value," bloqueo ",c.player_block)
			var turno:int=c.turn_count
			c._on_end_turn_pressed()
			for j in 810:
				await pausa(1)
				if c.turn_count>turno and c.is_player_turn:break
			ver(c.is_player_turn and c.turn_count>turno,"Turno")
			ver(hp-c.player_current_health==dano,"Daño "+str(hp-c.player_current_health)+" previsto "+str(dano))
			await pausa(12)
			activo=false
		ver(c.ring.intent(c.enemy).value in [10,12],"Reinicio")
		print("CIERRE166 ",id," ",n," ",c.player_current_health)
		remove_child(c)
		c.queue_free()
		await pausa(6)
	print("FIN166 ",fallos)
	get_tree().quit(int(fallos>0))
