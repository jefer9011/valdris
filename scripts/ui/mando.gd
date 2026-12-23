extends CanvasLayer
## Botones por posición lógica SDL. Las escenas conservan sus propias reglas.
const ACCEPT=JOY_BUTTON_A
const BACK=JOY_BUTTON_B
const INSPECT=JOY_BUTTON_X
const PREPARE=JOY_BUTTON_Y
var scene
var mode:String
var hint:=RichTextLabel.new()
var last_hint:=""
var badges:Dictionary={}
var shown_pad:=-2
func badge(button:Button,code:String,ink:Color):
	if not button:return
	if not badges.has(button):
		var tag:=Label.new()
		tag.mouse_filter=Control.MOUSE_FILTER_IGNORE
		tag.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		tag.add_theme_font_size_override("font_size",17)
		tag.z_index=3
		button.add_child(tag)
		tag.set_anchors_preset(Control.PRESET_CENTER_TOP)
		tag.grow_horizontal=Control.GROW_DIRECTION_BOTH
		tag.position=Vector2(button.size.x*.5-22,-23)
		tag.custom_minimum_size.x=44
		badges[button]=tag
	var label:Label=badges[button]
	label.text=code
	label.add_theme_color_override("font_color",ink)
	label.add_theme_stylebox_override("normal",RitualDesign.reading_panel(ink,3))
	label.visible=pad>=0

func sync_badges():
	if mode!="combat" or not scene.is_node_ready() or not scene.combat_ui.ritual_layout:return
	if shown_pad==pad:return
	shown_pad=pad
	badge(scene.combat_ui.turn_button,names[6],Color("ffbd79"))
	badge(scene.combat_ui.ritual_layout.faith,names[3],Color("7ff2cb") if names[3]=="△" else Color("8ddaff") if names[6]=="ZR" else Color("ffe084"))
	if RunState.letania:scene._refresh_letania()
var pad:=-1
var pointer_at_switch:=Vector2.ZERO
# Conservar solo la preferencia de entrada. _clear cancela objetivos y ayudas.
var resume_pad := -1
var resume_guid := ""
var focus_lost := false
var waiting_pad := false
const MOUSE_SWITCH_DISTANCE := 16.0
var held:=[0,0]
var trigger_down:=false
var card:CardVisual
var index:=0
var aim:Array=[]
var target:=0
var info:Control
var reading
var names:=["A","B","X","Y","LB","RB","RT"]

static func attach(owner_node:Node,screen:String):
	var layer=load("res://scripts/ui/mando.gd").new()
	layer.name="Mando"
	layer.scene=owner_node
	layer.mode=screen
	owner_node.add_child(layer)

func _ready():
	layer=115
	for pair in [["ui_accept",ACCEPT],["ui_cancel",BACK]]:
		var ev:=InputEventJoypadButton.new()
		ev.device=-1
		ev.button_index=pair[1]
		if not InputMap.action_has_event(pair[0],ev):InputMap.action_add_event(pair[0],ev)
	Input.joy_connection_changed.connect(_connection)
	hint.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	hint.bbcode_enabled=true
	hint.fit_content=true
	hint.scroll_active=false
	hint.autowrap_mode=TextServer.AUTOWRAP_OFF
	hint.add_theme_font_size_override("normal_font_size",19)
	hint.add_theme_color_override("default_color",Color("ffe5b2"))
	hint.add_theme_stylebox_override("normal",RitualDesign.reading_panel(RitualDesign.GOLD,7))
	add_child(hint)
	hint.hide()
	if mode=="combat" and not RunState.bestiario.is_empty():
		var anterior:int=RunState.bestiario.get("mando",-1)
		if anterior in Input.get_connected_joypads():use_device(anterior)

func _connection(device:int,connected:bool):
	if not connected:
		if device == pad or device == resume_pad:
			waiting_pad = true
			if pad >= 0: _suspend_pad()
			elif mode=="bestiario": scene.guia_mando(false,names)
		return
	if not waiting_pad or resume_pad < 0: return
	if not resume_guid.is_empty():
		if Input.get_joy_guid(device) != resume_guid: return
	elif device != resume_pad: return
	resume_pad = device
	waiting_pad = false
	_resume_input()

func _suspend_pad():
	resume_pad = pad
	_reset()

