extends CanvasLayer
# El velo vive fuera de la escena saliente, incluso cuando current_scene es null.
static func cross(tree:SceneTree,path:String):
	if not RunState.letania:
		tree.change_scene_to_file(path)
		return
	var veil=load("res://scripts/ui/ritual/umbral.gd").new()
	veil.layer=180
	RunState.add_child(veil)
	veil.travel(path)

func travel(path:String):
	var curtain:=ColorRect.new()
	curtain.color=Color.BLACK
	add_child(curtain)
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tree := get_tree()
	await tree.process_frame
	if DisplayServer.get_name() == "headless":
		if tree.change_scene_to_file(path) != OK:
			queue_free()
			return
	else:
		# Mantener el velo en el árbol y repartir la construcción, la salida
		# de la escena anterior y los _ready entre fotogramas distintos.
		var destination: PackedScene
		if not ResourceLoader.has_cached(path) and ResourceLoader.load_threaded_request(path, "PackedScene") == OK:
			while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				await tree.process_frame
			if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED:
				destination = ResourceLoader.load_threaded_get(path)
		if not destination:
			destination = load(path) as PackedScene
		var next := destination.instantiate() if destination else null
		if not next:
			push_error("No se pudo preparar " + path)
			queue_free()
			return
		await tree.process_frame
		if tree.current_scene:
			tree.unload_current_scene()
			await tree.process_frame
		if path == "res://scenes/combat/combat_prototype.tscn":
			next.set_meta(&"entrada_escalonada", true)
			# Evitar el primer recorrido visible de los controles provisionales.
			# Ocultarlos antes de que los hijos reciban _enter_tree y _ready.
			if RunState.current_enemy_path == "res://glass/portadora.tres":
				next.hide()
				next.get_node("UILayer").hide()
				next.get_node("DistortedUILayer").hide()
			var viewport := tree.root
			if viewport.msaa_2d == Viewport.MSAA_DISABLED:
				viewport.msaa_2d = Viewport.MSAA_4X
				next.tree_exiting.connect(func(): viewport.msaa_2d = Viewport.MSAA_DISABLED, CONNECT_ONE_SHOT)
				await tree.process_frame
		elif path == "res://scenes/map/map.tscn":
			next.set_meta(&"preparar_salas", true)
		tree.change_scene_to_node(next)
	await tree.scene_changed
	if DisplayServer.get_name()!="headless":
		while tree.current_scene and tree.current_scene.has_meta(&"preparar_salas"):
			await tree.process_frame
		while tree.current_scene and tree.current_scene.has_meta(&"entrada_escalonada"):
			await tree.process_frame
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
	var fade:=create_tween()
	fade.tween_property(curtain,"modulate:a",0.,.21).set_trans(Tween.TRANS_SINE)
	fade.tween_callback(queue_free)
