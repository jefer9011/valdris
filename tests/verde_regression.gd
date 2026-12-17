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
func run():
	RunState.current_slot=91
	ProgressionManager.load_progression(91)
	RunState.reset_run_state()
	RunState.iniciar_letania()
	for seed_id in 128:
		var m=G.generate(seed_id*371391)
		check(m.nodes.size()==44 and m.nodes[0].visual_symbol=="J" and m.nodes.back().visual_symbol=="D","forma")
		var reached={0:true}
		for i in m.nodes.size():
			var n=m.nodes[i]
			check(reached.has(i),"aislado")
			var open=false
			for j in n.connections:
				var dest=m.nodes[j]
				check(dest.column==n.column+1 and (dest.row==3 or n.row==3 or abs(dest.row-n.row)<=1),"conexión")
				reached[j]=true
				open=open or dest.row!=3
			check(open or n.column==14,"salida")
	RunState.current_map=G.generate(162)
	var ui=load("res://scenes/map/map.tscn").instantiate()
	add_child(ui)
	await get_tree().create_timer(.6).timeout
	for n in RunState.current_map.nodes:
		if n.target_enemy: check(load(n.target_enemy)!=null,"recurso")
		if n.row==3:
			RunState.player_current_sanity=n.sanity_requirement_max+1
			check(not ui._is_node_visible(n),"oculto")
			RunState.player_current_sanity-=1
			check(ui._is_node_visible(n),"abierto")
	check(not G.apply(G.choices("Z")[0]),"saldo")
	for z in ["X","P","A","Y","Z","R"]:
		check(G.apply(G.choices(z)[2 if z=="A" else 0]),z)
	check(G.gold()==6 and RunState.pacto_grano and RunState.current_deck.size()==15,"pacto")
	RunState.run_metrics.gold=40
	check(G.apply(G.choices("T")[3]) and G.gold()==0,"olvidar")
	check(RunState.save_run_to_slot(91)==OK and RunState.load_run_from_slot(91) and G.green() and RunState.current_map.nodes.size()==44,"recarga")
	ui.queue_free()
	AudioManager.stop_all()
	await get_tree().create_timer(1.5).timeout
	print("END ",errors)
	get_tree().quit(errors)