func _resume_input():
	if focus_lost or waiting_pad or resume_pad < 0: return
	use_device(resume_pad)
	if pad in Input.get_connected_joypads():
		trigger_down=Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_RIGHT)>.35

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		focus_lost = true
		if pad >= 0: _suspend_pad()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		focus_lost = false
		_resume_input()

func _reset():
	pad=-1
	if mode=="bestiario" and (not focus_lost or waiting_pad):scene.guia_mando(false,names)
	held=[0,0]
	trigger_down=false
	hint.hide()
	if mode=="combat" and is_instance_valid(scene):
		_clear()

func _clear():
	if not aim.is_empty():
		scene.targeting_line.stop_targeting()
		scene._preview_card=null
		if is_instance_valid(card):
			card.set_targeting_active(false)
			card.set_combat_preview(scene.get_card_damage_context(card.card_data))
		aim.clear()
	if is_instance_valid(card) and not card.is_leaving:card._on_mouse_exited()
	card=null
	if is_instance_valid(info):
		if info is StatusIconUI:info._on_mouse_exited()
		elif info.has_focus():info.release_focus()
	info=null
	scene._clear_tooltips()

func _cards()->Array:
	return scene.combat_ui.hand_container.get_children().filter(func(x):return x is CardVisual and x.visible and not x.is_leaving and not x.is_locked and x.card_data)

func _pick(delta:=0):
	var list:=_cards()
	if list.size()==1 and card==list[0] and card.is_hovered and aim.is_empty() and not is_instance_valid(info):return
	_clear()
	if list.is_empty():return
	index=posmod(clampi(index,0,list.size()-1)+delta,list.size())
	card=list[index]
	card._on_mouse_entered()

func _browse(delta:int):
	var items:Array=[]
	if reading:
		items.append_array(reading.chips)
	for node in scene.find_children("*","Control",true,false):
		if node is StatusIconUI:items.append(node)
	if reading:items.append_array(reading.subjects.keys())
	items=items.filter(func(n):return is_instance_valid(n) and n.is_visible_in_tree())
	if items.is_empty():return
	var i:=items.find(info) if is_instance_valid(info) else -1
	_clear()
	info=items[posmod(i+delta if i>=0 else (0 if delta>0 else -1),items.size())]
	if info is StatusIconUI:info._on_mouse_entered()
	else:info.grab_focus()

func _point(delta:int):
	target=posmod(target+delta,aim.size())
	var line=scene.targeting_line
	line.target_pos=line.anchors[aim[target]]
	line._check_for_targets(line.target_pos)
	line.update_curve()

func _confirm():
	if not is_instance_valid(card):
		_pick()
		return
	if aim.is_empty():
		if not card.is_playable or card.is_madness_blocked:
			card.shake()
			return
		var data=card.card_data
		if data.is_aoe or data.targeting_mode==CardData.TargetingMode.ALL_ENEMIES:
			var area:=card
			_clear()
			scene.play_card(area)
			return
		scene._clear_tooltips()
		scene._on_card_targeting_started(card)
		var line=scene.targeting_line
		if not line.is_active:return
		aim=line.anchors.keys().filter(scene._get_target_validator(data))
		if aim.is_empty():
			line.stop_targeting()
			scene._preview_card=null
			card.set_targeting_active(false)
			_pick()
			return
		aim.sort_custom(func(a,b):return line.anchors[a].x<line.anchors[b].x)
		target=0
		_point(0)
		return
	var choice=aim[target]
	var played:=card
	if scene.targeting_line.current_target!=choice or not scene._get_target_validator(played.card_data).call(choice):
		_pick()
		return
	_clear()
	scene.play_card(played,choice)

func _free()->bool:
	return scene._help_available() and not is_instance_valid(scene.epilogue) and not scene.combat_ui.log_panel.visible

func _turn()->bool:
	return scene.is_player_turn and not scene._action_in_progress and not scene._eye_action_pending

