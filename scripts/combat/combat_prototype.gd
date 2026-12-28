extends Node2D

@onready var enemy: EnemyVisual = $EnemyContainer/EnemyVisual
@onready var player_visual: PlayerVisual = $PlayerVisual
@onready var combat_ui: CombatUI = $CombatUI
@onready var effect_handler: CardEffectHandler = $CardEffectHandler
@onready var deck_manager: DeckManager = $DeckManager
@onready var fsm: CombatStateMachine = $CombatStateMachine

@onready var deck_viewer: DeckViewer = %DeckViewer
@onready var results_ui: CombatResultsUI = %CombatResultsUI
@onready var debug_menu: DebugMenuUI = $DebugMenu
@onready var _rescue_summary_node: RescueSummaryUI = %RescueSummaryUI
@onready var sanity_rect: ColorRect = %SanityEffectRect
@onready var murmur_container: Control = %MurmurContainer
@onready var madness_eye: MadnessEyeProcedural = %MadnessEyeProc
@onready var minion_container: Node = $EnemyContainer

const Umbral=preload("res://scripts/ui/ritual/umbral.gd")

# Multi-enemy support
var active_minions: Array[EnemyVisual] = []
var minions_alive: bool = false

func _return_after_rescues() -> void:
	if ProgressionManager.session_achievements.is_empty() or not is_instance_valid(_rescue_summary_node):
		_return_to_main_menu()
		return
	AudioManager.open_rescues()
	AudioManager.folio("volver",.86)
	if MapRitualDesign.motion_enabled:
		var page=results_ui.results_container.get_node_or_null("Desenlace")
		if page:
			await page.create_tween().tween_property(page,"modulate:a",0.,.42).set_trans(Tween.TRANS_SINE).finished
	# La conexión desaparece con la escena si se cierra el juego durante el resumen.
	_rescue_summary_node.closed.connect(_return_to_main_menu, CONNECT_ONE_SHOT)
	_rescue_summary_node.show_summary(ProgressionManager.session_achievements)

func _return_to_main_menu() -> void:
	RunState.reset_run_state()
	Umbral.cross(get_tree(),Umbral.MENU)

var card_scene = preload("res://scenes/cards/card_visual.tscn")
var targeting_line_scene = preload("res://scenes/ui/targeting_line.tscn")
var relic_bar_scene = preload("res://scenes/ui/components/relic_bar.tscn")
var enemy_scene = preload("res://scenes/enemies/enemy_visual.tscn")
const PopupType = preload("res://scripts/ui/components/damage_popup.gd").Type

const MAX_HAND_SIZE: int = 10

var targeting_line: TargetingLine
var current_target: Node = null
var _tooltip_anchor:Control
var _tooltip_point:Control
var active_tooltips:Array[Control]:
	get:
		if is_instance_valid(_tooltip_anchor) and _tooltip_anchor==TooltipManager.anchor:
			return TooltipManager.panels
		return []
var active_powers: Array[Dictionary] = [] # [{ "data": CardData, "duration": int }]
var delayed_effects: Array[Dictionary] = [] # [{ "type": String, "amount": int, "source": String }]
var inspector := preload("res://scripts/ui/combat_card_inspector.gd").new()
var _tooltip_owner: Control
var _skip_intro_callable: Callable
var codex_ui: CodexUI = null
var _pause_menu: Node = null

var starting_deck: Array[CardData] = [
	preload("res://resources/cards/golpe_consagrado.tres"),
	preload("res://resources/cards/golpe_consagrado.tres"),
	preload("res://resources/cards/escudo_de_la_fe.tres"),
	preload("res://resources/cards/escudo_de_la_fe.tres"),
	preload("res://resources/cards/plegaria_menor.tres"),
	preload("res://resources/cards/avanzar.tres"),
	preload("res://resources/cards/cenizas_de_ur.tres")
]

var energy: int = 3:
	set(value):
		if turn_count>0 and not _restoring_snapshot and value>energy:
			AudioManager.pulso("carga")
		energy=value
var player_max_health: int = 50
var player_current_health: int = 50:
	set(value):
		if RunState.letania and turn_count>0 and not _restoring_snapshot and value<player_current_health:
			bv.herida(player_current_health-value)
		if turn_count>0 and not _restoring_snapshot:
			AudioManager.cambios(value-player_current_health,0)
		player_current_health=value
var player_block: int = 0
var player_strength: int = 0
var player_vulnerable_turns: int = 0
var player_weak_turns: int = 0
var captain
var dancer
var ring
const Green=preload("res://scripts/map/verde.gd")
var harvest
var interpreter
# Reservar solo los nodos sin datos. El mazo sigue decidiendo qué se roba
# y cuándo. No se reciclan cartas usadas, tweens, señales ni estados de mano.
var reserva58:Array[CardVisual]=[]
var reverso_mezcla:Texture2D
var reserva_visual:Control

func preparar_reparto():
	if not Green.green():return
	if not reserva_visual:
		reserva_visual=Control.new()
		reserva_visual.hide()
		reserva_visual.mouse_filter=Control.MOUSE_FILTER_IGNORE
		add_child(reserva_visual)
	while reserva58.size()<5:
		await get_tree().process_frame
		if not is_inside_tree() or not is_instance_valid(enemy) or enemy.current_health<=0:return
		# Los @onready y el diseño de los controles se resuelven fuera del reparto.
		var carta:CardVisual=card_scene.instantiate()
		carta.is_locked=true
		reserva_visual.add_child(carta)
		carta.preparar_folio()
		reserva58.append(carta)


var coro52
const CONGREGACION = "res://resources/enemies/la_congregacion.tres"
const CISTERNA = "res://congregacion/cisterna.tscn"

func _siete_mascaras() -> bool:
	return Green.green() and RunState.current_enemy_path == CONGREGACION and RunState.run_metrics.has("coro_seed")

func _pasar_a_la_cisterna() -> void:
	if escucha: escucha.llegar_al_agua()
	# El mismo nodo de jefe encadena dos combates con un solo premio al final.
	RunState.record_metric("combat_won", {"turns": turn_count, "sanity": sanity_manager.current_sanity, "offered": []})
	RunState.player_current_health = player_current_health
	RunState.player_max_health = player_max_health
	RunState.player_current_sanity = sanity_manager.current_sanity
	RunState.current_enemy_path = CONGREGACION
	RunState.run_metrics["coro_seed"] = int(RunState.run_metrics.get("green_seed", 52))
	RunState.run_metrics["cisterna_pendiente"] = true
	RunState.combat_state = {}
	RunState.is_in_combat = true
	if RunState.save_run_to_slot(ProgressionManager.current_slot) != OK:
		push_warning("No se pudo guardar la entrada a la cisterna.")
	Umbral.cross(get_tree(), CISTERNA)

var witness
var escucha
var epilogue
const Precision = preload("res://scripts/combat/precision.gd")
var precision := Precision.new()
var turn_count: int = 0
var cards_played_this_turn: int = 0
var sanity_manager: SanityManager
var is_player_turn: bool = true
var is_conviccion_active: bool = false
var bv := preload("res://scripts/combat/letania.gd").new()
var _bonus_in_play := 0

var lesson
func toggle_letania() -> void:
	if lesson and (not lesson.can_play() or not lesson.libre):
		lesson.reject()
		return
	if not RunState.letania or not bv.carga or not _help_available(): return
	if fsm.current_state != CombatStateMachine.State.PLAYER_TURN or _action_in_progress or _eye_action_pending: return
	bv.preparada = not bv.preparada
	_update_hand_playability()
	if bv.preparada:
		player_visual.pulse_passive_icon()
		player_visual.clea.effect("fx5")

func _refresh_letania() -> void:
	if not RunState.letania or not combat_ui.ritual_layout: return
	var button := combat_ui.ritual_layout.faith
	if not is_instance_valid(button): return
	if is_instance_valid(player_visual):player_visual.clea.prepared41=bv.preparada
	var state := "F · Cancelar −1" if bv.preparada else ("F · Preparar −1" if bv.carga else ("Agotada" if bv.recargada else "Plegaria ≥50"))
	var controller=get_node_or_null("Mando")
	var using_pad:bool=controller!=null and controller.pad>=0
	if using_pad:state=state.trim_prefix("F · ")
	button.text=("Convicción  −1" if bv.preparada else "Convicción")+"\n"+state
	
	var layout := combat_ui.ritual_layout
	if layout.counters:
		layout.counters.text="Luz  %d/3    Heridas  %d/6%s"%[bv.luz,bv.dolor,(" · Sello" if bv.serena else "")+(" · Ascua" if bv.ascua else "")]
	layout.conviction_help="Plegaria Menor prepara Convicción si al resolverse quedan al menos 50 de Cordura. Puede recuperar una carga agotada una vez por combate.\nF prepara o cancela el descuento de 1 de Energía para la siguiente carta de coste positivo del turno."
	if using_pad:layout.conviction_help=layout.conviction_help.replace("F prepara",controller.names[3]+" prepara")
	layout.chain_help="Pira +%d · Represalia +%d · Golpe +%d · Avanzar +%d · Égida +%d"%[3*mini(3,deck_manager.exhaust_pile.size()),mini(bv.salvado,9),4 if bv.fe else 0,5 if bv.martirio else 0,5 if bv.herejia else 0]
	button.add_theme_color_override("font_disabled_color",Color("#ccb895"))
	button.add_theme_font_size_override("font_size",18)
	button.disabled = not bv.carga

var _action_in_progress: bool = false
var _restoring_snapshot: bool = false
var sacrifices_played_this_turn: int = 0
var temporary_strength: int = 0
var next_attack_discount: int = 0
var next_attack_multiplier: int = 1
var next_attack_ignores_block: bool = false
var _current_attack_multiplier: int = 1
var _current_ignore_block: bool = false
var _preview_card: CardVisual
var _enemy_turn_active: bool = false
var encounter_names: Array[String] = []
var last_played_card_name: String = ""
var last_action_was_madness: bool = false
var _final_boss_victory: bool = false
var _results_navigation_started: bool = false
var _eye_action_pending: bool = false
var madness_impulse_resolved: bool = false
var _eye_banner: VBoxContainer
var _eye_banner_title: Label
var _eye_banner_detail: Label



var sanity_material: ShaderMaterial
var murmur_timer: Timer

func _ready() -> void:
	if has_meta(&"entrada_escalonada"):
		process_mode = Node.PROCESS_MODE_DISABLED
		# No dibujar los retratos de reserva y controles antiguos bajo el velo.
		hide()
		$UILayer.hide()
		$DistortedUILayer.hide()
		await get_tree().process_frame
		if not is_inside_tree(): return
		await get_tree().process_frame
		if not is_inside_tree(): return
	preload("res://scripts/ui/mando.gd").attach(self,"combat")
	_cache_codex_ui()

	# 1. Resolver el enemigo de inmediato para tener sus datos
	var enemy_res: EnemyData = null
	if not RunState.current_enemy_path.is_empty():
		enemy_res = load(RunState.current_enemy_path)
		if RunState.current_enemy_path==Shadow.PATH: Shadow.prepare(enemy_res)
	if not enemy_res:
		var enemies_pool: Array[String] = [
			"res://resources/enemies/el_cosechador.tres",
			"res://resources/enemies/heraldo_menor.tres",
			"res://resources/enemies/susurro_del_rey.tres",
			"res://resources/enemies/el_escriba_sin_ojos.tres",
			"res://resources/enemies/la_viuda_del_ladrillo.tres"
		]
		enemy_res = load(enemies_pool.pick_random())
		
	var e_name: String = enemy_res.enemy_name if enemy_res else "Ente Desconocido"
	encounter_names = [e_name]
	var saved_enemy: Dictionary = RunState.combat_state.get("enemy",{})
	var saved_hp := int(saved_enemy.get("hp",RunState.combat_state.get("enemy_hp",enemy_res.max_health)))
	var saved_max := int(saved_enemy.get("max_hp",125 if not RunState.combat_state.is_empty() and enemy_res.phase_two_health_ratio > 0 else enemy_res.max_health))
	var resume_phase_two := bool(saved_enemy.get("phase_two",enemy_res.phase_two_health_ratio > 0 and saved_hp > 0 and float(saved_hp)/maxi(1,saved_max) <= enemy_res.phase_two_health_ratio))
	if RunState.current_enemy_path==Shadow.PATH:
		AudioManager.set_context("verde_combate")
	elif not _siete_mascaras():
		var music_context:=AudioManager.combat_context(enemy_res,resume_phase_two)
		if RunState.current_enemy_path=="res://resources/umbral/bailarin.tres":
			music_context="vals"
		elif Green.green() and not RunState.practice and not RunState.dev_duel and music_context in ["combat","special"]:
			# Los relevos del Anillo también pueden venir de fuera de resources/umbral.
			music_context="verde_combate"
		AudioManager.set_context(music_context)

	RunState.is_in_combat = true
	var is_restoring: bool = not RunState.combat_state.is_empty()
	if not is_restoring:
		RunState.record_metric("combat_started", {"enemy": enemy_res.resource_path if enemy_res else "unknown"})
		if not RunState.letania:_play_combat_intro(e_name)

	# Inicializar material de shader
	sanity_material = ShaderMaterial.new()
	sanity_material.shader = preload("res://shaders/sanity_effects.gdshader")
	sanity_rect.material = sanity_material
	
	
	# Inicializar timer de murmullos
	murmur_timer = Timer.new()
	murmur_timer.wait_time = 3.0
	murmur_timer.timeout.connect(_spawn_random_murmur)
	add_child(murmur_timer)
	if not RunState.letania:murmur_timer.start()

	# Load from RunState if it has data
	if not RunState.current_deck.is_empty():
		starting_deck = RunState.current_deck.duplicate()
	else:
		# If it's a fresh start, initialize RunState with our starting deck
		RunState.current_deck = starting_deck.duplicate()
	
	player_max_health = RunState.player_max_health
	player_current_health = RunState.player_current_health
	
	if enemy_res:
		enemy.enemy_data = enemy_res
		if RunState.current_enemy_path==Shadow.PATH:
			enemy.sprite.hide()
	
	# Inicializar sistema de cordura
	sanity_manager = SanityManager.new()
	sanity_manager.max_sanity = RunState.player_max_sanity
	sanity_manager.set_block_signals(true)
	sanity_manager.current_sanity = RunState.player_current_sanity
	sanity_manager.set_block_signals(false)
	add_child(sanity_manager)
	RelicManager.set_combat_context(self, sanity_manager)
	
	sanity_manager.sanity_changed.connect(func(val):
		_update_sanity_visuals()
		_update_player_sanity_ui()
		_update_player_status_ui()

		AudioManager.sync_sanity(sanity_manager.get_threshold(), float(sanity_manager.current_sanity) / sanity_manager.max_sanity)
	)
	sanity_manager.sanity_delta_changed.connect(func(delta: int):
		if not _restoring_snapshot:AudioManager.cambios(0,delta)
		if delta >= 0 or _restoring_snapshot: return
		for power in active_powers:
			player_strength += power.data.strength_on_sanity_loss
		_update_player_status_ui()
	)

	sanity_manager.threshold_changed.connect(func(threshold):
		_update_sanity_visuals()
		player_visual.update_passive_icon(threshold)
	)
	
	# Solo un golpe absorbido puede romper el escudo. Caducar o gastarlo es silencioso.
	player_visual.impact_received.connect(func(_vida:int,absorbido:int):
		if absorbido>0 and player_block==0 and not _restoring_snapshot:AudioManager.pulso("rotura")
	)
	player_visual.passive_tooltip_requested.connect(_on_passive_tooltip_requested)
	combat_ui.deck_viewer_button.pressed.connect(_on_deck_viewer_button_pressed)
	if is_instance_valid(combat_ui.codex_button):
		combat_ui.codex_button.pressed.connect(_on_codex_button_pressed)
		preload("res://scripts/ui/ritual/sello_codice.gd").montar(combat_ui.codex_button)
		results_ui.enlazar_codice(_on_codex_button_pressed)
	combat_ui.toggle_log_btn.pressed.connect(_on_toggle_log_pressed)
	combat_ui.clear_log_btn.pressed.connect(_on_clear_log_pressed)

	# Instanciar línea de targeting
	targeting_line = targeting_line_scene.instantiate()
	var targeting_layer := CanvasLayer.new()
	targeting_layer.layer = 80
	targeting_layer.add_child(targeting_line)
	targeting_line.target_changed.connect(_on_damage_preview_target_changed)
	add_child(targeting_layer)

	if has_meta(&"entrada_escalonada"):
		# Reservar un fotograma para el HUD después de crear los nodos base.
		# La partida y el primer robo esperan al HUD, ocultos por el velo.
		_prepare_presentation.call_deferred(is_restoring)
	else:
		_initialize_combat.call_deferred(is_restoring)
	if RunState.practice and not RunState.dev_duel:
		lesson=preload("res://scripts/combat/aprendizaje.gd").new()
		add_child(lesson)
		lesson.setup(self)

	# Conexiones
	combat_ui.turn_button.pressed.connect(_on_end_turn_pressed)
	enemy.intent_tooltip_requested.connect(_on_enemy_intent_tooltip.bind(enemy))
	enemy.tooltip_dismissed.connect(_on_tooltip_dismissed.bind(enemy))
	enemy.status_tooltip_requested.connect(_on_status_tooltip_requested.bind(enemy))
	enemy.health_changed.connect(func(hp: int, _maximum: int):
		if not _restoring_snapshot: _sync_boss_phase()
		_refresh_enemy_previews()
		if hp > 0: return
		ProgressionManager.add_stat("enemies_killed", 1)
		RelicManager.call_on_enemy_killed(self)
		_check_victory_condition()
	)

	player_visual.status_tooltip_requested.connect(_on_status_tooltip_requested.bind(player_visual))
	player_visual.tooltip_dismissed.connect(_on_tooltip_dismissed.bind(player_visual))
	
	# Conexiones del Handler de Efectos
	effect_handler.effect_logged.connect(log_event)
	effect_handler.status_flashed.connect(_flash_status)
	effect_handler.player_defeated.connect(_on_defeat)
	
	# Conexiones del DeckManager
	deck_manager.pile_counts_changed.connect(combat_ui.update_pile_counts)
	deck_manager.card_drawn.connect(_on_card_drawn)
	deck_manager.shuffle_started.connect(_on_shuffle_started)

	add_child(inspector)
	inspector.setup(combat_ui)
	deck_viewer.inspection_requested.connect(_show_card_detail)
	deck_viewer.visibility_changed.connect(_clear_tooltips)
	# Resultados
	results_ui.continue_pressed.connect(_on_victory_continue)
	results_ui.restart_pressed.connect(_on_defeat_restart)
	results_ui.reward_selected.connect(_on_reward_selected)
	results_ui.relic_reward_selected.connect(_on_relic_reward_selected)
	results_ui.skip_pressed.connect(func():
		RunState.record_metric("reward_skipped")
		_on_victory_continue()
	)
	
	# Herramientas de Desarrollo
	debug_menu.set_sanity_requested.connect(func(v):
		sanity_manager.current_sanity = v
		# Gatillear cambios visuales manualmente
		_update_sanity_visuals()
		_update_player_sanity_ui()
		_update_player_status_ui()
		_flash_status("DEBUG: Cordura fijada al " + str(v) + "%")
	)
	
	debug_menu.add_energy_requested.connect(func(v):
		energy += v
		_update_energy_ui()
		_flash_status("DEBUG: +" + str(v) + " Energía")
	)
	
	debug_menu.kill_enemy_requested.connect(func():
		_flash_status("DEBUG: Eliminando enemigo...")
		enemy.take_damage(999)
	)

	debug_menu.fill_codex_requested.connect(func():
		ProgressionManager.debug_fill_codex()
		_flash_status("DEBUG: Códice rellenado — todos los logros desbloqueados")
	)

	debug_menu.add_all_cards_requested.connect(func():
		RunState.add_all_cards_to_deck()
		# In combat, we also want them available in the draw pile immediately
		var pool = get_node_or_null("/root/CardPoolManager")
		if pool:
			for id in pool.all_cards.keys():
				deck_manager.draw_pile.append(pool.all_cards[id])
			deck_manager.draw_pile.shuffle()
		_flash_status("DEBUG: Todas las cartas añadidas al mazo y pila de robo")
	)

	debug_menu.force_boss_fight_requested.connect(func():
		RunState.current_enemy_path = "res://resources/enemies/la_congregacion.tres"
		get_tree().reload_current_scene()
	)
	
	debug_menu.reset_progression_requested.connect(func():
		ProgressionManager.reset_all_progression()
		_flash_status("DEBUG: PROGRESO GLOBAL RESETEADO")
	)

	debug_menu.force_transformations_requested.connect(func():
		_flash_status("DEBUG: Forzando mano de transformaciones...")
		# Limpiar mano actual
		for child in combat_ui.hand_container.get_children():
			child.queue_free()
		
		# Esperar un frame para que se limpie el container
		await get_tree().process_frame
		
		var cards_to_add = [
			"res://resources/cards/golpe_consagrado.tres",
			"res://resources/cards/escudo_de_la_fe.tres",
			"res://resources/cards/doctrina_palida.tres",
			"res://resources/cards/plegaria_menor.tres",
			"res://resources/cards/avanzar.tres"
		]
		
		for path in cards_to_add:
			var data = load(path)
			if data:
				_add_card_to_hand(data)
	)

	if enemy_res and enemy_res.phase_two_health_ratio > 0 and not is_restoring and not _siete_mascaras():
		AudioManager.play(AudioManager.SFX_BOSS_INTRO)

