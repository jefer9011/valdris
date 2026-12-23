class_name AchievementNotifier
extends CanvasLayer

@onready var container: VBoxContainer = $Control/VBoxContainer

func _ready() -> void:
	# El aviso no tapa las intenciones ni intercepta el puntero.
	container.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	container.offset_left = -195
	container.offset_right = 195
	container.offset_top = 86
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
	tween.tween_interval(2.2)
	tween.tween_property(panel,"modulate:a",0.,.38)
	tween.tween_callback(panel.queue_free)