func _process(_dt):
	if mode=="combat" and is_instance_valid(scene._rescue_summary_node) and scene._rescue_summary_node.visible:
		hint.hide()
		return
	sync_badges()
	if mode=="map" and scene.is_node_ready() and is_instance_valid(scene.shell):
		scene.shell.keyboard_hint.visible=pad<0
	if pad<0:return
	var view:=get_viewport().get_visible_rect().size
	var text:=""
	var y:=view.y-45
	if mode=="map" and _map_free():
		y=view.y-73
		text="%s / %s  Rutas     %s  Entrar     %s  Menú"%[names[4],names[5],names[0],names[1]]
	elif mode=="title":
		text="%s  Elegir     %s / %s  Portada"%[names[0],names[4],names[5]] if scene.main_container.visible else "%s  Elegir     %s  Volver"%[names[0],names[1]]
	elif mode=="combat" and scene.is_node_ready() and is_instance_valid(scene.targeting_line):
		if scene.lesson and (scene.lesson.finished or scene.lesson.welcome):
			hint.hide()
			return
		y=68
		if (not scene._help_available() and aim.is_empty()) or not _turn():
			if not aim.is_empty() or is_instance_valid(info) or is_instance_valid(card):_clear()
		if scene.combat_ui.detail_overlay.visible:
			scene.combat_ui.detail_overlay.get_node("CloseLabel").text="← →   Revisar cartas      %s  Arte / Carta      %s  Cerrar"%[names[0],names[1]]
		elif scene.results_ui.visible:
			text="%s  Elegir     %s  Inspeccionar"%[names[0],names[2]]
		elif _free() or not aim.is_empty():
			if not aim.is_empty():
				text="← →   Objetivo     %s  Confirmar     %s  Cancelar"%[names[0],names[1]]
			elif _turn():
				if not is_instance_valid(card) and not is_instance_valid(info) and scene.combat_ui.hand_container.get_child_count()>0 and (not scene.lesson or scene.lesson.step>=8):_pick()
				if is_instance_valid(info):
					y=119
					text="%s / %s   Consultar     %s  Mano"%[names[4],names[5],names[1]]
				else:
					text="%s  Jugar     %s  Inspeccionar     %s / %s  Ayuda     %s  Fin de turno"%[names[0],names[2],names[4],names[5],names[6]]
					if RunState.letania:text+="     "+names[3]+"  Convicción"
	hint.visible=not text.is_empty()
	if hint.visible:
		if last_hint!=text:
			last_hint=text
			var parts:=text.split(" ")
			var colors:=["89caff","ff9288","ffacd5","7ff2cb","ffe1a0","ffe1a0","ffbd79"]
			if names[6]=="ZR":colors=["ffdb72","ff9288","79e6b1","8ddaff","ffe1a0","ffe1a0","ffbd79"]
			for i in parts.size():
				var token:=names.find(parts[i])
				if token>=0:parts[i]="[color=#"+colors[token]+"]"+parts[i]+"[/color]"
			hint.text=" ".join(parts)
			hint.reset_size()
		var x:=roundf((view.x-hint.size.x)*.5)
		if mode=="map":x+=165
		if mode=="combat" and is_instance_valid(info):
			x=26. if info.get_global_rect().get_center().x>view.x*.5 else view.x-hint.size.x-26.
		hint.position=Vector2(x,y)