func entrada_compleja() -> bool:
	return has_meta(&"entrada_escalonada") and (_siete_mascaras() or RunState.current_enemy_path == "res://glass/portadora.tres")

func _prepare_presentation(is_restoring: bool) -> void:
	# El escenario, la interfaz y los actores se preparan bajo el mismo velo.
	await get_tree().process_frame
	if not is_inside_tree(): return
	show()
	$UILayer.show()
	$DistortedUILayer.show()
	if RunState.current_enemy_path == "res://glass/portadora.tres":
		preload("res://glass/portadora.gd").anticipar_cristal(self)
	elif _siete_mascaras():
		preload("res://congregacion/preparacion58.gd").anticipar(self)
	await combat_ui.ritual_layout._build()
	# Dejar que el HUD termine su primera composición antes de montar el grupo.
	await get_tree().process_frame
	if not is_inside_tree(): return
	# Los dos escenarios con materiales complejos se dibujan una vez antes
	# del primer robo. El velo y el bloqueo de entrada siguen activos.
	var separate_deal := not is_restoring and entrada_compleja()
	if not separate_deal:
		process_mode = Node.PROCESS_MODE_INHERIT
	await _initialize_combat(is_restoring, separate_deal)
	if not is_inside_tree(): return
	remove_meta(&"entrada_escalonada")

const Bestiario = preload("res://scripts/combat/bestiario.gd")

func _initialize_combat(is_restoring: bool, separate_deal: bool = false) -> void:
	if not is_inside_tree():return
	# FSM + deck: normal start or restore from save
	bv.carga = RunState.letania and RunState.player_current_sanity > 0
	if RunState.current_enemy_path == "res://resources/umbral/testigo.tres":
		witness = preload("res://scripts/combat/testigo.gd").new()
		add_child(witness)
		move_child(witness, $EnemyContainer.get_index()+1)
		if not RunState.run_metrics.has("witness_id"):
			RunState.record_metric("witness_enter")
			RunState.run_metrics["witness_id"] = Crypto.new().generate_random_bytes(16).hex_encode()
		witness.setup(self)
	if RunState.current_enemy_path == "res://resources/umbral/capitan.tres":
		captain = preload("res://scripts/combat/capitan.gd").new()
		add_child(captain)
		move_child(captain, $EnemyContainer.get_index()+1)
		captain.setup(self, is_restoring)
	if RunState.current_enemy_path == "res://resources/umbral/bailarin.tres":
		dancer = preload("res://scripts/combat/bailarin.gd").new()
		add_child(dancer)
		move_child(dancer, $EnemyContainer.get_index()+1)
		dancer.setup(self, is_restoring)
	if RunState.current_enemy_path == Green.ACOLITOS:
		ring=preload("res://scripts/combat/acolitos.gd").new()
		add_child(ring)
		move_child(ring,$EnemyContainer.get_index()+1)
	elif RunState.current_enemy_path in Green.PENITENTES:
		ring=preload("res://scripts/combat/penitentes.gd").new()
		add_child(ring)
		move_child(ring,$EnemyContainer.get_index()+1)
	elif RunState.current_enemy_path == Green.PESADOR:
		ring = preload("res://peso/pesador.gd").new()
		add_child(ring)
		move_child(ring, $EnemyContainer.get_index() + 1)
	elif RunState.current_enemy_path == "res://glass/portadora.tres":
		ring=preload("res://glass/portadora.gd").new()
		add_child(ring)
		move_child(ring,$EnemyContainer.get_index()+1)
	if RunState.current_enemy_path == "res://sastre/descosido.tres":
		ring = preload("res://sastre/descosido.gd").new()
		add_child(ring)
		move_child(ring,$EnemyContainer.get_index()+1)
	if RunState.current_enemy_path == "res://eco/espigadora.tres":
		ring = preload("res://eco/espiga.gd").new()
		add_child(ring)
		move_child(ring,$EnemyContainer.get_index()+1)
	var sabueso := str(RunState.bestiario.get("id","")).begins_with("sabueso_")
	if sabueso or RunState.current_enemy_path in ["res://resources/umbral/palido.tres","res://resources/umbral/jauria.tres"]:
		ring = preload("res://scripts/combat/anillo.gd").new()
		add_child(ring)
		move_child(ring, $EnemyContainer.get_index()+1)
		ring.pack = sabueso or RunState.current_enemy_path.ends_with("/jauria.tres")
	if RunState.current_enemy_path in ["res://resources/umbral/cosechador.tres","res://resources/umbral/segador.tres"]:
		if RunState.current_enemy_path.ends_with("/segador.tres"):
			harvest = preload("res://scripts/combat/segador.gd").new()
		else:
			harvest = preload("res://scripts/combat/cosechador.gd").new()
		ring = harvest
		add_child(ring)
		move_child(ring,$EnemyContainer.get_index()+1)
	if RunState.current_enemy_path == "res://resources/umbral/interprete.tres":
		interpreter = preload("res://scripts/combat/interprete.gd").new()
		ring = interpreter
		add_child(ring)
		move_child(ring,$EnemyContainer.get_index()+1)
	if RunState.letania:
		escucha = preload("res://scripts/combat/escucha.gd").new()
		add_child(escucha)
		escucha.setup(self,is_restoring)
		for actor in [player_visual.clea,ring,captain,dancer,witness,escucha]:
			if actor and not actor.material:
				var ink:=ShaderMaterial.new()
				ink.shader=preload("res://scripts/ui/ritual/grabado.gdshader")
				ink.set_shader_parameter("clea",actor==player_visual.clea)
				actor.material=ink
	if _siete_mascaras():
		coro52=preload("res://congregacion/coro.gd").new()
		add_child(coro52)
		move_child(coro52,$EnemyContainer.get_index()+1)
		coro52.setup(self)
	if Green.green() and DisplayServer.get_name()!="headless":
		reverso_mezcla=Folio.reverso_mezcla(self)
	if RunState.current_enemy_path==Shadow.PATH:
		walker=Walker.new()
		add_child(walker)
		move_child(walker,$EnemyContainer.get_index()+1)
	if has_meta(&"entrada_escalonada"):
		combat_ui.ritual_layout.bind_encounter()
	if walker:walker.setup(self,is_restoring)
	fsm.setup(self)
	if is_restoring:
		_inject_combat_state()
		if ring: ring.setup(self,true)
		if ring and ring.has_method("encounter_load"):ring.encounter_load(RunState.combat_state.get("rival_verde",{}))
		if coro52: coro52.restaurar(RunState.combat_state.get("congregacion", {}))
		if dancer: dancer.restore(RunState.combat_state.get("bailarin",{}))
		if captain: captain.restore(RunState.combat_state.get("capitan",{}))
		if witness: witness.restore(RunState.combat_state.get("testigo", {}))
		_sync_boss_phase(false)
		_refresh_enemy_previews()
	else:
		_sync_boss_phase(false)
		_spawn_encounter_companions()
		if ring: ring.setup(self,false)
		if separate_deal:
			await get_tree().process_frame
			if not is_inside_tree(): return
			process_mode = Node.PROCESS_MODE_INHERIT
		player_visual.setup(player_max_health, player_current_health, sanity_manager.max_sanity, sanity_manager.current_sanity)
		player_visual.update_passive_icon(sanity_manager.get_threshold())
		# Mostrar ojo si empieza en locura
		if not witness and sanity_manager.get_threshold() >= SanityManager.Threshold.RABIA:
			madness_eye.show_eye()
		_update_energy_ui()
		_update_player_sanity_ui()
		_update_piles_ui()
		_update_turn_ui()
		_update_sanity_visuals()
		combat_ui.set_status_text("TU TURNO")
		deck_manager.setup(starting_deck)
		if RunState.pending_strength_bonus > 0:
			player_strength += RunState.pending_strength_bonus
			RunState.pending_strength_bonus = 0
		RelicManager.call_on_combat_start(self)
		if walker:
			_layout_enemies()
			if has_meta(&"entrada_escalonada"):remove_meta(&"entrada_escalonada")
			await walker.emerge()
			enemy.modulate.a=1.
		fsm.start_combat()
		_spawn_relic_bar(true)
	_layout_enemies()
	if not RunState.bestiario.is_empty(): Bestiario.montar(self)
	AudioManager.sync_sanity(sanity_manager.get_threshold(), float(sanity_manager.current_sanity) / sanity_manager.max_sanity)

func _on_codex_button_pressed() -> void:
	_clear_tooltips()
	var ui := _get_codex_ui()
	if is_instance_valid(ui):
		ui.open()
	else:
		push_warning("CodexUI no encontrado en la escena de combate.")

func _cache_codex_ui() -> void:
	codex_ui = get_node_or_null("%CodexUI") as CodexUI
	if not is_instance_valid(codex_ui):
		codex_ui = find_child("CodexUI", true, false) as CodexUI

func _get_codex_ui() -> CodexUI:
	if not is_instance_valid(codex_ui):
		_cache_codex_ui()
	return codex_ui

func _on_deck_viewer_button_pressed() -> void:
	deck_viewer.open_all_piles(deck_manager.draw_pile, deck_manager.discard_pile, deck_manager.exhaust_pile, sanity_manager.current_sanity, sanity_manager.get_threshold(), player_strength, "info")

func _on_toggle_log_pressed() -> void:
	combat_ui.toggle_log()

func _on_clear_log_pressed() -> void:
	combat_ui.clear_log()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		_cancel_card_drag()
		if inspector.temporary: inspector.close()
		_clear_tooltips()

func _input(event: InputEvent) -> void:
	if Umbral.busy() or has_node("Augurio209"):return
	if is_instance_valid(epilogue): return
	if not is_node_ready() or combat_ui.detail_overlay.visible: return
	if is_instance_valid(_pause_menu) or (is_instance_valid(codex_ui) and codex_ui.visible): return
	if RunState.letania and event is InputEventKey and event.keycode == KEY_F and event.pressed and not event.echo:
		if event.is_command_or_control_pressed() or event.alt_pressed: return
		var owner_control := get_viewport().gui_get_focus_owner()
		if owner_control is LineEdit or owner_control is TextEdit: return
		toggle_letania()
		get_viewport().set_input_as_handled()
		return
	var right: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT
	if right or event.is_action_pressed("ui_cancel"):
		if _cancel_card_drag():
			get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey and event.keycode == KEY_Z and event.pressed and not event.echo): return
	if event.is_command_or_control_pressed() or event.alt_pressed: return
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit: return
	var card := CardVisual._currently_hovered_card
	if not is_instance_valid(card) or not card.is_hovered:
		card = focus as CardVisual
	if not is_instance_valid(card) or card.is_dragging: return
	var parent := card.get_parent()
	if deck_viewer.visible:
		if parent != deck_viewer.grid_container: return
	elif results_ui.visible:
		if parent != results_ui.cards_container: return
	elif parent != combat_ui.hand_container: return
	_show_card_detail(card, true)
	if combat_ui.detail_overlay.visible: get_viewport().set_input_as_handled()

func _cancel_card_drag() -> bool:
	# Las cartas de área también se arrastran, aunque no dibujen una flecha.
	for card in combat_ui.hand_container.get_children():
		if card is CardVisual and card.is_dragging:
			_preview_card = null
			if targeting_line.is_active: targeting_line.stop_targeting()
			card.cancel_drag()
			card.set_combat_preview(get_card_damage_context(card.card_data))
			_clear_tooltips()
			return true
	return false

func _unhandled_input(event: InputEvent) -> void:
	if has_node("Augurio209"):return
	if is_instance_valid(epilogue): return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if is_instance_valid(_pause_menu) and _pause_menu.visible:
			if not _pause_menu.get_meta("action_taken",false): _hide_pause_menu()
		elif combat_ui.detail_overlay.visible:
			_hide_card_detail()
		else:
			_show_pause_menu()

func _show_card_detail(card_node: CardVisual, transient := false) -> void:
	if not is_instance_valid(card_node) or card_node.is_leaving or card_node.is_locked: return
	if card_node.view_mode == CardVisual.ViewMode.HAND and (_action_in_progress or _eye_action_pending): return
	_cancel_card_drag()
	_clear_tooltips()
	inspector.open(card_node, transient)

func _hide_card_detail() -> void:
	inspector.close()

func _on_defeat() -> void:
	if _action_in_progress: return
	fsm.change_state(CombatStateMachine.State.DEFEAT)

const Walker=preload("res://andando210.gd")
var walker
const Shadow=preload("res://sombra209.gd")
var choices209:Array=[]
var chosen209:String=""

func _on_reward_selected(card: CardData) -> void:
	chosen209=card.id
	RunState.record_metric("reward_selected", {"card": card.id})
	RunState.current_deck.append(card)
	_flash_status("CARTA AÑADIDA: " + card.card_name.to_upper())

func _on_relic_reward_selected(relic: RelicData) -> void:
	RelicManager.add_relic(relic)
	log_event("Reliquia obtenida: " + relic.relic_name, "RELIC")
	_flash_status("RELIQUIA RECOGIDA: " + relic.relic_name.to_upper())

