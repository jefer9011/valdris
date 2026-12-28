class_name AchievementNotifier
extends CanvasLayer

@onready var container: VBoxContainer = $Control/VBoxContainer

func _ready() -> void:
	# El aviso no tapa las intenciones ni intercepta el puntero.
	layer=275
	process_mode=Node.PROCESS_MODE_ALWAYS
	container.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	container.offset_left = -195
	container.offset_right = 195
	container.offset_top = 8
	container.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	ProgressionManager.achievement_unlocked.connect(_on_achievement_unlocked)

func _on_achievement_unlocked(id:String, title:String) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel",RitualDesign.reading_panel(RitualDesign.GOLD,12))
	container.add_child(panel)
	var col := VBoxContainer.new()
	panel.add_child(col)
	var category := "JURAMENTO CUMPLIDO" if ProgressionManager.ACHIEVEMENT_CARDS.has(id) else "PROEZA INSCRITA"
	var line := RitualDesign.label("✦     "+category+"     ✦",15,RitualDesign.GOLD)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(line)
	var name_label := RitualDesign.label(title,25,RitualDesign.IVORY,true)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(name_label)
	preload("res://scripts/ui/ritual/firmamento.gd").mount(panel,19.)
	panel.modulate.a = 0.
	var tween := panel.create_tween()
	tween.tween_property(panel,"modulate:a",1.,.22)
	tween.tween_interval(2.45)
	tween.tween_callback(_evaporar.bind(panel,id))
	tween.tween_property(panel,"modulate:a",0.,.44)
	tween.tween_callback(panel.queue_free)

func _evaporar(panel:Control,id:String):
	if not MapRitualDesign.motion_enabled or id not in ProgressionManager.unread_achievements:return
	var sellos=get_tree().get_nodes_in_group("sellos_codice")
	sellos.sort_custom(func(a,b):return a.get_parent().name=="CodicePendiente" and b.get_parent().name!="CodicePendiente")
	for sello in sellos:
		if not sello.is_visible_in_tree():continue
		var origen=panel.get_global_rect().get_center()
		var fin=sello.get_global_transform_with_canvas()*sello.destino()
		var ceniza=Node2D.new()
		add_child(ceniza)
		ceniza.draw.connect(func():
			var t:float=ceniza.get_meta("avance",0.)
			for i in 46:
				var u=clampf((t-.28*fmod(i*.618,1.))/.72,0.,1.)
				var p=origen+Vector2(sin(i*31.)*154.,cos(i*35.)*25.)
				p=p.lerp(fin,u*u)+Vector2(13.*cos(i+u*8.),-48.+sin(i*13.+u*6.)*32.)*sin(PI*u)
				ceniza.draw_circle(p,1.+i%3*.55,Color(1.,.74,.34,sin(PI*u)*.94)))
		var vuelo=ceniza.create_tween()
		vuelo.tween_method(func(t):ceniza.set_meta("avance",t);ceniza.queue_redraw(),0.,1.,.86)
		vuelo.tween_callback(sello.alimentar)
		vuelo.tween_callback(ceniza.queue_free)
		break
