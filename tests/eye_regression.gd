extends Node
var checks: int = 0
var failures: Array[String] = []
var rendered: bool = false
var capture_dir: String = ""
func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)
		push_error("EYE CHECK FAILED: " + message)
func _ready() -> void:
	if not OS.get_user_data_dir().contains("ValdrisValidation"):
		push_error("Usa tests/run_regressions.py: guardados aislados obligatorios.")
		get_tree().quit(2)
		return
	rendered = "--capture" in OS.get_cmdline_user_args()
	capture_dir = OS.get_user_data_dir().path_join("captures")
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--capture-dir="): capture_dir = argument.trim_prefix("--capture-dir=")
	if rendered: DirAccess.make_dir_recursive_absolute(capture_dir)
	run.call_deferred()
func frames(count: int = 12) -> void:
	for i in count: await get_tree().process_frame
func capture(name: String) -> void:
	if not rendered: return
	await frames(150)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(capture_dir.path_join(name + ".png"))
func run() -> void:
	Engine.time_scale = 1.0 if rendered else 40.0
	seed(7741)
	var expected_random := randi()
	seed(7741)
	var eye: MadnessEyeProcedural = load("res://scenes/ui/madness_eye_procedural.tscn").instantiate()
	add_child(eye)
	check(randi() == expected_random,"visual geometry does not change gameplay RNG")
	check(not eye.visible and not eye.is_processing(),"hidden eye has no idle animation processing")
	check(eye.mouse_filter == Control.MOUSE_FILTER_IGNORE,"background never captures card input")
	eye.set_sanity(0)
	eye.show_eye()
	eye._process(2.0)
	check(eye.visible and eye.is_processing(),"eye can appear")
	check(eye._opacity == 1.0 and eye._target_menace == 1.0,"lowest sanity increases menace without extra opacity")
	check(eye._eye_center == get_viewport().get_visible_rect().size * Vector2(0.5,0.48),"eye centers from viewport rather than fixed coordinates")
	check(eye._pupil_offset.length() <= eye.MAX_GAZE + 4.01,"gaze remains inside eye")
	var fibers := eye._filaments.duplicate()
	await capture("eye-alone")
	for i in 120: eye._process(1.0/60.0)
	check(eye._filaments == fibers,"iris geometry is stable across animation frames")
	eye.animation_enabled = false
	var clock: float = eye._pulse_time
	eye._process(0.5)
	check(eye._pulse_time == clock,"animation can be disabled without losing eye visibility")
	eye.hide_eye()
	eye._process(2.0)
	check(not eye.visible and not eye.is_processing() and eye._opacity == 0.0,"recovery fades eye and stops processing")
	eye.show_eye()
	check(eye.visible and eye._target_visible,"eye can return after recovery")
	eye.trigger_crack_flash()
	check(eye._crack_flash == 1.0 and eye._opacity <= 1.0,"legacy crack trigger is bounded and does not flash screen")
	eye.queue_free()
	await frames()
	# Integration uses actual sanity transitions and the combat results cleanup.
	ProgressionManager.load_progression(99)
	RunState.current_slot = 99
	RunState.reset_run_state()
	RunState.current_enemy_path = "res://resources/enemies/el_cosechador.tres"
	var combat = load("res://scenes/combat/combat_prototype.tscn").instantiate()
	get_tree().root.add_child(combat)
	get_tree().current_scene = combat
	for i in range(10000):
		if combat.fsm.current_state == CombatStateMachine.State.PLAYER_TURN: break
		await get_tree().process_frame
	if combat._skip_intro_callable.is_valid(): combat._skip_intro_callable.call()
	check(not combat.madness_eye._target_visible,"normal sanity keeps eye hidden")
	var hp: int = combat.player_current_health
	var energy: int = combat.energy
	combat.sanity_manager.current_sanity = 10
	check(combat.madness_eye._target_visible,"Locura shows eye")
	check(is_equal_approx(combat.madness_eye._target_menace,0.84),"combat passes current sanity to visual threat")
	await capture("eye-in-combat")
	check(combat.player_current_health == hp and combat.energy == energy,"eye animation changes no health or energy")
	combat.sanity_manager.current_sanity = 30
	check(combat.madness_eye._target_visible,"30 sanity shows the eye")
	combat.sanity_manager.current_sanity = 49
	check(combat.madness_eye._target_visible,"49 sanity keeps eye present")
	combat.sanity_manager.current_sanity = 50
	combat.madness_eye._process(2.0)
	check(not combat.madness_eye.visible,"eye disappears after recovering to 50 sanity")
	combat.sanity_manager.current_sanity = 4
	check(combat.madness_eye._target_visible and combat.madness_eye._target_menace > 0.8,"deeper madness returns a stronger presence")
	combat._stop_combat_presentation()
	check(not combat.madness_eye.visible and not combat.madness_eye._target_visible,"results clear eye and its animation target")
	combat.queue_free()
	await frames()
	AudioManager.stop_all()
	for player in AudioManager.get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream = null
	AudioManager._sounds.clear()
	AudioManager._external_cache.clear()
	Engine.time_scale = 1.0
	await frames(30)
	print("EYE_RESULT ",JSON.stringify({"checks":checks,"failures":failures}))
	get_tree().quit(0 if failures.is_empty() else 1)
