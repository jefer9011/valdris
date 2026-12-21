class_name MainMenu
extends Control

## Main entry point of the game. Handles slot selection and starting new expeditions.

@onready var main_container: VBoxContainer = %MainButtons
@onready var slot_container: VBoxContainer = %SlotSelection
@onready var fade_rect: ColorRect = $FadeRect

var profile := CheckBox.new()
var school:=OptionButton.new()
var ring_trial := OptionButton.new()
var dancer_trial := CheckBox.new()
var captain_trial := CheckBox.new()
var trial := CheckBox.new()
var debt_trial := CheckBox.new()

func _ready() -> void:
	preload("res://scripts/ui/mando.gd").attach(self,"title")
	profile.text = "Nuevas expediciones · Letanía (V162)"
	profile.button_pressed = true
	profile.tooltip_text = "Convicción manual con F · 100 de cordura · 13 cartas. Las expediciones guardadas conservan sus reglas."
	slot_container.add_child(profile)
	slot_container.move_child(profile, 0)
	debt_trial.text = "Ensayar pacto del grano · Ofrenda y cura reducida"
	debt_trial.tooltip_text = "Solo para una expedición nueva con Letanía. Simula aceptar el pacto antes del primer combate."
	slot_container.add_child(debt_trial)
	slot_container.move_child(debt_trial, 1)
	trial.text = "Ensayar al Testigo de la Obra · ranura nueva"
	slot_container.add_child(trial)
	slot_container.move_child(trial, 2)
	captain_trial.text = "Ensayar al Capitán del Velo · ranura nueva"
	slot_container.add_child(captain_trial)
	slot_container.move_child(captain_trial, 3)
	dancer_trial.text = "Ensayar al Bailarín del Velo · ranura nueva"
	slot_container.add_child(dancer_trial)
	slot_container.move_child(dancer_trial, 4)
	ring_trial.add_item("Encuentros del Anillo · sin ensayo")
	ring_trial.add_item("Ensayar al Caballero Pálido")
	ring_trial.add_item("Ensayar la jauría de tinta")
	ring_trial.add_item("Ensayar al Cosechador")
	ring_trial.add_item("Ensayar a la Intérprete del Umbral")
	for bond in ["Protección","Hostilidad","Dependencia"]:
		ring_trial.add_item("La Escucha · "+bond+" (ensayo)")
	slot_container.add_child(ring_trial)
	slot_container.move_child(ring_trial,5)
	school.add_item("Mazo híbrido · Fe y Herejía")
	for title in preload("res://scripts/combat/votos.gd").NAMES: school.add_item("Mazo inicial · "+title)
	slot_container.add_child(school)
	slot_container.move_child(school,1)
	profile.toggled.connect(func(on:bool): school.visible=on)
	profile.toggled.connect(func(active: bool): ring_trial.visible = active)
	ring_trial.item_selected.connect(func(index: int):
		if index:
			for check in [trial,captain_trial,dancer_trial]: check.button_pressed = false)
	for check in [trial,captain_trial,dancer_trial]:
		check.toggled.connect(func(on: bool):
			if on: ring_trial.select(0))
	profile.toggled.connect(func(active: bool): dancer_trial.visible = active)
	dancer_trial.toggled.connect(func(on: bool):
		if on:
			trial.button_pressed = false
			captain_trial.button_pressed = false)
	for other in [trial, captain_trial]:
		other.toggled.connect(func(on: bool):
			if on: dancer_trial.button_pressed = false)
	profile.toggled.connect(func(active: bool): captain_trial.visible = active)
	trial.toggled.connect(func(on: bool):
		if on: captain_trial.button_pressed = false)
	captain_trial.toggled.connect(func(on: bool):
		if on: trial.button_pressed = false)
	profile.toggled.connect(func(active: bool): trial.visible = active)
	profile.toggled.connect(func(active: bool): debt_trial.visible = active)
	slot_container.visible = false
	main_container.visible = true
	fade_rect.modulate.a = 0
	AudioManager.set_context("menu")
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

	var cover=preload("res://scripts/ui/ritual/portada.gd").new()
	cover.name="Portada"
	add_child(cover)
	move_child(cover,1)
	cover.setup(self)
	if RunState.retry_practice:
		RunState.retry_practice=false
		_practice.call_deferred(RunState.practice_device)

