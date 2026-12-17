extends Node
const Scene = preload("res://scripts/combat/testigo_destinos.gd")
var errors := 0
func check(ok: bool, label: String):
	if not ok:
		errors += 1
		push_error("CHECK FAILED "+label)
	else: print("OK ",label)
func _ready():
	if not OS.get_user_data_dir().contains("ValdrisValidation"):
		get_tree().quit(2)
		return
	run.call_deferred()
func run():
	RunState.current_slot = 97
	ProgressionManager.load_progression(97)
	ProgressionManager.reset_all_progression()
	Engine.time_scale = 10
	for k in 3:
		RunState.reset_run_state()
		var e = Scene.new()
		add_child(e)
		e.open(24 if k==2 else 25)
		check(e.actions.get_child_count() == (3 if k==2 else 2),"umbral "+str(k))
		if k != 2:
			e.choose(2)
			check(e.choice == -1,"lengua bloqueada")
		e.actions.get_child(k).pressed.emit()
		e.choose((k+1)%3)
		check(e.choice == k,"elección única")
		while not e.done: await get_tree().process_frame
		check(e.previous_frame == (79 if k==2 else 59),"último fotograma")
		e.replay()
		check(not e.done and e.elapsed == 0,"repetir")
		while not e.done: await get_tree().process_frame
		check(RunState.run_metrics.events.filter(func(event): return event.kind == "witness_fate").size()==1,"una entrada")
		e.finish()
		await e.continued
		e.queue_free()
		ProgressionManager.load_progression(96)
		check(ProgressionManager.witness_memory.is_empty(),"aislamiento")
		ProgressionManager.load_progression(97)
		check(ProgressionManager.witness_memory.last == k,"lectura del disco")
		var saved_id: String = RunState.run_metrics.witness_id
		check(RunState.save_run_to_slot(97) == OK,"guardar ruta")
		RunState.run_metrics = {}
		check(RunState.load_run_from_slot(97) and RunState.run_metrics.witness_resolved == saved_id,"recuperar ruta")
		var retry = Scene.new()
		add_child(retry)
		retry.open(25)
		check(retry.choice==k,"recupera la elección del encuentro")
		retry.queue_free()
		await get_tree().process_frame
	check(ProgressionManager.witness_memory.seen==7,"tres destinos")
	ProgressionManager.reset_all_progression()
	check(ProgressionManager.witness_memory.is_empty(),"borrado de progreso")
	Engine.time_scale = 1
	AudioManager.stop_all()
	for player in AudioManager.get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream = null
	await get_tree().create_timer(0.6).timeout
	print("DESTINOS fallos ",errors)
	get_tree().quit(errors)