func _on_victory_continue() -> void:
	if _results_navigation_started: return
	_results_navigation_started = true
	if _final_boss_victory or RunState.completed:
		_return_after_rescues()
		return
	RunState.player_current_health = player_current_health
	RunState.player_max_health = player_max_health
	RunState.player_current_sanity = sanity_manager.current_sanity
	RunState.is_in_combat = false
	RunState.combat_state = {}
	if not choices209.is_empty() and Shadow.remember(RunState.run_metrics,choices209,chosen209):
		results_ui.hide()
		var panel=Shadow.new()
		add_child(panel)
		var fight:int=await panel.open(false)
		var info:Dictionary=RunState.run_metrics.shadow209
		info.phase="duel" if fight==0 else "passed"
		RunState.record_metric("shadow209_"+info.phase,{"card":info.id})
		if fight==0:
			Walker.remember(self)
			RunState.current_enemy_path=Shadow.PATH
			RunState.is_in_combat=true
			RunState.save_run_to_slot(ProgressionManager.current_slot)
			Umbral.cross(get_tree(),"res://scenes/combat/combat_prototype.tscn")
			return
	RunState.save_run_to_slot(ProgressionManager.current_slot)
	Umbral.cross(get_tree(),"res://scenes/map/map.tscn")

func _on_defeat_restart() -> void:
	if _results_navigation_started: return
	_results_navigation_started = true
	_return_after_rescues()

func draw_cards(count: int, actualizar_mano: bool = true) -> void:
	var is_locura = not RunState.letania and sanity_manager.get_threshold() == SanityManager.Threshold.LOCURA
	if not RunState.letania and count>0 and deck_manager.draw_pile.size()+deck_manager.discard_pile.size()>0:
		AudioManager.cue_162("robo" if count>1 else "papel")
	var mano=combat_ui.hand_container
	if Green.green() and count>1:
		deck_manager.reparto_iniciado.connect(_reservar_plazas, CONNECT_ONE_SHOT)
	await deck_manager.draw_cards(count, _get_live_hand_count(), is_locura)
	if deck_manager.reparto_iniciado.is_connected(_reservar_plazas):
		deck_manager.reparto_iniciado.disconnect(_reservar_plazas)
	if mano is HandManager and mano.plazas_reparto>0:
		var previstas=mano.plazas_reparto
		mano.plazas_reparto=0
		if _get_live_hand_count()!=previstas:mano.schedule()


	_update_piles_ui()
	if actualizar_mano:_update_hand_playability()

func _reservar_plazas(total:int):
	var mano=combat_ui.hand_container
	if mano is HandManager:mano.plazas_reparto=total

func _get_live_hand_count() -> int:
	return combat_ui.hand_container.get_children().filter(func(c): return c is CardVisual and not c.is_leaving and not c.is_queued_for_deletion()).size()

func _on_card_drawn(card_data: CardData, index: int, is_blocked: bool) -> void:
	var card_inst = _add_card_to_hand(card_data, index)
	if not is_instance_valid(card_inst):
		return

	if is_blocked and sanity_manager.get_threshold() == SanityManager.Threshold.LOCURA:
		card_inst.is_madness_blocked = true
		madness_eye.claim_card(card_inst)
		AudioManager.play(AudioManager.SFX_SANITY_HIT)
		_flash_status("EL OJO HA SELLADO UNA CARTA")
	_update_eye_banner()

func _on_shuffle_started() -> void:
	_animate_shuffle()

const Folio=preload("res://scripts/ui/ritual/folio_motion.gd")
func _animate_shuffle() -> void:
	AudioManager.folio("baraja")
	if DisplayServer.get_name() == "headless" or deck_manager.discard_pile.is_empty(): return
	if not reverso_mezcla: reverso_mezcla = Folio.reverso_mezcla(self)
	var shuffle := preload("res://scripts/ui/ritual/folio_shuffle.gd").new()
	shuffle.name = "Barajado"
	$DistortedUILayer/DistortedUI.add_child(shuffle)
	shuffle.play(combat_ui.discard_pile_container, combat_ui.draw_pile_container,
		reverso_mezcla, deck_manager.discard_pile.size(), DeckManager.SHUFFLE_TIME)

@warning_ignore("unused_parameter")
func _add_card_to_hand(card_data: CardData, index: int = 0, is_restoring: bool = false) -> CardVisual:
	if not is_instance_valid(card_data):
		push_warning("Intento de añadir una carta inválida a la mano.")
		return null

	var card_inst = reserva58.pop_back() if not reserva58.is_empty() else card_scene.instantiate()

	# Estado dinámico que no depende de nodos internos.
	card_inst.current_strength = player_strength
	card_inst.current_sanity=sanity_manager.current_sanity
	card_inst.current_threshold=sanity_manager.get_threshold()
	card_inst.combat_preview=get_card_damage_context(card_data)
	# Establecer estado inicial ANTES de añadir al árbol para que HandManager anime desde aquí
	card_inst.scale = Vector2.ZERO
	card_inst.modulate.a = 0.0
	card_inst.is_locked = true
	
	# Añadir al contenedor (esto dispara reorganize_hand en HandManager)
	if card_inst.get_parent():
		card_inst.reparent(combat_ui.hand_container,false)
	else:
		combat_ui.hand_container.add_child(card_inst)

	# Inyectar datos después de entrar al árbol: aquí los @onready del CardVisual ya existen.
	card_inst.preparar_frente=Green.green() and not is_restoring and RunState.letania and card_data.uses_folio()
	card_inst.card_data = card_data
	if witness and is_player_turn: witness.badges()
	card_inst.update_sanity_values(sanity_manager.current_sanity, sanity_manager.get_threshold())

	if not is_restoring:
		# Posición inicial: el mazo de robo (solo si no estamos restaurando)
		var pile = combat_ui.draw_pile_container
		var center = pile.get_global_transform_with_canvas() * (pile.size * .5)
		card_inst.position = combat_ui.hand_container.get_global_transform_with_canvas().affine_inverse() * center - card_inst.size * .5
	else:
		# Si restauramos, que aparezcan desde el centro de la mano para un efecto más limpio
		card_inst.global_position = combat_ui.hand_container.global_position - Vector2(137, 192)
	
	# Asegurar que los visuales se actualicen (ahora que está en el árbol)
	if RunState.letania: Folio.pulse(combat_ui.draw_pile_container)

	# Conectar señales
	card_inst.targeting_started.connect(_on_card_targeting_started)
	card_inst.targeting_ended.connect(_on_card_targeting_ended)
	card_inst.flavor_tooltip_requested.connect(_on_card_tooltip_requested.bind(card_inst))
	card_inst.tooltip_dismissed.connect(_on_tooltip_dismissed.bind(card_inst))
	card_inst.inspection_requested.connect(_show_card_detail)
	card_inst.blocked_interaction_requested.connect(_on_blocked_card_interacted.bind(card_inst))

	return card_inst

func _on_blocked_card_interacted(card: CardVisual) -> void:
	madness_eye.focus_card(card,"denied")
	_flash_status("SELLADA POR EL OJO · VUELVE A 25 DE CORDURA")

func discard_hand() -> void:
	# Mover todas las cartas de la mano al descarte con animación secuencial
	var cards = combat_ui.hand_container.get_children().filter(func(c): return c is CardVisual and not c.is_leaving and not c.is_queued_for_deletion())
	# Invertir el orden para que salgan de derecha a izquierda
	cards.reverse()

	for i in range(cards.size()):
		var card = cards[i]
		card.is_leaving = true
		# Usar base_card_data para que siempre vuelva la versión original al mazo
		deck_manager.discard_card(card.base_card_data if card.base_card_data else card.card_data)

		var flight:=Folio.depart(card,combat_ui.discard_pile_container,false)
		flight.tween_callback(card.queue_free)
		if i+1<cards.size():
			await get_tree().create_timer(.074).timeout
		else:
			await flight.finished

	_update_piles_ui()

func _help_available() -> bool:
	return not (combat_ui.detail_overlay.visible or deck_viewer.visible or results_ui.visible
		or is_instance_valid(_pause_menu) or (is_instance_valid(codex_ui) and codex_ui.visible)
		or targeting_line.is_active)

const Afinidades=preload("res://scripts/cards/afinidad_mazo.gd")
const Escuelas=preload("res://scripts/cards/escuela.gd")
func _on_card_tooltip_requested(_text: String, _source: String, _width: float, card_node: CardVisual) -> void:
	if _enemy_turn_active or not _help_available() or card_node.is_dragging or card_node.is_leaving: return
	_clear_tooltips()
	if lesson and lesson.mostrando_guia():return
	_tooltip_owner = card_node
	var data := card_node.card_data
	var entries:Array[TooltipData] = []
	var terminos:=KeywordRegistry.glosario(data,card_node.description_label.get_parsed_text(),card_node.is_madness_blocked)
	var familia:=Escuelas.grupo(card_node.base_card_data.id)
	if card_node.is_madness_blocked:
		entries.append(TooltipData.new("Sellada","El Ojo impide jugar esta carta hasta alcanzar 25 de Cordura.",UITokens.CAT_SANITY,"card"))
	else:
		var k:=familia
		var tinta:Color=Escuelas.INK[k]
		if k!=Escuelas.NEUTRAL and (k==0 or Escuelas.NAMES[k] not in terminos):
			entries.append(TooltipData.new("Escuela de "+Escuelas.NAMES[k],Afinidades.DESCRIPCIONES[k],tinta,"card"))
		if RunState.letania and data.id in Precision.CARDS:
			var detail:=precision.hint()
			if data.id=="bv_quiebre": detail+=" La marca dura este combate y no se acumula. Contra máscaras solo suma daño."
			if data.id=="bv_segunda": detail+=" El bono de esta carta solo requiere absorber el primer golpe completo."
			entries.append(TooltipData.new("Bloqueo perfecto",KeywordRegistry.rich(detail),UITokens.CAT_BLOCK,"card"))
	for termino in terminos:
		if termino=="Bloqueo perfecto" and RunState.letania and data.id in Precision.CARDS:continue
		var titulo:String=termino
		var regla:String=terminos[termino]
		match termino:
			"Cordura":titulo+=" · %d / %d"%[sanity_manager.current_sanity,sanity_manager.max_sanity]
			"Agotar":titulo+=" · %d en la pila"%deck_manager.exhaust_pile.size()
			"Luz":
				if RunState.letania:titulo+=" · %d / 3"%bv.luz
			"Heridas":
				if RunState.letania:titulo+=" · %d / 6"%bv.dolor
			"Fe":
				if RunState.letania:titulo+=" · Preparada" if bv.fe else " · Sin preparar"
		var color:=KeywordRegistry.accent_color(termino)
		if familia!=0 and termino==Escuelas.NAMES[familia] and not card_node.is_madness_blocked:
			titulo="Escuela de "+titulo
			color=Escuelas.INK[familia]
			entries.push_front(TooltipData.new(titulo,regla,color,"card"))
		else:entries.append(TooltipData.new(titulo,regla,color,"card"))
	if entries.is_empty():
		var mando = get_node_or_null("Mando")
		var boton:String = mando.names[2] if mando and mando.pad>=0 else "Clic derecho"
		entries.append(TooltipData.new("",boton+" para ampliar.",UITokens.CAT_FAITH,"card"))
	var first:TooltipData = entries.pop_front()
	first.satellites = entries
	_present_help(card_node.visual_root,first)

func _on_enemy_intent_tooltip(text: String, actor: EnemyVisual = null) -> void:
	if not _help_available(): return
	_clear_tooltips()
	var source := actor if is_instance_valid(actor) else enemy
	_tooltip_owner = source
	var parts := text.split(": ",true,1)
	var tone := CombatPalette.intention(source.active_intention().get("type",""))
	var info := TooltipData.new(parts[0] if parts.size()>1 else "Intención",parts[-1],tone,"intent")
	info.figura = source.sprite
	_present_help(source.intent_container,info)

func _on_status_tooltip_requested(type:String,value:int,pos:Vector2,owner_node:Control=null) -> void:
	if not _help_available(): return
	_clear_tooltips()
	var entry := Glosario.entry(type)
	if entry.is_empty(): return
	_tooltip_owner = owner_node
	var title:String = entry.title
	var info := TooltipData.new(title,Glosario.text(type,value),KeywordRegistry.accent_color(title,UITokens.CAT_DEBUFF))
	if type=="sanity":
		var level := Glosario._level(value)
		info.title = level.name+" · "+level.range.replace(" a ","–")
		info.primary = level.text
		info.accent = UITokens.CAT_SANITY
		if value<25:
			info.define("Fuerza")
			info.define("Impulso")
		elif value<50: info.define("Fuerza")
		else: info.define("Convicción")
	var target := owner_node
	if not is_instance_valid(target):
		if not is_instance_valid(_tooltip_point):
			_tooltip_point=Control.new()
			_tooltip_point.mouse_filter=Control.MOUSE_FILTER_IGNORE
			combat_ui.tooltip_layer.add_child(_tooltip_point)
		_tooltip_point.global_position=pos
		target=_tooltip_point
	elif owner_node == player_visual or owner_node is EnemyVisual:
		for icon in owner_node.status_container.get_children():
			if icon is StatusIconUI and icon.status_type==type and not icon.is_queued_for_deletion():
				target=icon
				break
	_present_help(target,info)

func tooltip_exclusions() -> Array[Rect2]:
	var hp := player_visual.health_bar_ui
	var zones:Array[Rect2] = [hp.get_global_rect().grow_individual(38,36,38,8)]
	if lesson and lesson.panel.visible:zones.append(lesson.panel.get_global_rect().grow(12))
	zones.append(combat_ui.energy_container.get_global_rect())
	zones.append(combat_ui.turn_button.get_global_rect())
	var floating = combat_ui.ritual_layout.floating
	if is_instance_valid(floating):
		for mark in floating.marks.values():
			zones.append(Rect2(mark-Vector2(130,0),Vector2(260,64)))
			zones.append(Rect2(mark-Vector2(174,490),Vector2(348,490)))
	for card in combat_ui.hand_container.get_children():
		if card is CardVisual and card.is_visible_in_tree() and not card.is_leaving:
			zones.append(card.visual_root.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,card.visual_root.size))
	return zones

func _present_help(node:Control,info:TooltipData):
	if not is_instance_valid(node): return
	_tooltip_anchor = node
	TooltipManager.request(node,info,tooltip_exclusions())

func _on_tooltip_dismissed(source: Control) -> void:
	if source == _tooltip_owner: _clear_tooltips()

func _clear_tooltips() -> void:
	_tooltip_owner = null
	if is_instance_valid(_tooltip_anchor): TooltipManager.dismiss(_tooltip_anchor)
	_tooltip_anchor = null

func _process(_delta: float) -> void:
	pass # Ya no seguimos al ratón

func _update_energy_ui() -> void:
	combat_ui.update_energy(energy, 3)
	_update_hand_playability()

func _update_hand_playability() -> void:
	_refresh_letania()
	for child in combat_ui.hand_container.get_children():
		if child is CardVisual and not child.is_queued_for_deletion():
			var data = child.card_data
			if not is_instance_valid(data):
				child.set_playable(false)
				child.set_conviction_discount(false)
				continue

			var actual_cost = get_card_cost(data)
			var has_conviction_discount := false
			
			# Tener en cuenta el descuento de Convicción para la primera carta del turno
			if cards_played_this_turn == 0 and is_conviccion_active:
				has_conviction_discount = actual_cost < data.energy_cost
			
			child.set_combat_preview(get_card_damage_context(data))
			var permitido:bool=not lesson or lesson.accepts(data)
			if child.folio:child.folio.modulate=Color("777783") if not permitido or energy<actual_cost or (data.id=="bv_ceder" and player_block==0) else Color.WHITE
			child.set_playable(permitido and (data.id!="bv_ceder" or player_block>0) and energy >= actual_cost and not _action_in_progress and not _eye_action_pending and not child.is_leaving)
			child.set_conviction_discount(actual_cost < data.energy_cost, actual_cost)

func _update_piles_ui() -> void:
	combat_ui.update_pile_counts(deck_manager.draw_pile.size(), deck_manager.discard_pile.size())

func _update_turn_ui() -> void:
	if combat_ui.turn_button:
		combat_ui.turn_button.text = "Terminar turno" if RunState.letania else "TERMINAR TURNO"
	if combat_ui.ritual_layout and combat_ui.ritual_layout.turn_label:
		combat_ui.ritual_layout.refresh_turn()

func _update_player_status_ui() -> void:
	if player_visual.has_method("update_statuses"):
		player_visual.update_statuses(player_strength, player_vulnerable_turns, player_weak_turns,
			harvest.bound if harvest else 0, sanity_manager.current_sanity if RunState.letania else -1)

	_refresh_enemy_previews()
	# Actualizar todas las cartas en mano con los nuevos valores
	for card in combat_ui.hand_container.get_children():
		if card is CardVisual:
			card.current_strength = player_strength
			card.set_combat_preview(get_card_damage_context(card.base_card_data))
			card.update_sanity_values(sanity_manager.current_sanity, sanity_manager.get_threshold())

func _update_player_sanity_ui() -> void:
	player_visual.update_sanity(sanity_manager.current_sanity)

