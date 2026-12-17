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
	await get_tree().process_frame
	if get_tree().change_scene_to_file(path)!=OK:
		queue_free()
		return
	await get_tree().scene_changed
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
	var fade:=create_tween()
	fade.tween_property(curtain,"modulate:a",0.,.21).set_trans(Tween.TRANS_SINE)
	fade.tween_callback(queue_free)