func _input(e:InputEvent):
	if focus_lost:
		# Impedir que la navegación nativa mueva el foco a espaldas del mando.
		if e is InputEventJoypadButton or e is InputEventJoypadMotion:
			get_viewport().set_input_as_handled()
		return
	if mode=="combat" and is_instance_valid(scene._rescue_summary_node) and scene._rescue_summary_node.visible:
		return
	if e is InputEventMouseButton or e is InputEventMouseMotion or e is InputEventKey:
		if e is InputEventMouseMotion:
			if e.relative.is_zero_approx() or e.position.distance_to(pointer_at_switch) < MOUSE_SWITCH_DISTANCE: return
		if e is InputEventMouseButton and not e.pressed: return
		if e is InputEventKey and (not e.pressed or e.echo):return
		resume_pad = -1
		waiting_pad = false
		if pad>=0:_reset()
		return
	if not scene.is_node_ready():return
	var key:=-1
	if e is InputEventJoypadMotion:
		if e.axis==JOY_AXIS_TRIGGER_RIGHT:
			if e.axis_value<.35:trigger_down=false
			if e.axis_value<.8 or trigger_down:return
			trigger_down=true
			key=100
		elif e.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:
			if absf(e.axis_value)<.32:held[e.axis]=0
			# Al cruzar una diagonal, mantener la columna hasta soltar el primer eje.
			var diagonal:bool=mode=="bestiario" and held[1-e.axis]!=0
			if absf(e.axis_value)<.58 or held[e.axis]!=0 or diagonal:
				if mode=="bestiario" or (mode=="title" and scene.main_container.visible) or _pausa_ensayo():
					get_viewport().set_input_as_handled()
				if mode=="combat" and pad>=0 and is_instance_valid(scene.targeting_line) and (_free() or not aim.is_empty()):get_viewport().set_input_as_handled()
				return
			held[e.axis]=1
			key=(JOY_BUTTON_DPAD_LEFT if e.axis_value<0 else JOY_BUTTON_DPAD_RIGHT) if e.axis==0 else (JOY_BUTTON_DPAD_UP if e.axis_value<0 else JOY_BUTTON_DPAD_DOWN)
		else:return
	elif e is InputEventJoypadButton and e.pressed:key=e.button_index
	else:return
	if pad!=e.device:use_device(e.device)
	var focus:=get_viewport().gui_get_focus_owner()
	if mode=="bestiario":
		get_viewport().set_input_as_handled()
		scene.accion_mando(key)
		return
	if mode=="map":
		var dev = scene.get_node_or_null("DebugMenu")
		if dev and dev.panel.visible:
			if key in [BACK, JOY_BUTTON_LEFT_STICK]:
				dev.toggle_btn.pressed.emit()
				get_viewport().set_input_as_handled()
			return
		if not _map_free():return
		if key == JOY_BUTTON_LEFT_STICK and dev:
			dev.toggle_btn.pressed.emit()
			get_viewport().set_input_as_handled()
			return
		if key in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER,JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]:
			var routes:Array=scene._node_visuals.filter(func(n):return n.is_visible_in_tree() and n.node_data.is_available and not n.node_data.is_visited)
			if routes.is_empty():return
			var i:=routes.find_custom(func(n):return n.button.has_focus())
			if i<0:i=routes.find_custom(func(n):return n.node_data==scene._focused_node)
			var route=routes[posmod(i+(1 if key in [JOY_BUTTON_RIGHT_SHOULDER,JOY_BUTTON_DPAD_RIGHT] else -1),routes.size())]
			route.button.grab_focus()
			scene._inspect_node(route.node_data)
			scene._scroll_to_node(route.node_data,true)
		elif key==ACCEPT and focus and focus.get_parent() in scene._node_visuals:
			scene._on_node_selected(focus.get_parent().node_data)
		elif key==JOY_BUTTON_START:scene.shell.open_menu()
		else:return
	elif mode=="title":
		if scene.main_container.visible and key in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
			var cover=scene.get_node("Portada")
			cover.choose(posmod(cover.variant+(1 if key==JOY_BUTTON_RIGHT_SHOULDER else -1),3))
		elif scene.main_container.visible and key in [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN]:
			var inicio:Array=scene.main_container.get_children().filter(func(b):return b is Button and b.is_visible_in_tree() and not b.disabled)
			var pos:int=inicio.find(focus)
			if not inicio.is_empty():inicio[0 if pos<0 else posmod(pos+(1 if key==JOY_BUTTON_DPAD_DOWN else -1),inicio.size())].grab_focus()
		elif scene.slot_container.visible and key==BACK:scene._on_back_pressed()
		elif not focus or not focus.is_visible_in_tree():
			(scene.main_container.get_node("EnterButton") if scene.main_container.visible else scene.slot_container.get_node("Slot0/SelectButton")).grab_focus()
			if key==ACCEPT:return
		else:return
	elif mode=="combat":
		if not is_instance_valid(scene.targeting_line):return
		if _pausa_ensayo():
			get_viewport().set_input_as_handled()
			var menu=scene._pause_menu
			if menu.get_meta("action_taken",false):return
			var resume=menu.find_child("Resume",true,false)
			var salir=menu.find_child("QuitWithoutSaving",true,false)
			if key in [BACK,JOY_BUTTON_START]:scene._hide_pause_menu()
			elif key in [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN]:
				(salir if focus==resume else resume).grab_focus()
			elif key==ACCEPT and focus in [resume,salir]:focus.pressed.emit()
			return
		if scene.lesson and scene.lesson.welcome and scene.lesson.panel.visible:
			if key==ACCEPT:
				scene.lesson.begin()
				get_viewport().set_input_as_handled()
			return
		if scene.lesson and scene.lesson.finished:
			if key==BACK:
				scene.lesson.exit_lesson()
				get_viewport().set_input_as_handled()
			elif not focus:scene.lesson.leave.grab_focus()
			return
		if scene.results_ui.visible and not scene.combat_ui.detail_overlay.visible and not scene.results_ui.selected_card:
			var result=scene.results_ui
			var choices:Array=result.cards_container.get_children().filter(func(n):return n is CardVisual and n.is_visible_in_tree() and not n.is_queued_for_deletion())
			if not choices.is_empty() and result.skip_btn.is_visible_in_tree():
				var pos:int=choices.find(focus)
				if key in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]:
					choices[posmod(maxi(0,pos)+(1 if key==JOY_BUTTON_DPAD_RIGHT else -1),choices.size())].grab_focus()
				elif key==JOY_BUTTON_DPAD_DOWN:result.skip_btn.grab_focus()
				elif key==JOY_BUTTON_DPAD_UP:choices[maxi(0,pos)].grab_focus()
				elif key==ACCEPT and pos>=0:result._select_card(focus)
				elif key==INSPECT and pos>=0:scene._show_card_detail(focus)
				else:return
				get_viewport().set_input_as_handled()
				return
		if scene.targeting_line.is_active and aim.is_empty():return
		if scene.combat_ui.detail_overlay.visible:
			if key in [INSPECT,BACK]:scene._hide_card_detail()
			elif key==ACCEPT:scene.inspector.toggle_art()
			else:return
		elif scene.deck_viewer.visible and key in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
			var tabs=["MAZO","DESCARTE","AGOTADAS"]
			var offset:=1 if key==JOY_BUTTON_RIGHT_SHOULDER else -1
			scene.deck_viewer._on_tab_pressed(tabs[posmod(tabs.find(scene.deck_viewer.current_tab)+offset,3)])
		elif scene.combat_ui.log_panel.visible and key==BACK:scene._on_toggle_log_pressed()
		elif not _free() and aim.is_empty():
			if key==INSPECT and focus is CardVisual and (scene.deck_viewer.visible or (scene.results_ui.visible)):
				scene._show_card_detail(focus)
			else:return
		else:
			reading=scene.combat_ui.ritual_layout.reading
			if reading:reading.cursor=Vector2(-1,-1)
			if key==JOY_BUTTON_START or (key==BACK and aim.is_empty() and not is_instance_valid(info)):
				_clear()
				scene._show_pause_menu()
			elif not _turn():return
			elif key==BACK:_pick()
			elif key==ACCEPT and not is_instance_valid(info):_confirm()
			elif key in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN]:
				var delta:=1 if key in [JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_DOWN] else -1
				if not aim.is_empty():_point(delta)
				elif is_instance_valid(info):_browse(delta)
				else:_pick(delta if is_instance_valid(card) else 0)
			elif aim.is_empty():
				if key in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:_browse(1 if key==JOY_BUTTON_RIGHT_SHOULDER else -1)
				elif key==INSPECT and is_instance_valid(card):scene._show_card_detail(card)
				elif key==PREPARE and RunState.letania:scene.toggle_letania()
				elif key==JOY_BUTTON_BACK:
					_clear()
					scene._on_deck_viewer_button_pressed()
				elif key==100:
					_clear()
					scene._on_end_turn_pressed()
	else:return
	get_viewport().set_input_as_handled()