func _on_card_targeting_started(card_node: CardVisual) -> void:

	if not is_player_turn or _action_in_progress or _eye_action_pending: return
	
	AudioManager.folio("alzar")
	card_node.set_targeting_active(true)
	_preview_card = card_node
	card_node.set_combat_preview(get_card_damage_context(card_node.card_data))
		
	targeting_line.start_targeting(card_node.get_targeting_origin(), _get_target_validator(card_node.card_data))

	targeting_line.origin=card_node.get_targeting_origin
	targeting_line.friendly=card_node.card_data.targeting_mode==CardData.TargetingMode.SELF
	targeting_line.neck=witness
	targeting_line.eye=enemy if witness else null
	if targeting_line.friendly:
		targeting_line.anchors[player_visual]=player_visual.detection_area.global_position
	elif coro52:
		coro52.anchors(card_node.card_data)
	elif witness:
		targeting_line.anchors[enemy]=witness.eye()
		if witness.can_cut(card_node.card_data):targeting_line.anchors[witness]=witness.neck()
	elif ring:
		for i in ring.members.size():
			if ring.living(i):targeting_line.anchors[ring.members[i]]=ring.feet(i)-Vector2(0,120 if ring.pack else 226)
	elif captain or dancer:
		targeting_line.anchors[enemy]=(captain if captain else dancer).feet()-Vector2(0,240)
	else:
		for actor in $EnemyContainer.get_children().filter(_is_valid_enemy_target):
			targeting_line.anchors[actor]=actor.get_global_rect().get_center()

func _on_card_targeting_ended(card_node: CardVisual) -> void:
	_resolve_drop(card_node)
	if not _action_in_progress and not card_node.is_leaving:
		AudioManager.folio("volver")

func _resolve_drop(card_node: CardVisual) -> void:
	_preview_card = null
	card_node.set_combat_preview(get_card_damage_context(card_node.card_data))
	card_node.set_targeting_active(false)
	if _action_in_progress:
		targeting_line.stop_targeting()
		return
	var data = card_node.card_data
	var quick:Node=null
	if targeting_line.is_active:
		if card_node.release_point.is_finite():targeting_line._check_for_targets(card_node.release_point)
		if card_node.quick_play and targeting_line.anchors.size()==1:
			quick=targeting_line.anchors.keys()[0]
	var invalid_drop := targeting_line.is_over_invalid_target()
	var target = targeting_line.stop_targeting()
	if quick and not target and not invalid_drop:target=quick
	if data.targeting_mode == CardData.TargetingMode.SELF:
		if target==player_visual:play_card(card_node,player_visual)
		elif invalid_drop:_flash_status("Apunta a tu personaje")
		return

	# Si es ALL_ENEMIES, la jugamos si se soltó en la zona de juego (mitad superior)
	if data.targeting_mode == CardData.TargetingMode.ALL_ENEMIES:
		if get_global_mouse_position().y < 700: # Umbral aproximado para el "campo"
			play_card(card_node, null) # null significa "todos" o "global"
		return

	if target:
		play_card(card_node, target)
	elif invalid_drop:
		card_node.shake()
		_flash_status("OBJETIVO INVÁLIDO")
	else:
		# Cancelar: la carta vuelve a su posición original (ya manejado por HandManager)
		pass

func _get_target_validator(data: CardData) -> Callable:
	return func(candidate: Node) -> bool:
		match data.targeting_mode:
			CardData.TargetingMode.SELF:
				return candidate == player_visual
			CardData.TargetingMode.SINGLE_ENEMY:
				return _is_valid_enemy_target(candidate) or (coro52!=null and coro52.valid(candidate,data)) or (witness != null and candidate == witness and witness.can_cut(data))
			_:
				return false

## Una jugada conserva su contexto y termina antes de aceptar la siguiente.
func play_card(card_node: CardVisual, target: Node = null, is_free: bool = false) -> void:
	if _action_in_progress or _eye_action_pending or not is_instance_valid(card_node) or card_node.is_leaving:
		return
	var valid_state := fsm.current_state == CombatStateMachine.State.PLAYER_TURN
	if is_free:
		valid_state = valid_state or fsm.current_state == CombatStateMachine.State.PLAYER_START
	if not valid_state or (card_node.is_madness_blocked and not is_free):
		return
	var data: CardData = card_node.card_data
	if not is_instance_valid(data):
		return
	if lesson and not lesson.accepts(data):
		lesson.reject()
		card_node.shake()
		return
	var final_target := target
	var face52 := -1
	if coro52 and not is_free and coro52.valid(target,data):
		face52=coro52.nodes.find(target)
		final_target=enemy
	var cutting: bool = witness != null and target == witness and not is_free
	if cutting and not witness.can_cut(data): return
	if data.targeting_mode == CardData.TargetingMode.SINGLE_ENEMY and not data.is_aoe:
		if is_free and not _is_valid_enemy_target(final_target):
			var targets = $EnemyContainer.get_children().filter(_is_valid_enemy_target)
			final_target = targets[0] if not targets.is_empty() else null
		if not cutting and not _is_valid_enemy_target(final_target):
			return

	var powers_before_play := active_powers.duplicate()
	var first_card := cards_played_this_turn == 0
	var actual_cost := get_card_cost(data, is_free)
	if is_free and not RunState.letania:
		actual_cost = 0
	if data.id=="bv_ceder" and player_block<=0 and not is_free:
		_flash_status("Requiere Bloqueo")
		card_node.shake()
		return
	if energy < actual_cost:
		_flash_status("¡SIN ENERGÍA!")
		return
	if _skip_intro_callable.is_valid():
		_skip_intro_callable.call()
	_action_in_progress = true
	if RunState.letania:
		var amount:=0
		if data.id in ["bv_medida","bv_ceder"]:
			var values:Array=[4,5,6] if data.id=="bv_medida" else ([1,2] if player_block>=2 else [1])
			if is_free:
				amount=6 if data.id=="bv_medida" else mini(1,player_block)
			else:
				_clear_tooltips()
				var dialog:=preload("res://scripts/combat/elegir_bloqueo.gd").new()
				add_child(dialog)
				amount=await dialog.choose(data,values)
				if amount==0:
					AudioManager.folio("volver")
					_action_in_progress=false
					_update_hand_playability()
					combat_ui.hand_container.reorganize_hand(false)
					return
		if actual_cost<_base_cost(data,is_free): precision.discount=false
		precision.play(self,data,amount)
	if coro52: coro52.target=face52
	if witness: witness.before(card_node, cutting)
	_current_attack_multiplier = 1
	_current_ignore_block = false
	if data.card_type == CardData.CardType.ATTACK:
		_current_attack_multiplier = next_attack_multiplier
		_current_ignore_block = next_attack_ignores_block
		next_attack_multiplier = 1
		next_attack_ignores_block = false
		next_attack_discount = 0
	combat_ui.set_turn_button_enabled(false)
	if ring and ring.has_method("partner"):ring.release(card_node)
	card_node.is_leaving = true
	if not is_free: AudioManager.folio("jugar")
	card_node.is_locked = true
	var flight:Tween
	if RunState.letania:
		combat_ui.hand_container.reorganize_hand(false)
		var burn:=data.is_exhaust()
		var pile:Control=combat_ui.ritual_layout.spent if burn else combat_ui.discard_pile_container
		flight=Folio.depart(card_node,pile,burn,true)
		_bonus_in_play = bv.situacion(self,data)+bv.bonus(data,cards_played_this_turn,sanity_manager.current_sanity,deck_manager.exhaust_pile.size(),is_free)
		if bv.preparada and not is_free and get_card_cost(data,true) > 0:
			bv.preparada = false
			bv.carga = false
	energy -= actual_cost
	cards_played_this_turn += 1
	if ring and ring.has_method("glass_play"):ring.glass_play(data)
	_update_energy_ui()
	_update_hand_playability()
	if data.card_type == CardData.CardType.POWER:
		AudioManager.play_card_sound(data)
	last_played_card_name = card_node.base_card_data.card_name
	last_action_was_madness = is_free
	log_event("Jugada: " + data.card_name, "PLAY")
	RunState.record_metric("card_played", {"base": card_node.base_card_data.id, "effective": data.id, "cost": actual_cost})
	if data.is_sacred():
		ProgressionManager.add_stat("sacred_cards_played", 1)

	player_visual.clea.ritual(data)
	if escucha and not is_free: escucha.card(data)
	if interpreter: interpreter.on_card(data)
	if RunState.letania: await bv.aplicar(self,data,is_free)
	if cutting:
		await witness.interrupt(data)
	elif data.is_aoe or data.targeting_mode == CardData.TargetingMode.ALL_ENEMIES:
		for enemy_node in $EnemyContainer.get_children():
			if _is_valid_enemy_target(enemy_node):
				await effect_handler.apply_effects(data, enemy_node, self, first_card)
	elif data.targeting_mode == CardData.TargetingMode.SINGLE_ENEMY:
		await effect_handler.apply_effects(data, final_target, self, first_card)
	if coro52: coro52.target=-1
	await effect_handler.apply_effects(data, player_visual, self, first_card)
	if data.has_tag("sacrificio"):
		sacrifices_played_this_turn += 1
	if data.is_sacred():
		for power in powers_before_play:
			gain_block(power.data.block_per_sacred_play)
	if RunState.letania:
		bv.terminar(data,sanity_manager.current_sanity)
		if not is_free and data.id=="bv_plegaria" and sanity_manager.current_sanity>=50 and bv.carga:
			bv.preparada=true
			player_visual.pulse_passive_icon()
			player_visual.clea.effect("fx5")
			_flash_status("Convicción   ·   Próximo coste −1")
	RelicManager.call_on_card_played(self, data)
	if captain and player_current_health > 0: await captain.after_card(data)

	# Solo la identidad base vuelve a las pilas; nunca la versión temporal.
	var base: CardData = card_node.base_card_data
	if data.is_exhaust():
		deck_manager.exhaust_card(base)
	else:
		deck_manager.discard_card(base)
	var ashes:=data.is_exhaust() and is_instance_valid(combat_ui.ritual_layout.spent)
	var destination:Control=combat_ui.ritual_layout.spent if ashes else combat_ui.discard_pile_container
	if not flight:flight=Folio.depart(card_node,destination,ashes,true)
	if flight.is_running():await flight.finished
	combat_ui.hand_container.remove_child(card_node)
	card_node.queue_free()
	if lesson:lesson.played(data)
	_action_in_progress = false
	_update_hand_playability()
	if player_current_health <= 0:
		_on_defeat()
	else:
		_check_victory_condition()
	combat_ui.set_turn_button_enabled(fsm.current_state == CombatStateMachine.State.PLAYER_TURN)

func get_card_damage_context(data: CardData, resolving := false) -> Dictionary:
	var effective := data.get_version_for_sanity(sanity_manager.get_threshold())
	var extra := 0
	if RunState.letania:
		extra = _bonus_in_play if resolving else bv.situacion(self,effective)+bv.bonus(effective,cards_played_this_turn,sanity_manager.current_sanity,deck_manager.exhaust_pile.size(),false)
	if ((captain and captain.phase == 1) or (dancer and dancer.phase == 1) or (ring and not ring.has_method("penitente") and not ring.has_method("glass_play") and not ring.has_method("hilvan") and not ring.has_method("siega") and not interpreter and not harvest and not ring.pack and is_instance_valid(enemy) and enemy.current_intention_index%3 == 1)) and effective.card_type == CardData.CardType.ATTACK and bv.ataques == (1 if resolving else 0):
		extra += 2
	if RunState.letania: extra+=precision.bonus(self,effective,resolving)
	return {"marked":precision.marked,"dawn":precision.perfect>0 and precision.perfect==turn_count-1,"vow_hp":player_current_health,"vow_guard":player_block,"light":bv.luz,"ember":bv.ascua,"wounds":bv.dolor,"kept":bv.salvado,"ashes":deck_manager.exhaust_pile.size(),"strength": player_strength + extra, "relic_bonus": RelicManager.get_total_attack_damage_bonus(effective),
		"sanity": sanity_manager.current_sanity, "weak": player_weak_turns > 0,
		"first": cards_played_this_turn == 0, "multiplier": next_attack_multiplier,
		"ignore_block": next_attack_ignores_block, "sacrifices": sacrifices_played_this_turn}

func _on_damage_preview_target_changed(target: Node) -> void:
	if not is_instance_valid(_preview_card): return
	var context := get_card_damage_context(_preview_card.card_data)
	if coro52 and target==enemy:context["nucleo57"]=coro52.porcentaje56()
	if captain and target == enemy and captain.mirror(): context["reflect"] = true
	if witness and target == witness: context["cut_link"] = true
	if _is_valid_enemy_target(target):
		context["target_vulnerable"] = target.vulnerable_turns > 0
		context["target_block"] = target.block + (witness.extra_block(_preview_card.card_data) if witness else 0)
		if _preview_card.card_data.id=="bv_quiebre" and precision.marked:
			context["target_block"]=maxi(0,context.target_block-6)
		context["target_health"] = target.current_health
		context["target_immune"] = target.enemy_data.shield_penitent
	_preview_card.set_combat_preview(context)

func get_enemy_damage_multiplier(source: EnemyVisual) -> float:
	if source == enemy:
		var data := source.enemy_data
		if data.phase_two_health_ratio > 0 and (source.phase_two_active or float(source.current_health) / data.max_health <= data.phase_two_health_ratio):
			return data.phase_two_multiplier
	elif active_minions.has(source) and is_instance_valid(enemy):
		if get_enemy_damage_multiplier(enemy) > 1.0: return 1.3
	return 1.0

func _refresh_enemy_previews() -> void:
	if _restoring_snapshot: return
	if not is_node_ready() or _enemy_turn_active: return
	var forecast_vulnerable := player_vulnerable_turns > 0
	var forecast_block := player_block
	var forecast_health := player_current_health
	var second_ready:=precision.second==turn_count
	for node in $EnemyContainer.get_children():
		if not (node is EnemyVisual) or node.current_health <= 0: continue
		node.set_damage_context(get_enemy_damage_multiplier(node), forecast_vulnerable, forecast_block, forecast_health)
		var intent: Dictionary = ring.intent(node) if ring else node.active_intention()
		if node.stun_turns > 0: continue
		if intent.has("sweep"):
			var sweep:int=node.get_intent_value({"type":"ATTACK","value":intent.sweep})
			var before:=DamageRules.incoming(sweep,forecast_block,forecast_health,false,0)
			forecast_block=before.block
			forecast_health=before.health
		if intent.get("type") in ["ATTACK", "ATTACK_DEBUFF", "ATTACK_IGNORE_BLOCK", "ATTACK_MULTI", "ATTACK_DRAIN"]:
			var hits := clampi(int(intent.get("hits", 1)), 1, 4) if intent.type == "ATTACK_MULTI" else 1
			var parts:=Precision.split(self,node,intent)
			hits=maxi(hits,parts)
			var total:int=node.get_intent_value(intent)
			for hit_index in hits:
				var incoming_damage:int=Precision.portion(total,parts,hit_index,intent) if parts>1 else node.get_intent_value(intent)
				var pierce:=Precision.pierce(intent,total,parts,hit_index)
				var result:=DamageRules.hit(incoming_damage,forecast_block, forecast_health) if ring and ring.pack else DamageRules.incoming(incoming_damage,forecast_block, forecast_health,intent.type=="ATTACK_IGNORE_BLOCK",pierce)
				forecast_block = result.block
				if second_ready and hits>1 and hit_index==0 and incoming_damage>0 and result.blocked==incoming_damage:
					forecast_block+=3
					second_ready=false
				forecast_health = result.health
		if intent.get("vulnerable", 0) > 0 or (intent.get("type") == "DEBUFF" and intent.get("value", 0) > 0):
			forecast_vulnerable = true

func get_card_cost(data: CardData, automatic := false) -> int:
	var cost:=_base_cost(data,automatic)
	if RunState.letania and not automatic and precision.discount and data.sanity_loss>0 and cost>0:
		return cost-1
	return cost

func _base_cost(data: CardData, automatic := false) -> int:
	var cost := data.energy_cost
	if data.card_type == CardData.CardType.ATTACK:
		cost = max(0, cost - next_attack_discount)
	for power in active_powers:
		if power.data.free_sanity_cards and data.card_type == CardData.CardType.SANITY:
			cost = 0
	if RunState.letania:
		return maxi(0,cost-1) if bv.preparada and not automatic else cost
	if cards_played_this_turn == 0 and is_conviccion_active:
		cost = max(0, cost - 1)
	return cost

func gain_block(amount: int) -> void:
	if amount <= 0:
		return
	player_block += amount
	player_visual.update_block(player_block)
	player_visual.spawn_popup(amount, PopupType.BLOCK)
	ProgressionManager.add_stat("total_block_gained", amount)
	_refresh_enemy_previews()

func _is_valid_enemy_target(target: Variant) -> bool:
	return is_instance_valid(target) and target is EnemyVisual and target.current_health > 0 and not target.is_queued_for_deletion()

# El relevo respeta lo que ya se ha reproducido durante el regreso del rival.
func _settle_enemy_action(legacy:float,stunned:bool) -> void:
	var gap:=legacy
	if Green.green():
		var clea=player_visual.clea
		var recovery:float=clea.resto_pose() if clea.action in ["block","break","crush","hurt","hurt_h"] else 0.
		gap=maxf(.34 if stunned else .26,recovery+.12)
	await get_tree().create_timer(gap,false).timeout