func _practice(device:=-1):
	if RunState.practice:return
	RunState.begin_practice(device if device>=0 else $Mando.pad)
	var error:=get_tree().change_scene_to_file("res://scenes/combat/combat_prototype.tscn")
	if error!=OK:RunState.end_practice()

func _on_enter_pressed() -> void:
	# Show slots
	var tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(main_container, "modulate:a", 0.0, 0.3)
	tween.tween_callback(func(): 
		main_container.visible = false
		slot_container.visible = true
		slot_container.modulate.a = 0
		_update_slot_labels()
		if $Mando.pad>=0:slot_container.get_node("Slot0/SelectButton").grab_focus()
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
			delete_btn.disabled = not exists
			var prefix = "  "+["I","II","III"][i]+"      ·      "

			if exists:
				select_btn.text = prefix + ("Continuar expedición" if has_run else "Nueva expedición con progreso")
				select_btn.modulate = Color.WHITE
				delete_btn.modulate.a = 1.0
				delete_btn.mouse_filter = Control.MOUSE_FILTER_STOP
			else:
				select_btn.text = prefix + "Comenzar una expedición"
				select_btn.modulate = Color.WHITE
				delete_btn.modulate.a = 0.0
				delete_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _on_delete_slot_pressed(slot_idx: int) -> void:
	var prompt:=ConfirmationDialog.new()
	prompt.title="Borrar expedición %d" % (slot_idx+1)
	prompt.dialog_text="Se borrarán la partida y todo el progreso de esta ranura."
	prompt.ok_button_text="Borrar"
	prompt.cancel_button_text="Conservar"
	add_child(prompt)
	prompt.confirmed.connect(_erase_slot.bind(slot_idx),CONNECT_ONE_SHOT)
	prompt.visibility_changed.connect(func():
		if not prompt.visible:prompt.queue_free())
	prompt.popup_centered()
	prompt.get_cancel_button().grab_focus()

func _erase_slot(slot_idx:int) -> void:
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
		_prepare_new_run()
	
	_start_transition()

func _start_transition() -> void:
	fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween = create_tween().set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	tween.tween_property(fade_rect, "modulate:a", 1.0, 0.8)
	var target: String = "res://scenes/combat/combat_prototype.tscn" if RunState.is_in_combat else "res://scenes/map/map.tscn"
	if RunState.is_in_combat and RunState.run_metrics.get("cisterna_pendiente", false):
		target = "res://congregacion/cisterna.tscn"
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
		if $Mando.pad>=0:main_container.get_node("EnterButton").grab_focus()
	)
	tween.tween_property(main_container, "modulate:a", 1.0, 0.3)

func _prepare_new_run() -> void:
	if not profile.button_pressed: return
	RunState.iniciar_letania()
	if school.selected>0: preload("res://scripts/combat/votos.gd").start(school.selected-1)
	if ring_trial.selected >= 5:
		RunState.record_metric("ensayo_escucha")
		RunState.run_metrics["trial13"] = ring_trial.selected-5
		RunState.player_current_sanity = 24
		RunState.current_enemy_path = "res://resources/umbral/palido.tres"
		RunState.is_in_combat = true
	elif ring_trial.selected > 0:
		RunState.current_enemy_path = "res://resources/umbral/%s.tres" % ["palido","jauria","cosechador","interprete"][ring_trial.selected-1]
		RunState.is_in_combat = true
	elif dancer_trial.button_pressed:
		RunState.current_enemy_path = "res://resources/umbral/bailarin.tres"
		RunState.is_in_combat = true
	elif captain_trial.button_pressed:
		RunState.current_enemy_path = "res://resources/umbral/capitan.tres"
		RunState.is_in_combat = true
	elif trial.button_pressed:
		RunState.current_enemy_path = "res://resources/umbral/testigo.tres"
		RunState.is_in_combat = true
	if debt_trial.button_pressed: RunState.aceptar_deuda_fc()
