extends CanvasLayer

signal chosen(value:int)
var options:Array[Button]=[]
var index:=-1
var closed:=false
var axis_locked:=false

func choose(card:CardData,values:Array)->int:
	layer=110
	var shade:=ColorRect.new()
	shade.color=Color(0.02,0.01,0.04,0.68)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center:=CenterContainer.new()
	shade.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel:=PanelContainer.new()
	panel.theme=RitualDesign.get_theme()
	panel.add_theme_stylebox_override("panel",RitualDesign.reading_panel(RitualDesign.GOLD,24))
	center.add_child(panel)
	var column:=VBoxContainer.new()
	column.add_theme_constant_override("separation",16)
	panel.add_child(column)
	var title:=RitualDesign.label(card.card_name,26,RitualDesign.GOLD,true)
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",12)
	column.add_child(row)
	for amount in values+[0]:
		var b:=Button.new()
		b.text="Cancelar" if amount==0 else ("%+d Bloqueo"%(amount if card.id=="bv_medida" else -amount))
		b.custom_minimum_size=Vector2(126,50)
		row.add_child(b)
		options.append(b)
		b.pressed.connect(finish.bind(amount))
		b.mouse_entered.connect(select.bind(options.size()-1))
	var value:int=await chosen
	queue_free()
	return value

func select(i:int):
	index=wrapi(i,0,options.size())
	options[index].grab_focus()

func finish(value:int):
	if closed:return
	closed=true
	chosen.emit(value)

func _input(event:InputEvent):
	if closed or options.is_empty():return
	if event is InputEventMouseButton:
		if not event.pressed or event.button_index!=MOUSE_BUTTON_RIGHT:return
		get_viewport().set_input_as_handled()
		finish(0)
		return
	if event is InputEventJoypadMotion:
		get_viewport().set_input_as_handled()
		if event.axis!=JOY_AXIS_LEFT_X:return
		if absf(event.axis_value)<0.35:axis_locked=false
		if not axis_locked and absf(event.axis_value)>0.7:
			axis_locked=true
			select(0 if index<0 else index+signi(int(event.axis_value*10)))
		return
	if not (event is InputEventKey or event is InputEventJoypadButton):return
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo():return
	var button:int=event.button_index if event is InputEventJoypadButton else -1
	if event.is_action("ui_cancel") or button==JOY_BUTTON_B:finish(0)
	elif event.is_action("ui_accept") or button==JOY_BUTTON_A:
		if index<0:select(0)
		else:options[index].pressed.emit()
	elif event.is_action("ui_left") or button==JOY_BUTTON_DPAD_LEFT:select(options.size()-1 if index<0 else index-1)
	elif event.is_action("ui_right") or button==JOY_BUTTON_DPAD_RIGHT:select(index+1)