func _start_player_turn_logic() -> void:
	madness_impulse_resolved = false
	madness_eye.release_cards()
	turn_count += 1
	bv.ataques = 0
	vigilia_preparada.emit(precision.perfect>0 and precision.perfect==turn_count-1)
	RunState.record_metric("turn_started", {"turn": turn_count, "sanity": sanity_manager.current_sanity, "hp": player_current_health})
	log_event("--- TURNO %d (JUGADOR) ---" % turn_count, "INFO")
	if Green.green() and turn_count>1:
		combat_ui.set_status_text("TU TURNO")
	_update_turn_ui()

	energy = 3
	deck_manager.reset_turn_state()

	# Procesar poderes al inicio del turno
	var draw_bonus = int(precision.draw==turn_count)
	if escucha and turn_count == 2 and escucha.active == 2: energy -= 1
	for power in active_powers:
		var p_data = power.data
		if p_data.draw_per_turn > 0:
			draw_bonus += p_data.draw_per_turn

	if draw_bonus > 0:
		_flash_status("PODER: +" + str(draw_bonus) + " CARTAS")


	# El bloqueo se pierde al inicio del turno
	player_block = mini(8,player_block) if RunState.letania and bv.vigilia else 0
	bv.vigilia=false
	if escucha and turn_count == 1: draw_bonus += escucha.enter()
	player_visual.update_block(player_block)

	# Aplicar efectos retrasados (ej: Guardia de Zigurats da bloqueo al inicio del turno)
	for effect in delayed_effects:
		if effect.get("type") == "gain_energy":
			energy += effect.get("amount", 0)
		if effect.get("type") == "gain_block":
			var amount: int = effect.get("amount", 0)
			player_block += amount
			player_visual.update_block(player_block)
			player_visual.play_buff()
			player_visual.spawn_popup(amount, PopupType.BLOCK)
			_flash_status("BLOQUEO +" + str(amount) + " (" + effect.get("source", "") + ")")
			log_event("Bloqueo retrasado: +" + str(amount) + " de " + effect.get("source", ""), "INFO")
	delayed_effects.clear()

	_update_player_status_ui()
	cards_played_this_turn = 0
	sacrifices_played_this_turn = 0
	RelicManager.call_on_player_turn_start(self)

	_update_energy_ui()
	if coro52:coro52.apertura()
	# En el anillo se actualiza la mano una vez, tras resolver Convicción.
	# El reparto inicial debe verse cuando se haya retirado el velo de entrada.
	if turn_count == 1 and Green.green() and DisplayServer.get_name() != "headless" and Umbral.busy():
		await RunState.get_node("Entrevelos").tree_exited
		if not is_inside_tree(): return
	if Green.green() and turn_count>1 and MapRitualDesign.motion_enabled:
		await get_tree().create_timer(.22,false).timeout
	if lesson:draw_bonus+=lesson.reparto(turn_count)
	await draw_cards(5 + draw_bonus, not Green.green())
	if lesson and turn_count==2:lesson.reservar()
	if ring and ring.has_method("bind_hand"):ring.bind_hand()
	if witness: witness.begin()
	if interpreter: interpreter.begin()
	elif ring: ring.preparar_turno()
	if dancer: dancer.begin()
	if captain: await captain.begin()

	# Determinar si Convicción está activa para este turno
	var threshold = sanity_manager.get_threshold()
	if RunState.letania:
		is_conviccion_active = false
	elif threshold == SanityManager.Threshold.DORADO:
		is_conviccion_active = true
		_flash_status("CONVICCIÓN ACTIVADA")
		player_visual.pulse_passive_icon()
		player_visual.play_buff()
	elif threshold == SanityManager.Threshold.MURMULLOS:
		is_conviccion_active = randf() > 0.4 # 40% de fallo
		if is_conviccion_active:
			player_visual.pulse_passive_icon()
		if not is_conviccion_active:
			_flash_status("¡MURMULLOS: CONVICCIÓN FALLA!")
	else:
		is_conviccion_active = false
	_update_hand_playability()

	_apply_powers() # Aplicar efectos de poderes activos

	# Efectos de Locura
	if threshold == SanityManager.Threshold.LOCURA and (not RunState.letania or turn_count > 1):
		await get_tree().create_timer(0.6).timeout # Esperar a que las cartas se posicionen
		await _play_random_card_free()
	# Impulso Ciego también puede robar cartas. Esperar al último vuelo real
	# antes de habilitar el turno, incluso si hay un barajado intermedio.
	if Green.green() and fsm.current_state==CombatStateMachine.State.PLAYER_START:
		var remaining:=CardVisual.DEAL_TIME+.16
		var frames_left:=5
		while remaining>0. or frames_left>0:
			var flying:=combat_ui.hand_container.get_children().any(func(c):
				return c is CardVisual and not c.is_leaving and not c.is_queued_for_deletion() and (c.dealing or c.is_locked))
			if not flying:break
			await get_tree().process_frame
			remaining-=get_process_delta_time()
			frames_left-=1

# La máquina de estados espera la señal directamente, sin otra corrutina al cerrar.
func _start_enemy_turn_logic() -> Signal:
	if ring and ring.pack:
		combat_ui.set_status_text("TURNO DE LA JAURÍA")
	elif is_instance_valid(enemy) and enemy.current_health > 0:
		combat_ui.set_status_text("TURNO DE " + enemy.enemy_data.enemy_name.to_upper() + "...")
	else:
		combat_ui.set_status_text("TURNO DE LOS ESBIRROS...")
	
	# Efectos de fin de turno del jugador (Rabia)
	bv.preparada = false
	_refresh_letania()
	if not RunState.letania and sanity_manager.get_threshold() >= SanityManager.Threshold.RABIA:
		player_strength += 1
		_flash_status("¡RABIA: +1 FUERZA!")
	
	# Se distribuye la preparación en la pausa que ya existe, sin alargarla.
	preparar_reparto()
	return get_tree().create_timer(.64 if Green.green() else 1.,false).timeout

func _execute_enemy_turn_logic() -> void:
	_enemy_turn_active = true
	_clear_tooltips()
	var before_hp := player_current_health
	var before_guard:=player_block
	var existing_vulnerable := player_vulnerable_turns
	# 1. Ejecutar intención del Boss (si está vivo y no fue liberado)
	if is_instance_valid(enemy) and enemy.current_health > 0:
		# Resolver el sello antes de que start_turn retire el Bloqueo.
		var sello:bool=ring!=null and ring.has_method("golpe_gemelo")
		var previa:Dictionary=ring.intent(enemy) if sello else {}
		enemy.start_turn()
		var intent = witness.intent() if witness else enemy.active_intention()
		if ring: intent = previa if sello else ring.intent(enemy)
		if dancer: intent = dancer.intent()
		if captain: intent = captain.intent()
		var e_name = enemy.enemy_data.enemy_name.to_upper()
		log_event(e_name + " intenta: " + intent.name.to_upper(), "ENEMY")

		# Fase 2 check (Desesperación)
		var phase_multiplier := get_enemy_damage_multiplier(enemy)
		var stunned:=enemy.stun_turns>0

		if coro52 and enemy.stun_turns==0: await coro52.perform(intent)
		if witness and enemy.stun_turns == 0: await witness.chant()
		if ring and enemy.stun_turns == 0:
			await ring.act(enemy,intent,phase_multiplier)
		elif dancer and enemy.stun_turns == 0:
			await dancer.act(intent, phase_multiplier)
		elif captain and enemy.stun_turns == 0:
			await captain.act(intent, phase_multiplier)
		else:
			await _execute_enemy_action(enemy, intent, phase_multiplier)
		if player_current_health <= 0:
			_on_defeat()
			return
		if is_instance_valid(enemy) and enemy.current_health > 0:
			enemy.advance_turn()
			if ring and ring.has_method("after_advance"):
				ring.after_advance(enemy)
		await _settle_enemy_action(.5,stunned)

	# 2. Ejecutar acciones de Minions
	for minion in active_minions:
		if not is_instance_valid(minion) or minion.current_health <= 0:
			continue
		
		minion.start_turn()
		if coro52: coro52.lunge(minion)
		var m_intent = ring.intent(minion) if ring else minion.active_intention()
		log_event(minion.enemy_data.enemy_name.to_upper() + " intenta: " + m_intent.name.to_upper(), "ENEMY")
		
		var m_phase_mult := get_enemy_damage_multiplier(minion)
		var skipped:bool=minion.stun_turns>0
		if ring and minion.stun_turns == 0:
			await ring.act(minion,m_intent,m_phase_mult)
		else:
			await _execute_enemy_action(minion, m_intent, m_phase_mult)
		
		if player_current_health <= 0:
			_on_defeat()
			return
		if is_instance_valid(minion) and minion.current_health > 0: minion.advance_turn()
		await _settle_enemy_action(.3,skipped)

	_enemy_turn_active = false
	bv.salvado=maxi(0,before_guard-player_block)
	if RunState.letania and player_current_health > 0:
		if escucha and ring and ring.pack and turn_count == 1: escucha.hint()
		var loss := 7 if player_current_health < before_hp else 3
		sanity_manager.change_sanity(-loss)
		log_event("Cordura −%d" % loss)
		if sanity_manager.current_sanity < 50: player_strength += 1
	# Dejar que se lea la pérdida de cordura antes de renovar bloqueo y energía.
	if Green.green() and player_current_health>0 and not _check_all_enemies_dead():
		await get_tree().create_timer(.31,false).timeout
	_check_victory_condition()
	if existing_vulnerable > 0:
		player_vulnerable_turns = max(0, player_vulnerable_turns - 1)
	_update_player_status_ui()
	# 3. Verificar muerte del jugador
	if player_current_health <= 0:
		fsm.change_state(CombatStateMachine.State.DEFEAT)
		return

func _execute_enemy_action(source: EnemyVisual, intent: Dictionary, mult: float = 1.0, animation:Node=null, contact:=0., spacing:=.17) -> void:
	source.set_damage_context(mult, player_vulnerable_turns > 0, player_block, player_current_health)
	if source.stun_turns > 0:
		source.stun_turns -= 1
		log_event(source.enemy_data.enemy_name + " no puede actuar este turno", "ENEMY")
		return
	if walker and source==enemy:await walker.act(intent)
	var src_name = source.enemy_data.enemy_name.to_upper()
	
	match intent.type:
		"ATTACK", "ATTACK_DEBUFF", "ATTACK_IGNORE_BLOCK", "ATTACK_MULTI", "ATTACK_DRAIN":
			var hits: int = clampi(int(intent.get("hits",1)),1,4) if intent.type == "ATTACK_MULTI" else 1
			var parts:=Precision.split(self,source,intent)
			hits=maxi(hits,parts)
			var total:int=source.get_intent_value(intent)
			var touched:=0
			for hit_index in hits:
				if ring and ring.has_method("golpe_gemelo"):
					await ring.golpe_gemelo(hit_index)
				elif ring and ring.has_method("glass_play"):
					await ring.cast_hit(hit_index,intent)
				elif ring and ring.has_method("siega"):
					await ring.siega(hit_index,Precision.portion(total,parts,hit_index,intent))
				elif not walker:
					source.play_attack()
					# Resolver cada contacto contra el reloj del gesto, sin acumular el
					# redondeo de un temporizador por corte en los ataques múltiples.
					var delay:=.15
					if animation and Green.green():
						delay=contact+spacing*hit_index-float(animation.get("age"))
					if delay>0.:await get_tree().create_timer(delay,false).timeout
				var incoming_damage:int=Precision.portion(total,parts,hit_index,intent) if parts>1 else source.get_intent_value(intent)
				var pierce:=Precision.pierce(intent,total,parts,hit_index)
				var result:=DamageRules.hit(incoming_damage,player_block, player_current_health) if ring and ring.pack else DamageRules.incoming(incoming_damage,player_block, player_current_health,intent.type=="ATTACK_IGNORE_BLOCK",pierce)
				var salvada: bool = escucha != null and escucha.salvar(result, player_current_health)
				if salvada:
					log_event("Un tirón en la manga. La campana de Giramecia responde.")
				if result.lost>0:touched+=1
				player_block = result.block
				player_current_health = result.health
				player_visual.update_health(player_current_health)
				player_visual.update_block(player_block)
				player_visual.show_hit_feedback(result.blocked, result.lost)
				if salvada:
					player_visual.clea.rescate(escucha.velo if escucha.state.seen else null)
				if result.lost > 0:
					if AudioManager.in_ring() and result.lost>=10: AudioManager.cue_162("grave")
					else: AudioManager.play("player_hit")
				if intent.type == "ATTACK_DRAIN" and result.lost > 0:
					var healed: int = mini(int(intent.get("heal",result.lost)), result.lost)
					healed = source.heal(healed)
					log_event("%s drena %d de vida." % [src_name,healed],"ENEMY")
				log_event("%s: %d daño, %d absorbidos, %d de vida%s" % [src_name, incoming_damage, result.blocked, result.lost, " (IGNORA BLOQUEO)" if intent.type=="ATTACK_IGNORE_BLOCK" else ""], "DAMAGE")
				if precision.hit(self,source,incoming_damage,result.blocked,hit_index,hits):
					vigilia_preparada.emit(true)
					AudioManager.perfect_guard(precision.school())
					ProgressionManager.inscribe("AV_PERFECTO")
				elif result.blocked>0:
					AudioManager.play("shield_block")
				if source.enemy_data.shield_penitent and result.blocked > 0:
					var recoil := source.suffer_shield_recoil(result.blocked)
					source.show_hit_feedback(0,recoil)
					if recoil > 0: AudioManager.play("enemy_hit")
					log_event("%s recibe %d de daño por tu escudo." % [src_name,recoil],"DAMAGE")
				if player_current_health <= 0 or source.current_health <= 0: break
			if ring and ring.has_method("siega") and hits==2:
				ring.grain=mini(3,ring.grain+1+touched-int(precision.perfect==turn_count))
			player_vulnerable_turns += int(intent.get("vulnerable", 0))
			player_weak_turns += int(intent.get("weak", 0))
			_update_player_status_ui()
			if not RunState.letania:_flash_status("¡" + src_name + " ATACA!")

		"SANITY_ATTACK", "SANITY_DAMAGE":
			source.play_attack()
			await get_tree().create_timer(0.2).timeout
			var sanity_damage := source.get_intent_value(intent)
			sanity_manager.change_sanity(-sanity_damage)
			player_visual.spawn_popup(-sanity_damage if RunState.letania else sanity_damage, PopupType.SANITY)
			AudioManager.play(AudioManager.SFX_SANITY_HIT)
			if not RunState.letania:_flash_status("¡MURMULLOS DE " + src_name + "!")
			log_event("Perdiste %d de CORDURA" % sanity_damage, "SANITY")

			# Débil opcional data-driven (campo "weak" en la intención)
			var wk := int(intent.get("weak", 0))
			if wk > 0:
				player_weak_turns += wk
				if not RunState.letania:_flash_status("¡DÉBIL!")
				log_event("¡Eres DÉBIL! (%d turnos)" % wk, "DAMAGE")
				if RunState.letania:HitFeedback.verse(player_visual,"Débil · %d"%wk,CombatPalette.VULNERABLE)
				else:player_visual.spawn_popup(wk, PopupType.BUFF)
				_update_player_status_ui()

		"DEBUFF":
			source.play_attack()
			await get_tree().create_timer(0.2).timeout
			# Generalizado: value = turnos de Vulnerable (antes solo "Atar" funcionaba)
			player_vulnerable_turns += int(intent.value)
			if not RunState.letania:_flash_status("¡VULNERABLE!")
			log_event("¡Eres VULNERABLE! (%d turnos)" % int(intent.value), "DAMAGE")
			if RunState.letania:HitFeedback.verse(player_visual,"Vulnerable · %d"%int(intent.value),CombatPalette.VULNERABLE)
			else:player_visual.spawn_popup(int(intent.value), PopupType.BUFF)
			_update_player_status_ui()

		"DEBUFF_WEAK":
			source.play_attack()
			await get_tree().create_timer(0.2).timeout
			player_weak_turns += intent.value
			if not RunState.letania:_flash_status("¡DÉBIL!")
			if RunState.letania:HitFeedback.verse(player_visual,"Débil · %d"%intent.value,CombatPalette.VULNERABLE)
			else:player_visual.spawn_popup(intent.value, PopupType.BUFF)
			_update_player_status_ui()

		"REVIVE_SELF":
			if source.rise_from_dust():
				source.play_buff()
				log_event(src_name+" vuelve del polvo. Su retorno ya se consumió.","ENEMY")
		"REANIMATE":
			var allies := _encounter_targets()
			var fallen: EnemyVisual
			for ally in allies:
				if ally != source and ally.is_downed: fallen = ally;break
			if is_instance_valid(fallen):
				fallen.rise_from_dust()
				log_event(src_name+" levanta a "+fallen.enemy_data.enemy_name+". Rematarlo impide el rito.","ENEMY")
			else:
				var wounded: EnemyVisual
				var missing := 0
				for ally in allies:
					var deficit := ally.enemy_data.max_health-ally.current_health
					if not ally.is_downed and deficit > missing:
						wounded = ally
						missing = deficit
				if is_instance_valid(wounded): wounded.heal(int(intent.value))
			source.play_buff()
		"GUARD_ALL":
			for ally in _encounter_targets():
				if not ally.is_downed:
					ally.set_block(ally.block+int(intent.value))
					ally.spawn_popup(int(intent.value),PopupType.BLOCK)
			source.play_buff()
			log_event(src_name+" protege al grupo con %d de Escudo." % int(intent.value),"ENEMY")

		"BUFF":
			source.play_buff()
			source.apply_strength(intent.value)
			source.spawn_popup(intent.value, PopupType.BUFF)
			if not RunState.letania:_flash_status(src_name + " SE FORTALECE")
			log_event(src_name + " ganó %d de FUERZA" % intent.value, "ENEMY")

		"BLOCK":
			source.play_buff()
			source.set_block(intent.value)
			source.spawn_popup(intent.value, PopupType.BLOCK)
			if not RunState.letania:_flash_status(src_name + " SE DEFIENDE")
			log_event(src_name + " ganó %d de BLOQUEO" % intent.value, "ENEMY")

		"SUMMON_AND_BLOCK":
			source.play_buff()
			if not minions_alive and (not coro52 or coro52.summons):
				_spawn_minions()
			source.set_block(intent.value)
			source.spawn_popup(intent.value, PopupType.BLOCK)
			if not RunState.letania:_flash_status(src_name + " SE CONGREGA")
			log_event(src_name + " ganó %d de BLOQUEO" % intent.value, "ENEMY")

