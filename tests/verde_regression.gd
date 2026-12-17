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
		check(m.nodes.size()==49 and m.nodes[2].column==0 and m.nodes[3].column==1 and m.nodes.back().visual_symbol=="D","forma")
		var reached={0:true,1:true,2:true}
		var marks:=[]
		for k in 3:marks.append(G.mark(m.nodes[k].visual_symbol))
		check(marks.count("B")==2 and marks.count("?")==1,"tres entradas")
		check(m.nodes.filter(func(n):return n.visual_symbol=="Q").size()==2,"arcas")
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
		if n.row==3 and n.visual_symbol=="A":
			check(n.column in [5,8,9] and ui._is_node_visible(n),"desvío del bronce")
		elif n.row==3:
			RunState.player_current_sanity=n.sanity_requirement_max+1
			check(not ui._is_node_visible(n),"oculto")
			RunState.player_current_sanity-=1
			check(ui._is_node_visible(n),"abierto")
	check(G.apply(G.choices("Q")[0]) and G.gold()==24,"tesoro")
	RunState.run_metrics.gold=0
	check(not G.apply(G.choices("Z")[0]),"saldo")
	for z in ["X","P","A","Y","Z","R"]:
		check(G.apply(G.choices(z)[2 if z=="A" else 0]),z)
	check(G.gold()==6 and RunState.pacto_grano and RunState.current_deck.size()==15,"pacto")
	RunState.run_metrics.gold=40
	check(G.apply(G.choices("T")[3]) and G.gold()==0,"olvidar")
	check(RunState.save_run_to_slot(91)==OK and RunState.load_run_from_slot(91) and G.green() and RunState.current_map.nodes.size()==49,"recarga")
	ui.queue_free()
	AudioManager.stop_all()
	await get_tree().create_timer(1.5).timeout
	print("END ",errors)
	get_tree().quit(errors)
