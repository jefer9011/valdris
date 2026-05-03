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
			
			var run_path = RunState.get_run_save_path(i)
			var progression_path = ProgressionManager.get_save_path()
			
			# We need to temporarily set the slot to check if the file exists
			var original_slot = ProgressionManager.current_slot
			ProgressionManager.current_slot = i
			progression_path = ProgressionManager.get_save_path()
			var file_exists = FileAccess.file_exists(run_path) or FileAccess.file_exists(progression_path)
			ProgressionManager.current_slot = original_slot

			if file_exists:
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
	var run_path = RunState.get_run_save_path(slot_idx)
	
	var original_slot = ProgressionManager.current_slot
	ProgressionManager.current_slot = slot_idx
	var progression_path = ProgressionManager.get_save_path()
	ProgressionManager.current_slot = original_slot
	
	if FileAccess.file_exists(run_path):
		DirAccess.remove_absolute(run_path)
	
	if FileAccess.file_exists(progression_path):
		DirAccess.remove_absolute(progression_path)
		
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