func _encounter_targets() -> Array[EnemyVisual]:
	var result: Array[EnemyVisual] = []
	if _is_valid_enemy_target(enemy): result.append(enemy)
	for ally in active_minions:
		if _is_valid_enemy_target(ally): result.append(ally)
	return result

func _spawn_encounter_companions() -> void:
	if RunState.bestiario.get("id","") == "sabueso_i": return
	if not is_instance_valid(enemy): return
	for path in enemy.enemy_data.companion_paths.slice(0,2):
		var ally: EnemyVisual = enemy_scene.instantiate()
		ally.enemy_data = load(path)
		minion_container.add_child(ally)
		active_minions.append(ally)
		encounter_names.append(ally.enemy_data.enemy_name)
		_connect_minion_signals(ally)
	minions_alive = not active_minions.is_empty()
	_layout_enemies()

func _spawn_minions() -> void:
	minions_alive = true
	log_event("¡La Congregación invoca a sus minions!", "ENEMY")
	
	var minion_paths = [
		"res://resources/enemies/minion_golpeador.tres",
		"res://resources/enemies/minion_susurrador.tres"
	]
	
	# Posiciones relativas al EnemyContainer (1050px de ancho)
	# Boss: a la derecha (x=700 dentro del container = ~1500 en pantalla)
	# Minions: delante del boss, más a la izquierda (x=200 y x=400)
	var boss_target_x = 700.0
	var minion_positions = [Vector2(200.0, 250.0), Vector2(400.0, 50.0)]
	var minion_scale = Vector2(0.75, 0.75)
	
	# Mover el boss a la derecha sin animación extraña
	enemy.position.x = boss_target_x
	
	for i in range(minion_paths.size()):
		var m_res = load(minion_paths[i])
		var m_visual = enemy_scene.instantiate()
		
		minion_container.add_child(m_visual)
		m_visual.position = minion_positions[i]
		m_visual.scale = minion_scale
		
		m_visual.enemy_data = m_res
		
		active_minions.append(m_visual)
		encounter_names.append(m_res.enemy_name)
		
		if coro52:coro52.register(m_visual,i)
		_connect_minion_signals(m_visual)
		_refresh_enemy_previews()

		log_event(m_res.enemy_name + " aparece", "ENEMY")
	_layout_enemies()

func _layout_enemies() -> void:
	var targets: Array[EnemyVisual] = []
	for minion in active_minions:
		if _is_valid_enemy_target(minion): targets.append(minion)
	if _is_valid_enemy_target(enemy): targets.append(enemy)
	if targets.is_empty(): return
	var width: float = minion_container.size.x
	var spacing: float = minf(320.0, width / targets.size())
	var start: float = (width - spacing * targets.size()) / 2.0
	for index in targets.size():
		var target := targets[index]
		target.scale = Vector2.ONE
		target.position = Vector2(start + spacing * index + (spacing - target.size.x) / 2.0, 0)

		if walker and target==enemy:
			target.position.x+=330.
			target.position.y=-136.

func _is_final_encounter() -> bool:
	if RunState.current_map and RunState.last_visited_node_idx >= 0:
		return RunState.current_map.nodes[RunState.last_visited_node_idx].type == MapNodeData.NodeType.BOSS
	return RunState.current_enemy_path.contains("la_congregacion")

func _stop_combat_presentation(reward:bool=false,fallen:bool=false) -> void:
	if dancer: dancer.stop_music()
	inspector.close(true)
	_cancel_card_drag()
	if is_instance_valid(_eye_banner): _eye_banner.hide()
	_eye_action_pending = false
	murmur_timer.stop()
	murmur_container.hide()
	madness_eye.hide_eye()
	madness_eye.hide()
	sanity_rect.hide()
	_clear_tooltips()
	if fallen:return
	if AudioManager.current_context=="verde_cisterna":return
	if coro52 and coro52.victoria_propia and not RunState.dev_duel and not RunState.practice:
		AudioManager.choir_victory()
		return
	if reward and AudioManager.in_ring():
		AudioManager.set_context("verde_recompensa")
	else:
		AudioManager.set_context("verde_mapa" if AudioManager.in_ring() else "results")

func _result_stats() -> String:
	return "Vida %d / %d   ·   Cordura %d / %d (%s)   ·   %d %s" % [player_current_health, player_max_health, sanity_manager.current_sanity, sanity_manager.max_sanity, sanity_manager.get_threshold_name(), turn_count, ("turno" if turn_count == 1 else "turnos")+(" en este combate" if Green.green() else "")]

func _victory_explanation() -> String:
	var names := ", ".join(encounter_names)
	var text := "Enemigos derrotados: " + names + ". No quedan enemigos en pie."
	if not last_played_card_name.is_empty():
		text += "\nÚltima carta: " + last_played_card_name
		text += " — jugada automáticamente por Impulso Ciego (Locura)." if last_action_was_madness else "."
	return text

func _check_victory_condition() -> void:
	if not _action_in_progress and not _enemy_turn_active and _check_all_enemies_dead():
		fsm.change_state(CombatStateMachine.State.VICTORY)

func _check_all_enemies_dead() -> bool:
	if is_instance_valid(enemy) and enemy.current_health > 0:
		return false
	for m in active_minions:
		if is_instance_valid(m) and m.current_health > 0:
			return false
	return true

func _volver_del_ensayo() -> void:
	var destino := Bestiario.ESCENA if not RunState.bestiario.is_empty() else "res://scenes/map/map.tscn"
	get_tree().change_scene_to_file(destino)

func _terminar_ensayo(victoria: bool) -> void:
	if victoria and coro52 and coro52.victoria_propia:
		_volver_del_ensayo()
		return
	AudioManager.play("victory" if victoria else "defeat")
	_flash_status(("Ensayo" if not RunState.bestiario.is_empty() else "DEV") + (" · Victoria" if victoria else " · Derrota"))
	await get_tree().create_timer(1.6).timeout
	if is_inside_tree(): _volver_del_ensayo()

func _registrar_resultado() -> void:
	_final_boss_victory = _is_final_encounter()
	if Green.green() and RunState.last_visited_node_idx>=0:
		var prize:=48 if RunState.current_map.nodes[RunState.last_visited_node_idx].type==MapNodeData.NodeType.ELITE else 24
		RunState.run_metrics.gold=Green.gold()+prize
		AudioManager.pulso("oro")
		RunState.record_metric("green_gold",{"amount":prize})
	if escucha and _final_boss_victory: escucha.archive(true)
	if _final_boss_victory:
		RunState.record_metric("combat_won", {"turns": turn_count, "sanity": sanity_manager.current_sanity, "offered": []})
		if not RunState.completed:
			RunState.finish_metrics("victory")
			ProgressionManager.add_stat("runs_completed", 1)
			ProgressionManager.finalize_run()
			RunState.player_current_health = player_current_health
			RunState.player_max_health = player_max_health
			RunState.player_current_sanity = sanity_manager.current_sanity
			if RunState.complete_run() != OK:
				push_error("No se pudo guardar el cierre de la expedición.")

func _mostrar_expedicion_completada() -> void:
	var unlocks := 0
	for achievement in ProgressionManager.session_achievements:
		unlocks += achievement.unlocked_cards.filter(func(id): return CardPoolManager.get_card(id) != null).size()
	results_ui.show_run_victory({"message": _victory_explanation(), "stats": _result_stats(),
		"unlocks": "%d cartas desbloqueadas para futuras expediciones. Tu progreso se conserva." % unlocks if unlocks > 0 else "Tu progreso se conserva. La próxima expedición comenzará desde el inicio."})

func _on_victory_logic() -> void:
	if lesson:
		_stop_combat_presentation(false,false)
		RelicManager.clear_combat_context()
		await get_tree().create_timer(1.2).timeout
		lesson.cerrar(true)
		return
	# El sello dura varios segundos. La campaña ya debe quedar cerrada al salir.
	var cierre_coro := is_instance_valid(coro52) and not RunState.dev_duel and not RunState.practice and _is_final_encounter()
	if cierre_coro:
		if RunState.completed:return
		ProgressionManager.record_green_victory(RunState.current_enemy_path, true)
		RelicManager.call_on_combat_end(self, true)
		RelicManager.clear_combat_context()
		_registrar_resultado()
	if coro52: await coro52.cerrar(true)
	if cierre_coro:
		_stop_combat_presentation()
		_mostrar_expedicion_completada()
		return
	if walker:await walker.release()
	if dancer: await dancer.dissolve(Green.green() and _is_final_encounter() and not RunState.dev_duel and not RunState.practice)
	if captain: await captain.dissolve()
	if witness: await witness.release_body()
	var reward := Green.green() and not RunState.dev_duel and not RunState.practice and not _is_final_encounter() and RunState.current_enemy_path!=Shadow.PATH
	_stop_combat_presentation(reward)
	if RunState.dev_duel:
		await _terminar_ensayo(true)
		return
	if RunState.current_enemy_path==Shadow.PATH:
		RelicManager.call_on_combat_end(self,true)
		RelicManager.clear_combat_context()
		RunState.record_metric("combat_won",{"turns":turn_count,"sanity":sanity_manager.current_sanity,"offered":[]})
		var info:Dictionary=RunState.run_metrics.shadow209
		var panel=Shadow.new()
		add_child(panel)
		RunState.player_current_health=player_current_health
		RunState.player_current_sanity=sanity_manager.current_sanity
		var idx:int=await panel.open(true)
		if idx>=0:
			var recovered=load(info.path) if not info.path.is_empty() else CardPoolManager.get_card(info.id)
			if recovered:
				info.replaced=RunState.current_deck[idx].id
				RunState.current_deck[idx]=recovered
		info.phase="won"
		RunState.current_enemy_path=info.previous
		RunState.last_combat_was_elite=info.elite
		RunState.record_metric("shadow209_won",{"card":info.id,"removed":info.get("replaced","")})
		_on_victory_continue()
		return
	ProgressionManager.record_green_victory(RunState.current_enemy_path, is_instance_valid(coro52))
	if witness:
		epilogue = preload("res://scripts/combat/testigo_destinos.gd").new()
		add_child(epilogue)
		epilogue.open(sanity_manager.current_sanity)
		await epilogue.continued
		epilogue.queue_free()
		epilogue = null
	var sigue_coro := Green.green() and is_instance_valid(dancer) and _is_final_encounter()
	if Green.green() and not _is_final_encounter():
		results_ui.prepare_reward_views(_reward_seed())
	# Separar el último resto de ceniza, la señal de victoria y el papel.
	var repose:=reward and MapRitualDesign.motion_enabled
	if repose:await get_tree().create_timer(.28,false).timeout
	if not sigue_coro and not (coro52 and coro52.victoria_propia): AudioManager.play("victory")
	await get_tree().create_timer(.54 if repose else .35).timeout
	RelicManager.call_on_combat_end(self, true)
	RelicManager.clear_combat_context()
	if sigue_coro:
		if escucha: await escucha.after()
		_pasar_a_la_cisterna()
		return
	_registrar_resultado()
	if escucha and not _final_boss_victory: await escucha.after()
	if _final_boss_victory:
		_mostrar_expedicion_completada()
		return
	var level := 0
	var elite := false
	if RunState.current_map and RunState.last_visited_node_idx >= 0:
		var node = RunState.current_map.nodes[RunState.last_visited_node_idx]
		level = node.column
		elite = node.type == MapNodeData.NodeType.ELITE
	var count:=3
	if Green.green() and RunState.last_visited_node_idx>=0:
		match Green.route(RunState.current_map.nodes[RunState.last_visited_node_idx]):
			"Sello": count=2
			"Eco": count=4
	var reward_seed := _reward_seed()
	var rewards := preload("res://scripts/combat/votos.gd").offer(RunState.current_deck,count,reward_seed) if Green.green() else CardPoolManager.get_reward_cards(count, level)
	if Green.green(): _add_achievement_reward(rewards, reward_seed)
	var offered: Array[String] = []
	for card in rewards: offered.append(card.id)
	RunState.record_metric("combat_won", {"turns": turn_count, "sanity": sanity_manager.current_sanity, "offered": offered})
	RunState.last_combat_was_elite = elite
	RunState.last_combat_was_boss = false
	if Green.green() and not RunState.practice and not RunState.dev_duel:
		choices209=rewards.duplicate()
	results_ui.show_victory(rewards, 100, 0, 0, _victory_explanation())
	results_ui.set_summary(_result_stats())
	for visual in results_ui.cards_container.get_children():
		visual.inspection_requested.connect(_show_card_detail)

func _reward_seed() -> int:
	return int(RunState.run_metrics.get("green_seed",0))*64+RunState.last_visited_node_idx+1

## Sustituye una opción por una carta de logro desbloqueada, si existe.
## Nunca toca la primera (la del voto activo) ni la cuarta, que cuesta cordura.
func _add_achievement_reward(rewards: Array[CardData], reward_seed: int) -> void:
	if rewards.size() < 2: return
	var card := CardPoolManager.pick_achievement_reward(reward_seed)
	if card == null or rewards.has(card): return
	rewards[mini(rewards.size(), 3) - 1] = card

func _on_defeat_logic() -> void:
	if lesson:
		_stop_combat_presentation(false,true)
		RelicManager.clear_combat_context()
		await get_tree().create_timer(player_visual.clea.resto_pose()+.24).timeout
		lesson.cerrar(false)
		return
	if coro52: coro52.cerrar(false)
	if RunState.dev_duel:
		_stop_combat_presentation()
		await _terminar_ensayo(false)
		return
	if escucha: escucha.archive(false)
	_stop_combat_presentation(false,true)
	RunState.record_metric("combat_lost", {"turns": turn_count, "sanity": sanity_manager.current_sanity, "hp": player_current_health})
	if Green.green():
		AudioManager.run_defeat()
	else:
		AudioManager.stop_all()
		AudioManager.play("defeat")
	RunState.is_in_combat = false
	RelicManager.call_on_combat_end(self, false)
	RelicManager.clear_combat_context()
	RunState.combat_state = {}
	# La derrota es definitiva aunque se cierre la ventana antes del resumen.
	# Conservar la sesión en memoria hasta mostrar las cartas rescatadas.
	if not RunState.practice and RunState.bestiario.is_empty():
		RunState.finish_metrics("defeat")
		ProgressionManager.add_stat("runs_failed", 1)
		ProgressionManager.finalize_run()
		SaveManager.delete_run(RunState.current_slot)
	if player_visual.clea.action == "death":
		var delay:float=player_visual.clea.resto_pose()+.24 if Green.green() else 1.38
		await get_tree().create_timer(delay).timeout
	var epitaph:="Tu sangre fertiliza las tierras de Valdris."
	if Green.green() and not encounter_names.is_empty():
		epitaph+="\nÚltimo encuentro · "+", ".join(encounter_names)
	results_ui.show_defeat(epitaph)
	results_ui.set_summary(_result_stats())
	if not Green.green():results_ui.restart_btn.text = "VOLVER AL MENÚ"


func _on_end_turn_pressed() -> void:
	if combat_ui.detail_overlay.visible: return
	_clear_tooltips()
	_cancel_card_drag()
	if fsm.current_state == CombatStateMachine.State.PLAYER_TURN and not _action_in_progress and not _eye_action_pending:
		if lesson and not lesson.pass_turn():return
		_action_in_progress = true
		combat_ui.set_turn_button_enabled(false)
		_update_hand_playability()
		if _get_live_hand_count() == 0: AudioManager.play("turn_end")
		await get_tree().create_timer(0.10).timeout
		await discard_hand()
		for power in active_powers:
			gain_block(power.data.block_at_turn_end)
		active_powers = active_powers.filter(func(power): return power.duration > 0)
		if player_weak_turns > 0:
			player_weak_turns -= 1
		player_strength -= temporary_strength
		temporary_strength = 0
		next_attack_discount = 0
		next_attack_multiplier = 1
		next_attack_ignores_block = false
		_update_player_status_ui()
		RelicManager.call_on_player_turn_end(self)
		_action_in_progress = false
		fsm.change_state(CombatStateMachine.State.ENEMY_START)

func _flash_status(msg: String) -> void:
	combat_ui.flash_status(msg, is_player_turn)

func log_event(text: String, type: String = "INFO") -> void:
	combat_ui.log_event(text, type)

