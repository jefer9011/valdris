extends Node
const G=preload("res://scripts/map/verde.gd")
var errors:=0
func check(ok,msg):
	if not ok:
		errors+=1
		push_error(msg)
func _ready():
	if not OS.get_user_data_dir().contains("ValdrisValidation"): get_tree().quit(2);return
	run.call_deferred()
const S=preload("res://scripts/combat/votos.gd")
func run():
	RunState.current_slot=82
	ProgressionManager.load_progression(82)
	RunState.reset_run_state()
	RunState.iniciar_letania()
	var assets=[]
	for id in 22: assets.append(S.card(id))
	for k in 4:
		S.start(k)
		check(RunState.current_deck.size()==13 and S.groups(RunState.current_deck)==[k],"inicio")
		for j in 600:
			var n=2+j%3
			var offers=S.offer(RunState.current_deck,n,j)
			randi()
			check(offers==S.offer(RunState.current_deck,n,j),"repetición")
			check(offers.size()==n and S.family(offers[0])==k and S.family(offers[1])>=0 and S.family(offers[1])!=k,"afinidad")
			for card in offers: check(offers.count(card)==1 and card.id!="bv_ofrenda" and card.art_texture!=null,"pool")
	RunState.current_enemy_path="res://resources/umbral/palido.tres"
	RunState.current_deck.assign([S.card(16),S.card(17),S.card(14),S.card(20),S.card(21),S.card(3)])
	var c=load("res://scenes/combat/combat_prototype.tscn").instantiate()
	add_child(c)
	while c.fsm.current_state!=CombatStateMachine.State.PLAYER_TURN: await get_tree().process_frame
	var v=c.bv
	c.player_current_health=2
	v.dolor=0
	await v.aplicar(c,S.card(16),false)
	check(c.player_current_health==1 and v.dolor==1 and c.player_block==4,"cilicio")
	v.herida(10)
	check(v.bonus(S.card(17),0,82,0,false)==6 and v.dolor==6,"heridas")
	await v.aplicar(c,S.card(17),false)
	check(v.dolor==0,"diezmo")
	v.ataques=0
	v.ascua=true
	await v.aplicar(c,S.card(6),false)
	check(v.fe and v.luz==1 and not v.ascua and c.player_block==7,"cera")
	await v.aplicar(c,S.card(14),false)
	check(v.bonus(S.card(15),0,82,0,false)==10,"juicio")
	await v.aplicar(c,S.card(15),false)
	check(v.luz==0 and c.player_block==10,"gracia")
	v.ataques=0
	check(v.bonus(S.card(19),0,82,5,false)==9,"pira")
	c.sanity_manager.change_sanity(24-c.sanity_manager.current_sanity)
	await v.aplicar(c,S.card(21),false)
	var copy=v.guardar()
	v.restaurar(copy)
	check(v.control() and not v.control(),"sello")
	await v.aplicar(c,S.card(20),false)
	check(c.sanity_manager.current_sanity==32,"hilo")
	for n in [0,1,24,25,49,50,75,100]:
		v.ataques=3
		check(v.bonus(S.card(21),4,n,0,false)==(4 if n>0 and n<25 else (2 if n>=25 and n<50 else 0)),"Voz "+str(n))
	v.vigilia=true
	v.salvado=14
	v.dolor=5
	v.martirio=true
	v.herejia=true
	v.serena=true
	var restored=preload("res://scripts/combat/letania.gd").new()
	restored.restaurar(v.guardar())
	check(restored.guardar()==v.guardar(),"snapshot")
	check(v.bonus(S.card(12),4,90,0,false)==9,"represalia")
	check(v.bonus(S.card(0),4,90,0,false)==5,"bronce")
	c.player_block=17
	check(v.situacion(c,S.card(7))==12 and v.bonus(S.card(7),4,90,0,false)==5,"égida")
	RunState.current_deck.assign([S.card(14),S.card(17),S.card(19),S.card(20)])
	for i in 100:
		var offer=S.offer(RunState.current_deck,4)
		check(S.family(offer[1])==-1,"cuatro familias")
	check(RunState.save_run_to_slot(82)==OK and RunState.load_run_from_slot(82) and S.groups(RunState.current_deck)==[0,1,2,3],"recarga")
	c.queue_free()
	AudioManager.stop_all()
	await get_tree().create_timer(1.6).timeout
	print("END ",errors)
	get_tree().quit(errors)
