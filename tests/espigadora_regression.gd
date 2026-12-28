extends Node
## Prueba de la Espigadora en el modo de práctica y con un perfil aislado.
const B = preload("res://scripts/combat/bestiario.gd")
var c
var fallos := 0
var lanzamientos := []
var pos_anterior := -1
var gestos := {}
var sonidos := {}
var max_gotas := 0
var max_paja := 0
var salida := OS.get_environment("LAMINAS")

func _ready():
	if not OS.get_user_data_dir().contains("ValdrisValidation"):
		get_tree().quit(2)
		return
	probar.call_deferred()

func ver(ok: bool, nombre: String):
	if not ok:
		fallos += 1
		push_error("FALLO Espigadora · " + nombre)
	else:
		print("OK ", nombre)

func _process(_dt: float):
	if not is_instance_valid(c) or not c.ring: return
	var rito = c.ring.rito
	gestos[rito.surco.palm] = true
	for p in c.ring.pool:
		if p.playing: sonidos[p.stream.resource_path.get_file().get_basename()] = true
	max_gotas = maxi(max_gotas,rito.drops.size())
	max_paja = maxi(max_paja,rito.surco.seeds.size())
	if rito.landed and rito.load_id != pos_anterior:
		pos_anterior = rito.load_id
		lanzamientos.append(pos_anterior)
		ver(rito.target.distance_to((rito.end+rito.tip)*.5)<.01,"impacto %d" % pos_anterior)

func esperar_turno(numero: int):
	for i in 1500:
		if c.is_player_turn and not c._action_in_progress and c.turn_count == numero:
			return true
		await get_tree().process_frame
	return false

func foto(nombre: String):
	if salida.is_empty() or DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	var imagen := get_viewport().get_texture().get_image()
	ver(imagen.save_png(salida.path_join(nombre+".png"))==OK,nombre)

func probar():
	B.grupo = 0
	B.rival = B.INDICE[0].find("espigadora")
	var visor = load(B.ESCENA).instantiate()
	add_child(visor)
	for i in 35: await get_tree().process_frame
	ver(visor.retrato.actor != null and visor.retrato.actor.has_method("siega") and visor.retrato.actor.clock>0.,"retrato vivo")
	await foto("Bestiario")
	visor.queue_free()
	await get_tree().process_frame
	if not B.iniciar("espigadora",0,0):
		get_tree().quit(1)
		return
	c = load(B.COMBATE).instantiate()
	add_child(c)
	for i in 4:
		if not await esperar_turno(i+1):
			push_error("Tiempo agotado en turno %d" % (i+1))
			get_tree().quit(1)
			return
		await get_tree().create_timer(.55).timeout
		var ring = c.ring
		ver(c.enemy.active_intention().name==["Primer surco","Recoger","Siega inversa","Espigar"][i],"intención %d" % i)
		ver(c.player_current_health==[50,38,30,18][i],"vida tras turno %d" % i)
		if i==0:
			ver(ring.pick(ring.feet()-Vector2(0,408))==c.enemy,"selección de la criba")
			ver(ring.pick(ring.panel(0).get_center())==c.enemy,"selección del aviso")
			ver(ring.bank.size()==10 and not ring.bank.values().has(null),"diez sonidos cargados")
			ring.encounter_load({"grain":1})
			ver(ring.rito.load_id==-1,"compatibilidad con guardado anterior")
			await foto("Combate")
		if i==1:
			c.save_combat_state()
			var guardado:Dictionary=RunState.combat_state.rival_verde.duplicate()
			ver(guardado=={"grain":3,"hali":0},"guardar la carga y la siega pendiente")
			ring.encounter_load({})
			ring.encounter_load(guardado)
			ver(ring.encounter_save()==guardado,"restaurar el ciclo")
			await ring.hurt(c.enemy,true)
			ver(not ring.fallen and ring.clip=="","recuperación tras herida")
		if i<3:
			c._on_end_turn_pressed()
			await get_tree().create_timer(.4).timeout
	ver(lanzamientos==[0,1,2],"manos, cabeza y pierna")
	for efecto in ["succion","arrastre","quiebre","mordida"]:
		ver(sonidos.has(efecto),"foley " + efecto)
	ver(gestos.size()==6,"seis gestos de la mano")
	ver(max_gotas>0 and max_paja>0,"gotas y paja")
	# Comprobar la caída sin alterar el estado de una expedición.
	var figura = EnemyVisual.new()
	figura.current_health=0
	await c.ring.hurt(figura,true)
	ver(c.ring.fallen and c.ring.stage_now==8.,"caída")
	figura.free()
	c.queue_free()
	await get_tree().process_frame
	AudioManager.stop_all()
	# El mezclador trabaja en tiempo real incluso con --fixed-fps.
	for i in 30:
		OS.delay_msec(10)
		await get_tree().process_frame
	print("FIN ESPIGADORA · fallos ",fallos)
	get_tree().quit(int(fallos>0))