func _on_passive_tooltip_requested(title: String, desc: String, _pos: Vector2) -> void:
	if not _help_available(): return
	_clear_tooltips()
	_tooltip_owner = player_visual
	var info := TooltipData.new(title,desc,UITokens.CAT_FAITH,"passive")
	if title=="LETANÍA":
		info.primary = desc
		if RunState.letania:
			info.primary+="\nBloqueo perfecto · "+precision.hint()+(" Descuento disponible." if precision.discount else "")
		info.define("Convicción")
	_present_help(player_visual.passive_hover_area,info)

func _play_random_card_free() -> void:
	if madness_impulse_resolved or _eye_action_pending: return
	if sanity_manager.get_threshold() != SanityManager.Threshold.LOCURA: return
	var hand = combat_ui.hand_container.get_children().filter(func(c): return c is CardVisual and not c.is_leaving and not c.is_madness_blocked and not c.is_queued_for_deletion())
	if hand.is_empty(): return
	if RunState.letania and bv.control():
		madness_impulse_resolved=true
		log_event("Voz del Umbral · Impulso contenido")
		_flash_status("IMPULSO CONTENIDO")
		_refresh_letania()
		return
	var chosen: CardVisual = hand[coro52.impulse.randi_range(0,hand.size()-1)] if coro52 else hand.pick_random()
	madness_impulse_resolved = true
	_eye_action_pending = true
	chosen.set_eye_forced(true)
	madness_eye.focus_card(chosen,"impulse")
	_flash_status("EL OJO IMPONE: " + chosen.base_card_data.card_name.to_upper())
	_update_eye_banner()
	_update_hand_playability()
	combat_ui.set_turn_button_enabled(false)
	# El jugador ve qué carta será usada antes de que se resuelva la jugada.
	await get_tree().create_timer(0.55).timeout
	_eye_action_pending = false
	var valid_state := fsm.current_state in [CombatStateMachine.State.PLAYER_START,CombatStateMachine.State.PLAYER_TURN]
	if is_instance_valid(chosen) and chosen.is_inside_tree() and not chosen.is_leaving and valid_state and sanity_manager.get_threshold() == SanityManager.Threshold.LOCURA:
		await play_card(chosen,null,true)
	if is_instance_valid(chosen): chosen.set_eye_forced(false)
	_update_eye_banner()
	_update_hand_playability()
	combat_ui.set_turn_button_enabled(fsm.current_state == CombatStateMachine.State.PLAYER_TURN)

func _sync_eye_hand_state() -> void:
	if _restoring_snapshot: return
	if RunState.letania:
		_update_eye_banner()
		return
	var hand = combat_ui.hand_container.get_children().filter(func(c): return c is CardVisual and not c.is_leaving and not c.is_queued_for_deletion())
	if sanity_manager.current_sanity >= 25:
		for card in hand:
			if card.is_madness_blocked: card.is_madness_blocked = false
		madness_eye.release_cards()
	elif not deck_manager.madness_card_blocked_this_turn and fsm.current_state in [CombatStateMachine.State.PLAYER_START,CombatStateMachine.State.PLAYER_TURN]:
		var candidates = hand.filter(func(c): return not c.is_madness_blocked)
		if not candidates.is_empty():
			var card: CardVisual = candidates.pick_random()
			card.is_madness_blocked = true
			deck_manager.madness_card_blocked_this_turn = true
			madness_eye.claim_card(card)
			AudioManager.play(AudioManager.SFX_SANITY_HIT)
			_flash_status("EL OJO HA SELLADO UNA CARTA")
	for card in hand:
		if card.is_madness_blocked: madness_eye.claim_card(card,false)
	_update_eye_banner()

func _update_eye_banner() -> void:
	if RunState.letania: return
	if not is_instance_valid(_eye_banner):
		var layer := CanvasLayer.new()
		layer.name = "EyeHandLayer"
		layer.layer = 6
		add_child(layer)
		_eye_banner = VBoxContainer.new()
		layer.add_child(_eye_banner)
		_eye_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		_eye_banner.anchor_top = 0.54
		_eye_banner.anchor_bottom = 0.54
		_eye_banner.offset_left = -540
		_eye_banner.offset_right = 540
		_eye_banner.offset_top = 0
		_eye_banner.offset_bottom = 48
		_eye_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_eye_banner.add_theme_constant_override("separation",4)
		_eye_banner_title = Label.new()
		_eye_banner_detail = Label.new()
		for label in [_eye_banner_title,_eye_banner_detail]:
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.add_theme_color_override("font_outline_color",Color(0.01,0.005,0.005))
			label.add_theme_constant_override("outline_size",5)
			_eye_banner.add_child(label)
		_eye_banner_title.add_theme_font_size_override("font_size",19)
		_eye_banner_detail.add_theme_font_size_override("font_size",15)
		_eye_banner_detail.add_theme_color_override("font_color",Color(0.9,0.78,0.63))
	var active := fsm.current_state not in [CombatStateMachine.State.VICTORY,CombatStateMachine.State.DEFEAT]
	_eye_banner.visible = sanity_manager.current_sanity < 50 and active
	if witness:
		_eye_banner.offset_left = -825
		_eye_banner.offset_right = 255
	if sanity_manager.current_sanity >= 25:
		_eye_banner_title.text = "EL OJO OBSERVA"
		_eye_banner_detail.text = "Por debajo de 25 de cordura puede sellar tu mano e imponer una jugada."
	elif sanity_manager.current_sanity > 0:
		_eye_banner_title.text = "EL OJO RECLAMA TU MANO"
		_eye_banner_detail.text = "%d carta sellada · Impulso Ciego al inicio de turno · Vuelve a 25 para romper el sello" % madness_eye.claimed_count()
	else:
		_eye_banner_title.text = "DOMINIO DEL OJO"
		_eye_banner_detail.text = "%d carta sellada · Una jugada impuesta por turno · Vuelve a 25 para romper el sello" % madness_eye.claimed_count()
	_eye_banner_title.add_theme_color_override("font_color",Color(1.0,0.35,0.20) if sanity_manager.current_sanity <= 0 else Color(0.92,0.69,0.35))
	if _eye_action_pending: _eye_banner_detail.text = "La carta marcada será jugada gratis por Impulso Ciego."


func _update_sanity_visuals() -> void:
	if not sanity_manager or not player_visual: return
	
	madness_eye.set_sanity(sanity_manager.current_sanity)
	if not witness and sanity_manager.current_sanity < 50 and fsm.current_state not in [CombatStateMachine.State.VICTORY, CombatStateMachine.State.DEFEAT]:
		madness_eye.show_eye()
	else:
		madness_eye.hide_eye()
	_sync_eye_hand_state()
	var threshold = sanity_manager.get_threshold()
	var color = Color("#C8A84B") # Dorado base
	
	# Valores por defecto del shader
	var ca = 0.0
	var vig = 0.0
	var dist = 0.0
	var tint = 0.0
	
	match threshold:
		SanityManager.Threshold.DORADO:
			color = Color("#C8A84B")
		SanityManager.Threshold.MURMULLOS:
			color = Color.YELLOW
			ca = 0.0003 # Mantener legibles nombres e intenciones
			vig = 0.2  # Antes 0.3
		SanityManager.Threshold.RABIA:
			color = Color.ORANGE_RED
			ca = 0.0005 # Horror sin duplicar cifras de combate
			vig = 0.35 # Antes 0.5
			dist = 0.005 # Antes 0.02 (Mucho más legible)
		SanityManager.Threshold.LOCURA:
			color = Color.DARK_RED
			ca = 0.0008 # Desplazamiento inferior a dos píxeles en 1080p
			vig = 0.5  # Antes 0.7
			dist = 0.012 # Antes 0.05 (Sigue siendo caótico pero legible)
			tint = 0.15 # Antes 0.2
			
	if RunState.letania:
		sanity_rect.visible=threshold>=SanityManager.Threshold.RABIA
		ca*=.4
		dist*=.3
	player_visual.update_sanity_color(color)
	
	# Aplicar al shader con un tween para transición suave
	var tween = create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	
	var current_ca = sanity_material.get_shader_parameter("chromatic_aberration")
	if current_ca == null: current_ca = 0.0
	var current_vig = sanity_material.get_shader_parameter("vignette_intensity")
	if current_vig == null: current_vig = 0.0
	var current_dist = sanity_material.get_shader_parameter("distortion_intensity")
	if current_dist == null: current_dist = 0.0
	var current_murmur = sanity_material.get_shader_parameter("murmur_intensity")
	if current_murmur == null: current_murmur = 0.0
	
	tween.tween_method(func(v): sanity_material.set_shader_parameter("chromatic_aberration", v), 
		current_ca, ca, 1.0)
	tween.tween_method(func(v): sanity_material.set_shader_parameter("vignette_intensity", v), 
		current_vig, vig, 1.0)
	tween.tween_method(func(v): sanity_material.set_shader_parameter("distortion_intensity", v), 
		current_dist, dist, 1.0)
	tween.tween_method(func(v): sanity_material.set_shader_parameter("murmur_intensity", v), 
		current_murmur, tint, 1.0)

# Una voz del lugar ocupa un hueco del repertorio. Misma tirada y misma cadencia.
const ROOM_MURMUR := {
	"palido":"Aún hace guardia. ¿Ante quién?",
	"jauria":"Tres collares. Ningún amo.",
	"capitan":"El espejo se quebró antes del duelo.",
	"bailarin":"El último aplauso vino de un palco vacío.",
	"interprete":"La puerta pronunció mi nombre.",
	"testigo":"Los tres jueces dejaron sus ojos.",
	"segador":"El trigo crece donde faltan nombres.",
	"cosechador":"El trigo crece donde faltan nombres."
}

var murmur_texts: Array[String] = [
	"¿Habéis visto el Signo Amarillo?",
	"La máscara no oculta nada.",
	"Carcosa... sus agujas de pálido oro.",
	"El Rey ya ha llegado.",
	"Las hialades cantan para él.",
	"Hijas de Cassilda...",
	"No mires al lago de Hali.",
	"La canción... es tan hermosa.",
	"Valdris es solo el principio.",
	"Uoht... el devorador de fe."
]

var madness_quotes: Array[String] = [
	"Esa carta... ya no me pertenece.",
	"Las sombras me prohíben tocarla.",
	"El Rey ha reclamado este pensamiento.",
	"Mis dedos... no obedecen.",
	"Hay ojos en el dorso... me miran.",
	"No... todavía no es el momento.",
	"Los hilos están rotos.",
	"Esa no es mi mano... es la suya.",
	"¿Por qué susurra cuando la toco?",
	"Está manchada de oro pálido."
]

func _spawn_random_murmur() -> void:
	var threshold = sanity_manager.get_threshold()
	if threshold < SanityManager.Threshold.MURMULLOS: return
	
	# En Murmullos hay poca probabilidad, en Locura mucha
	var chance = 0.2 if threshold == SanityManager.Threshold.MURMULLOS else (0.5 if threshold == SanityManager.Threshold.RABIA else 0.9)
	if randf() > chance: return
	
	var murmur = Label.new()
	
	# Carcosa Mechanic: 30% chance of symbol instead of text if insane
	if threshold == SanityManager.Threshold.LOCURA and randf() < 0.3:
		murmur.text = UIGlitchHelper.OCCULT_SYMBOLS.pick_random()
		murmur.add_theme_font_size_override("font_size", randi_range(40, 80))
	else:
		murmur.text = murmur_texts.pick_random()
		if turn_count % 2 == 1 and murmur.text == "No mires al lago de Hali.":
			murmur.text = ROOM_MURMUR.get(RunState.current_enemy_path.get_file().get_basename(),murmur.text)
		murmur.add_theme_font_size_override("font_size", randi_range(16, 28))
		
	murmur.modulate.a = 0.0
	
	# Color según intensidad
	var color = Color.WHITE
	if threshold == SanityManager.Threshold.RABIA: color = Color(0.8, 0.7, 1.0) # Violeta pálido
	if threshold == SanityManager.Threshold.LOCURA: color = Color(1.0, 0.5, 0.5) # Rojo pálido
	murmur.modulate = color
	murmur.modulate.a = 0.0
	
	murmur_container.add_child(murmur)
	
	# Posición aleatoria
	var screen_size = get_viewport().get_visible_rect().size
	murmur.global_position = Vector2(
		randf_range(501, screen_size.x - 938) if RunState.letania else randf_range(100, screen_size.x - 400),
		randf_range(348, 531) if RunState.letania else randf_range(100, screen_size.y - 100)
	)
	
	# Animación
	var tween = create_tween()
	var duration = randf_range(2.0, 4.0)
	tween.tween_property(murmur, "modulate:a", randf_range(0.1, 0.4), duration * 0.3)
	tween.parallel().tween_property(murmur, "position:y", murmur.position.y - 50, duration)
	tween.tween_property(murmur, "modulate:a", 0.0, duration * 0.3)
	tween.tween_callback(func():
		if is_instance_valid(murmur):
			murmur.queue_free()
	)

func _apply_powers() -> void:
	var powers_to_keep: Array[Dictionary] = []
	
	# Contar cartas sagradas actualmente en la mano (ignorando las que se están borrando)
	var sacred_count = 0
	for child in combat_ui.hand_container.get_children():
		if child is CardVisual and not child.is_queued_for_deletion():
			if child.card_data.is_sacred():
				sacred_count += 1
			
	for power in active_powers:
		var data = power.data
		
		# Efecto específico: Doctrina Pálida
		if data.block_per_sacred_card > 0:
			var block_gain = sacred_count * data.block_per_sacred_card
			if block_gain > 0:
				player_block += block_gain
				player_visual.update_block(player_block)
				_flash_status("DOCTRINA: +" + str(block_gain) + " BLOQUEO")
		
		# Efecto específico: Regeneración de Cordura (Éxtasis del Luciente)
		if data.sanity_regen_per_turn != 0:
			sanity_manager.change_sanity(data.sanity_regen_per_turn)
			_flash_status("ÉXTASIS: +" + str(data.sanity_regen_per_turn) + " CORDURA")
		
		gain_block(data.block_per_turn)
		player_strength += data.strength_per_turn
		_update_player_status_ui()

		# Decrementar duración
		power.duration -= 1
		if power.duration > 0 or data.block_at_turn_end > 0:
			powers_to_keep.append(power)
		else:
			_flash_status("PODER EXPIRADO: " + data.card_name.to_upper())
			
	active_powers = powers_to_keep

# ─────────────────────────────────────────────────────────────────────────────
# INTRO
# ─────────────────────────────────────────────────────────────────────────────

func _play_combat_intro(e_name: String) -> void:
	is_player_turn = true

	var intro_layer := CanvasLayer.new()
	intro_layer.layer = 100
	add_child(intro_layer)

	var intro_root := Control.new()
	intro_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	intro_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	intro_layer.add_child(intro_root)

	var fade_overlay := ColorRect.new()
	fade_overlay.color = Color.BLACK
	fade_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	intro_root.add_child(fade_overlay)

	var title_panel := PanelContainer.new()
	title_panel.custom_minimum_size = Vector2(500, 80)
	title_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	intro_root.add_child(title_panel)
	title_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 80)
	title_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var title_style := StyleBoxFlat.new()
	title_style.bg_color = Color(0.02, 0.02, 0.02, 0.9)
	title_style.border_width_bottom = 2
	title_style.border_color = Color("#C8A84B")
	title_style.shadow_color = Color(0, 0, 0, 0.5)
	title_style.shadow_size = 15
	title_style.content_margin_left = 30
	title_style.content_margin_right = 30
	title_panel.add_theme_stylebox_override("panel", title_style)
	var title_label := Label.new()
	title_label.text = "𒀭  PRUEBA DE SANGRE  𒀭"
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_label.add_theme_font_size_override("font_size", 32)
	title_label.add_theme_color_override("font_color", Color("#C8A84B"))
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_panel.add_child(title_label)
	title_panel.modulate.a = 0

	var dialogues := {
		"El Cosechador": ["La luz no caerá ante una falsa cosecha.", "...tu sangre... abonará la tierra amarilla..."],
		"Heraldo Menor": ["¡No escucharé las mentiras de Carcosa!", "Las estrellas negras ya han sido trazadas..."],
		"Susurro del Rey": ["¡Mi fe arderá donde tu rey no puede mirar!", "El manto pálido te cubrirá... tarde o temprano..."],
		"La Congregación": ["No debiste venir aquí. No había salida para nosotros.", "...eran cientos... esperaban... ¿qué esperaban?..."]
	}
	var current_dialogue: Array = dialogues.get(e_name, ["La luz no temerá a la oscuridad.", "..."])

	var diag_style := StyleBoxFlat.new()
	diag_style.bg_color = Color(0, 0, 0, 0.6)
	diag_style.border_width_bottom = 1
	diag_style.border_color = Color("#C8A84B", 0.3)
	diag_style.content_margin_left = 12
	diag_style.content_margin_right = 12
	diag_style.content_margin_top = 6
	diag_style.content_margin_bottom = 6
	diag_style.corner_radius_top_left = 8
	diag_style.corner_radius_bottom_right = 8

	var clea_cont := PanelContainer.new()
	clea_cont.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clea_cont.add_theme_stylebox_override("panel", diag_style)
	var clea_lbl := RichTextLabel.new()
	clea_lbl.bbcode_enabled = true
	clea_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clea_lbl.text = "[center][i][font_size=16]%s[/font_size][/i][/center]" % current_dialogue[0]
	clea_lbl.fit_content = true
	clea_lbl.custom_minimum_size = Vector2(280, 0)
	clea_lbl.add_theme_color_override("default_color", Color("#EBC259"))
	clea_cont.add_child(clea_lbl)
	intro_root.add_child(clea_cont)
	clea_cont.position = Vector2(350, 500)
	clea_cont.modulate.a = 0

	var enemy_cont := PanelContainer.new()
	enemy_cont.mouse_filter = Control.MOUSE_FILTER_IGNORE
	enemy_cont.add_theme_stylebox_override("panel", diag_style)
	var enemy_lbl := RichTextLabel.new()
	enemy_lbl.bbcode_enabled = true
	enemy_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	enemy_lbl.text = "[center][i][font_size=16]%s[/font_size][/i][/center]" % current_dialogue[1]
	enemy_lbl.fit_content = true
	enemy_lbl.custom_minimum_size = Vector2(280, 0)
	enemy_lbl.add_theme_color_override("default_color", Color("#A53D3D"))
	enemy_cont.add_child(enemy_lbl)
	intro_root.add_child(enemy_cont)
	enemy_cont.position = Vector2(1250, 450)
	enemy_cont.modulate.a = 0

	var main_tween := create_tween()
	var ui_tween := create_tween()

	_skip_intro_callable = func():
		if main_tween: main_tween.kill()
		if ui_tween: ui_tween.kill()
		if is_instance_valid(intro_layer):
			intro_layer.queue_free()
		_skip_intro_callable = Callable()

	main_tween.tween_property(fade_overlay, "modulate:a", 0.0, 0.8).set_trans(Tween.TRANS_SINE)
	ui_tween.tween_interval(0.4)
	ui_tween.tween_property(title_panel, "modulate:a", 1.0, 0.4)
	ui_tween.tween_interval(0.8)
	ui_tween.tween_property(title_panel, "modulate:a", 0.0, 0.3)
	ui_tween.parallel().tween_property(clea_cont, "modulate:a", 1.0, 0.3)
	ui_tween.parallel().tween_property(enemy_cont, "modulate:a", 1.0, 0.3)
	ui_tween.tween_interval(1.6)
	ui_tween.parallel().tween_property(clea_cont, "modulate:a", 0.0, 0.3)
	ui_tween.parallel().tween_property(enemy_cont, "modulate:a", 0.0, 0.3)
	ui_tween.tween_callback(func(): if _skip_intro_callable.is_valid(): _skip_intro_callable.call())