func _pausa_ensayo()->bool:
	return mode=="combat" and is_instance_valid(scene._pause_menu) and not RunState.bestiario.is_empty()

func _map_free()->bool:
	if not scene.is_node_ready() or scene._transitioning or not is_instance_valid(scene.shell):return false
	if scene.shell.modal.visible or scene.deck_viewer.visible:return false
	var dev = scene.get_node_or_null("DebugMenu")
	if dev and dev.panel.visible:return false
	for overlay in [scene.codex_ui,scene._event_ui,scene._rest_ui,scene._relic_selection_ui]:
		if is_instance_valid(overlay) and overlay.visible:return false
	return true

func use_device(id:int):
	resume_pad = -1
	waiting_pad = false
	resume_guid = Input.get_joy_guid(id) if id in Input.get_connected_joypads() else ""
	if id!=pad:pointer_at_switch=get_viewport().get_mouse_position()
	pad=id
	var device:=Input.get_joy_name(pad).to_lower()
	if "dualsense" in device or "ps5" in device or "playstation" in device:names=["×","○","□","△","L1","R1","R2"]
	elif "nintendo" in device or "switch" in device or "nyxi" in device:names=["B","A","Y","X","L","R","ZR"]
	else:names=["×/A","○/B","□/X","△/Y","L1","R1","R2"]
	if mode=="bestiario":scene.guia_mando(true,names)
