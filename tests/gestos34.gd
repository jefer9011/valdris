extends Node
func _ready():
	if not OS.get_user_data_dir().contains("ValdrisValidation"):get_tree().quit(2);return
	run.call_deferred()
func run():
	ProgressionManager.load_progression(3495)
	for k in 3:
		RunState.run_metrics={}
		var e=preload("res://scripts/combat/testigo_destinos.gd").new()
		add_child(e)
		e.open(20)
		await get_tree().create_timer(.6).timeout
		e.choice=k
		e.replay()
		while not e.done:await get_tree().process_frame
		await get_tree().create_timer(.6).timeout
		e.queue_free()
		await get_tree().process_frame
	print("FIN 0")
	get_tree().quit()