# ─────────────────────────────────────────────────────────────────────────────
# DEEP SAVE
# ─────────────────────────────────────────────────────────────────────────────

## Serializes the current mid-combat state into RunState.combat_state.
func save_combat_state() -> void:
	var hand_cards: Array[Dictionary] = []
	for child in combat_ui.hand_container.get_children():
		if child is CardVisual and not child.is_leaving and not child.is_queued_for_deletion():
			hand_cards.append({"base": child.base_card_data, "blocked": child.is_madness_blocked})
	var minion_states: Array[Dictionary] = []
	for minion in active_minions:
		if _is_valid_enemy_target(minion):
			minion_states.append(minion.capture_state())
	RunState.player_current_health = player_current_health
	RunState.player_current_sanity = sanity_manager.current_sanity
	RunState.combat_state = {
		"rival_verde": ring.encounter_save() if ring and ring.has_method("encounter_save") else {},
		"lengua": interpreter.snapshot() if interpreter else {},
		"cosecha": harvest.snapshot() if harvest else {},
		"congregacion": coro52.snapshot() if coro52 else {},
		"bailarin": dancer.snapshot() if dancer else {},
		"capitan": captain.snapshot() if captain else {},
		"testigo": witness.snapshot() if witness else {},
		"version": 3 if RunState.letania else 2, "hand": hand_cards,
		"precision":precision.save(), "letania": bv.guardar() if RunState.letania else {},
		"encounter_names": encounter_names.duplicate(), "last_card": last_played_card_name, "last_madness": last_action_was_madness,
		"draw_pile": deck_manager.draw_pile.duplicate(),
		"discard_pile": deck_manager.discard_pile.duplicate(),
		"exhaust_pile": deck_manager.exhaust_pile.duplicate(),
		"player_hp": player_current_health, "player_block": player_block,
		"player_strength": player_strength, "player_vulnerable": player_vulnerable_turns,
		"player_weak": player_weak_turns, "energy": energy, "turn_count": turn_count,
		"cards_played_this_turn": cards_played_this_turn,
		"conviction": is_conviccion_active,
		"sacrifices": sacrifices_played_this_turn, "temporary_strength": temporary_strength,
		"next_attack_discount": next_attack_discount, "next_attack_multiplier": next_attack_multiplier,
		"next_attack_ignores_block": next_attack_ignores_block,
		"active_powers": active_powers.duplicate(true),
		"delayed_effects": delayed_effects.duplicate(true),
		"enemy": enemy.capture_state() if is_instance_valid(enemy) else {},
		"minions": minion_states, "minions_summoned": minions_alive,
		"madness_card_blocked": deck_manager.madness_card_blocked_this_turn,
		"madness_impulse_resolved": madness_impulse_resolved,
		"sanity": sanity_manager.current_sanity
	}

func _connect_minion_signals(minion: EnemyVisual) -> void:
	minion.intent_tooltip_requested.connect(_on_enemy_intent_tooltip.bind(minion))
	minion.tooltip_dismissed.connect(_on_tooltip_dismissed.bind(minion))
	minion.status_tooltip_requested.connect(_on_status_tooltip_requested.bind(minion))
	minion.health_changed.connect(func(hp: int, _maximum: int):
		_refresh_enemy_previews()
		if hp > 0: return
		ProgressionManager.add_stat("enemies_killed", 1)
		RelicManager.call_on_enemy_killed(self)
		_check_victory_condition()
	)

func _inject_combat_state() -> void:
	var cs: Dictionary = RunState.combat_state
	_restoring_snapshot = true
	encounter_names.assign(cs.get("encounter_names", encounter_names))
	last_played_card_name = cs.get("last_card", "")
	last_action_was_madness = cs.get("last_madness", false)
	player_current_health = cs.get("player_hp", player_current_health)
	player_block = cs.get("player_block", 0)
	player_strength = cs.get("player_strength", 0)
	player_vulnerable_turns = cs.get("player_vulnerable", 0)
	player_weak_turns = cs.get("player_weak", 0)
	energy = cs.get("energy", 3)
	turn_count = cs.get("turn_count", 1)
	cards_played_this_turn = cs.get("cards_played_this_turn", 0)
	sacrifices_played_this_turn = cs.get("sacrifices", 0)
	temporary_strength = cs.get("temporary_strength", 0)
	next_attack_discount = cs.get("next_attack_discount", 0)
	next_attack_multiplier = cs.get("next_attack_multiplier", 1)
	next_attack_ignores_block = cs.get("next_attack_ignores_block", false)
	active_powers.assign(cs.get("active_powers", []))
	delayed_effects.assign(cs.get("delayed_effects", []))
	# Restaurar no equivale a perder cordura ni volver a obtener un logro.
	sanity_manager.set_block_signals(true)
	sanity_manager.current_sanity = cs.get("sanity", sanity_manager.current_sanity)
	sanity_manager.set_block_signals(false)
	precision.restore(cs.get("precision",{}))
	if RunState.letania: bv.restaurar(cs.get("letania",{}))
	is_conviccion_active = cs.get("conviction", sanity_manager.get_threshold() == SanityManager.Threshold.DORADO)
	if cs.get("version", 1) >= 2:
		var enemy_state: Dictionary = cs.get("enemy", {})
		if not enemy_state.is_empty():
			enemy.restore_state(enemy_state)
		else:
			enemy.current_health = 0
			enemy.hide()
		for state in cs.get("minions", []):
			var minion: EnemyVisual = enemy_scene.instantiate()
			minion_container.add_child(minion)
			minion.restore_state(state)
			active_minions.append(minion)
			_connect_minion_signals(minion)
		minions_alive = cs.get("minions_summoned", not active_minions.is_empty())
	else:
		# Compatibilidad con partidas anteriores al snapshot v2.
		enemy.current_health = cs.get("enemy_hp", enemy.current_health)
		enemy.block = cs.get("enemy_block", 0)
		enemy.strength = cs.get("enemy_strength", 0)
		enemy.vulnerable_turns = cs.get("enemy_vulnerable", 0)
		enemy.current_intention_index = cs.get("enemy_intention_idx", 0)
		enemy.refresh_display()
	var draw: Array[CardData] = []
	var discard: Array[CardData] = []
	var exhaust: Array[CardData] = []
	for c in cs.get("draw_pile", []):
		if c is CardData: draw.append(c)
	for c in cs.get("discard_pile", []):
		if c is CardData: discard.append(c)
	for c in cs.get("exhaust_pile", []):
		if c is CardData: exhaust.append(c)
	deck_manager.restore_piles(draw, discard, exhaust)
	deck_manager.madness_card_blocked_this_turn = cs.get("madness_card_blocked", false)
	madness_impulse_resolved = cs.get("madness_impulse_resolved", true)
	for entry in cs.get("hand", []):
		var base: CardData = entry if entry is CardData else entry.get("base")
		if base is CardData:
			var card := _add_card_to_hand(base, 0, true)
			card.is_madness_blocked = entry.get("blocked", false) if entry is Dictionary else false
	player_visual.setup(player_max_health, player_current_health, sanity_manager.max_sanity, sanity_manager.current_sanity)
	player_visual.update_block(player_block)
	player_visual.update_passive_icon(sanity_manager.get_threshold())
	_update_energy_ui()
	_update_player_status_ui()
	_update_player_sanity_ui()
	_update_piles_ui()
	_update_turn_ui()
	_update_sanity_visuals()
	_restoring_snapshot = false
	_sync_eye_hand_state()
	fsm.resume_combat()
	if RunState.letania: _update_hand_playability()
	_spawn_relic_bar()

func _has_pending_deaths() -> bool:
	for node in $EnemyContainer.get_children():
		if node is EnemyVisual and node.current_health <= 0 and node.visible:
			return true
	return false

## Saves the current combat state and returns to the main menu.
## Only valid during the player's turn.
func _on_save_and_quit_pressed() -> void:
	if fsm.current_state != CombatStateMachine.State.PLAYER_TURN or _action_in_progress or _eye_action_pending or _has_pending_deaths():
		_flash_status("Espera a que termine la acción para guardar.")
		return

	save_combat_state()
	if RunState.save_run_to_slot(ProgressionManager.current_slot) != OK:
		_flash_status("No se pudo guardar. La partida sigue abierta.")
		return
	ProgressionManager.save_progression()

	Umbral.cross(get_tree(),Umbral.MENU)


signal legado_activado(key:String)
signal vigilia_preparada(activa:bool)

func _spawn_relic_bar(inicio := false) -> void:
	var bar: RelicBar = relic_bar_scene.instantiate()
	bar.name = "RelicBar"
	bar.inicio=inicio
	legado_activado.connect(bar.activar_legado)
	vigilia_preparada.connect(bar.preparar_espuela)
	var layer := CanvasLayer.new()
	layer.name = "RelicBarLayer"
	layer.layer = 10
	add_child(layer)
	var scroll := ScrollContainer.new()
	scroll.theme = RitualDesign.get_theme()
	scroll.position = Vector2(30,81) if RunState.letania else Vector2(60,620)
	scroll.size = Vector2(253,81) if RunState.letania else Vector2(280,150)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layer.add_child(scroll)
	if RunState.letania:
		bar.horizontal_icons=true
		bar.sello_cerrado=bv.relic_uses.has("sello")
		bar.rescoldo_apagado=bv.relic_uses.has("rescoldo_apagado")
		bv.rescoldo_consumido.connect(bar.apagar_rescoldo)
	scroll.add_child(bar)
	if precision.perfect>0 and precision.perfect==turn_count-1 and bv.ataques==0:
		bar.preparar_espuela(true,false)


func _show_pause_menu() -> void:
	_clear_tooltips()
	if is_instance_valid(_pause_menu): return
	var layer := CanvasLayer.new()
	layer.layer = 85
	layer.name = "PauseMenuLayer"
	add_child(layer)
	_pause_menu = layer
	var overlay := ColorRect.new()
	overlay.theme = RitualDesign.get_theme()
	overlay.color = Color(0.025,0.035,0.03,0.94)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(650,0)
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+side,24)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",16)
	margin.add_child(column)
	column.add_child(RitualDesign.label("VALDRIS · UN RESPIRO ENTRE SOMBRAS",14,RitualDesign.GOLD))
	column.add_child(RitualDesign.label("Pausa",40,RitualDesign.IVORY,true))
	var hint := RitualDesign.label("Turno %d · Vida %d/%d · Cordura %d" % [turn_count,player_current_health,player_max_health,sanity_manager.current_sanity],16,RitualDesign.MUTED)
	column.add_child(hint)
	column.add_child(HSeparator.new())
	var resume := RitualChoiceButton.new()
	resume.name = "Resume"
	resume.setup("Continuar", "Vuelve al combate.", "01")
	resume.theme_type_variation = "RitualPrimary"
	resume.pressed.connect(_hide_pause_menu)
	column.add_child(resume)
	var save := RitualChoiceButton.new()
	save.name = "SaveAndQuit"
	save.setup("Guardar y salir", "Conserva esta partida y vuelve al menú.", "02")
	save.pressed.connect(func():
		if not _claim_pause_action(): return
		_hide_pause_menu()
		_on_save_and_quit_pressed()
	)
	column.add_child(save)
	if lesson or RunState.dev_duel:save.hide()
	var quit := RitualChoiceButton.new()
	quit.name = "QuitWithoutSaving"
	if not RunState.bestiario.is_empty(): quit.setup("Volver al bestiario", "Termina el ensayo sin guardar.", "×",true)
	elif RunState.dev_duel:quit.setup("Volver al mapa", "Termina el ensayo sin guardar.", "×",true)
	elif lesson:quit.setup("Salir de la práctica","Volver al menú principal.","×",true)
	else:quit.setup("Salir sin guardar", "Los cambios desde el último guardado se perderán.", "×",true)
	quit.pressed.connect(func():
		if not _claim_pause_action(): return
		if RunState.dev_duel:
			_hide_pause_menu()
			_volver_del_ensayo()
			return
		Umbral.cross(get_tree(),Umbral.MENU)
	)
	column.add_child(quit)
	var trim := RitualOrnament.new()
	trim.compact = true
	panel.add_child(trim)
	resume.grab_focus()

func _claim_pause_action() -> bool:
	if not is_instance_valid(_pause_menu) or _pause_menu.get_meta("action_taken",false): return false
	_pause_menu.set_meta("action_taken",true)
	for button in _pause_menu.find_children("*","Button",true,false): button.disabled = true
	return true

func _hide_pause_menu() -> void:
	if is_instance_valid(_pause_menu):
		_pause_menu.queue_free()
		_pause_menu = null

func _exit_tree() -> void:
	if RunState.practice:RunState.end_practice()
	if RelicManager._combat_node == self: RelicManager.clear_combat_context()
	if AudioManager.current_context in ["combat", "boss", "results", "vals","verde_combate","verde_jefe"]:
		AudioManager.stop_all()
		AudioManager.current_context = ""

func _sync_boss_phase(announce: bool = true) -> void:
	if fsm.current_state in [CombatStateMachine.State.VICTORY,CombatStateMachine.State.DEFEAT]: return
	if not is_instance_valid(enemy) or enemy.current_health <= 0 or enemy.enemy_data.phase_two_health_ratio <= 0: return
	var threshold := enemy.enemy_data.phase_two_health_ratio
	var crossed := float(enemy.current_health)/enemy.enemy_data.max_health <= threshold
	if coro52 and coro52.hard and coro52.captures>=4:crossed=true
	var changed := crossed and not enemy.phase_two_active
	if changed: enemy.activate_phase_two()
	if coro52:
		if changed: coro52.second()
		return
	var desired := "boss" if enemy.phase_two_active else "boss_intro"
	if AudioManager.current_context != desired:
		AudioManager.set_context(desired,changed)
		AudioManager.sync_sanity(sanity_manager.get_threshold(),float(sanity_manager.current_sanity)/maxi(1,sanity_manager.max_sanity))
	if changed and announce:
		log_event("FASE II: LA CONGREGACIÓN SE DESATA. El coro prepara 16 de Escudo e invocación.","ENEMY")
		RunState.record_metric("boss_phase_two")
		_show_boss_phase_banner()

func _show_boss_phase_banner() -> void:
	var panel := PanelContainer.new()
	panel.name = "BossPhaseBanner"
	panel.theme = RitualDesign.get_theme()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$UILayer.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	panel.offset_left = -390;panel.offset_right = 390;panel.offset_top = 114;panel.offset_bottom = 228
	var box := VBoxContainer.new();box.mouse_filter = Control.MOUSE_FILTER_IGNORE;panel.add_child(box)
	var title := RitualDesign.label("FASE II · DESESPERACIÓN",28,RitualDesign.BLOOD,true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;box.add_child(title)
	var text := RitualDesign.label("El coro cambia sus intenciones. La obra continúa.",18,RitualDesign.IVORY)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;box.add_child(text)
	panel.modulate.a = 1
	var tween := create_tween()
	tween.tween_interval(1.4)
	tween.tween_property(panel,"modulate:a",0,.35)
	tween.tween_callback(panel.queue_free)
