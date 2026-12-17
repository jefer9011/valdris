extends Node
var c
var failures:=0
func frames(n):
	for i in n:await get_tree().process_frame
func check(ok,text):
	if not ok:failures+=1
	print("CHECK " if ok else "FAIL ",text)
func _ready():
	if not OS.get_user_data_dir().contains("ValdrisValidation"):get_tree().quit(2);return
	run.call_deferred()
func card(id):
	for v in c.combat_ui.hand_container.get_children():
		if not v.is_leaving and v.card_data.id==id:return v
	return null
func click(id):
	var v=card(id)
	if not v:
		check(false,id)
		return
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.pressed=down
		e.button_index=MOUSE_BUTTON_LEFT
		e.double_click=true
		e.global_position=Vector2(915,310)
		v._gui_input(e)
		await frames(2)
	await frames(38)
func run():
	get_tree().current_scene=null
	RunState.current_slot=3440
	RunState.reset_run_state()
	RunState.player_current_health=34
	RunState.save_run_to_slot()
	var before=FileAccess.get_sha256(SaveManager.get_run_path(3440))
	var menu=load("res://scenes/ui/main_menu.tscn").instantiate()
	get_tree().root.add_child(menu)
	get_tree().current_scene=menu
	await frames(4)
	menu.get_node("VBoxContainer/MainButtons/Tutorial").pressed.emit()
	await frames(85)
	c=get_tree().current_scene
	c.lesson.start.pressed.emit()
	await frames(4)
	check(c.lesson!=null and c.lesson.action.text.contains("cursor"),"entrada por menú")
	var r=c.combat_ui.ritual_layout.reading
	var move:=InputEventMouseMotion.new()
	move.position=r.chips[0].get_global_rect().get_center()
	r._input(move)
	await frames(18)
	check(c.lesson.step==1,"intención con ratón")
	move.position=Vector2(10,10)
	r._input(move)
	var right:=InputEventMouseButton.new()
	right.pressed=true
	right.button_index=MOUSE_BUTTON_RIGHT
	card("bv_golpe")._gui_input(right)
	await frames(6)
	check(c.lesson.step==2,"clic derecho")
	c.inspector.close()
	await click("bv_escudo")
	check(c.energy==3 and c.lesson.step==2,"orden incorrecto sin coste")
	await click("bv_golpe")
	await click("bv_escudo")
	c.combat_ui.ritual_layout.faith.pressed.emit()
	await frames(4)
	check(c.bv.preparada,"Convicción con botón")
	await click("bv_cenizas")
	await click("bv_golpe")
	check(c.lesson.step==7,"primer turno")
	c._show_pause_menu()
	check(not c._pause_menu.find_child("SaveAndQuit",true,false).visible,"no guardar")
	c._hide_pause_menu()
	c.lesson.restart()
	await frames(100)
	c=get_tree().current_scene
	check(c.lesson.step==0 and c.energy==3,"reinicio")
	c.lesson.exit_lesson()
	await frames(20)
	check(get_tree().current_scene is MainMenu and not RunState.practice and RunState.player_current_health==34 and FileAccess.get_sha256(SaveManager.get_run_path(3440))==before,"salida y partida intacta")
	print("FIN ",failures)
	get_tree().quit(failures)
