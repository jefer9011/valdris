class_name MainMenu
extends Control

## Main entry point of the game. Handles slot selection and starting new expeditions.

@onready var main_container: VBoxContainer = %MainButtons
@onready var slot_container: VBoxContainer = %SlotSelection
@onready var fade_rect: ColorRect = $FadeRect

func _ready() -> void:
	slot_container.visible = false
	main_container.visible = true
	fade_rect.modulate.a = 0
	if not AudioManager.is_loop_active(AudioManager.MUSIC_COMBAT):
		AudioManager.play_loop(AudioManager.MUSIC_COMBAT)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Reserve space for delete buttons so slots never change width.
	# They start transparent and non-interactive; _update_slot_labels reveals them.
	for i in range(3):
		var slot_box: Node = slot_container.get_node_or_null("Slot%d" % i)
		if slot_box:
			var delete_btn: Control = slot_box.get_node_or_null("DeleteButton")
			if delete_btn:
				delete_btn.visible = true
				delete_btn.modulate.a = 0.0
				delete_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _on_enter_pressed() -> void:
	# Show slots
	var tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(main_container, "modulate:a", 0.0, 0.3)
	tween.tween_callback(func(): 
		main_container.visible = false
		slot_container.visible = true
		slot_container.modulate.a = 0
		_update_slot_labels()
	)
	tween.tween_property(slot_container, "modulate:a", 1.0, 0.3)

func _update_slot_labels() -> void:
	for i in range(3):
		var slot_box = slot_container.get_node("Slot%d" % i)
		if slot_box:
			var select_btn = slot_box.get_node("SelectButton")
			var delete_btn = slot_box.get_node("DeleteButton")
			
			var has_run = SaveManager.has_run_save(i)
			# Progression is always there once created, but we can check if file exists
			var has_progression = FileAccess.file_exists(SaveManager.get_progression_path(i))
			
			var exists = has_run or has_progression

			if exists:
				select_btn.text = "EXPEDICIÓN %d (ACTIVA)" % (i + 1)
				select_btn.modulate = Color.WHITE
				delete_btn.modulate.a = 1.0
				delete_btn.mouse_filter = Control.MOUSE_FILTER_STOP
			else:
				select_btn.text = "EXPEDICIÓN %d (VACÍA)" % (i + 1)
				select_btn.modulate = Color(0.5, 0.5, 0.5)
				delete_btn.modulate.a = 0.0
				delete_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _on_delete_slot_pressed(slot_idx: int) -> void:
	SaveManager.delete_run(slot_idx)
	# Also delete progression if we want a full wipe for that slot
	var prog_path = SaveManager.get_progression_path(slot_idx)
	if FileAccess.file_exists(prog_path):
		DirAccess.remove_absolute(prog_path)
		
	_update_slot_labels()

func _on_slot_selected(slot_idx: int) -> void:
	ProgressionManager.load_progression(slot_idx)
	
	# If loading a run fails (file doesn't exist), it's a new game.
	if not RunState.load_run_from_slot(slot_idx):
		RunState.reset_run_state()
	
	_start_transition()

func _start_transition() -> void:
	fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween = create_tween().set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	tween.tween_property(fade_rect, "modulate:a", 1.0, 0.8)
	var target: String = "res://scenes/combat/combat_prototype.tscn" if RunState.is_in_combat else "res://scenes/map/map.tscn"
	tween.tween_callback(func(): get_tree().change_scene_to_file(target))

func _on_exit_pressed() -> void:
	get_tree().quit()

func _on_back_pressed() -> void:
	var tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(slot_container, "modulate:a", 0.0, 0.3)
	tween.tween_callback(func(): 
		slot_container.visible = false
		main_container.visible = true
		main_container.modulate.a = 0
	)
	tween.tween_property(main_container, "modulate:a", 1.0, 0.3)
