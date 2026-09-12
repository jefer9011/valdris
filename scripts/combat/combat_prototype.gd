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

# Multi-enemy support
var active_minions: Array[EnemyVisual] = []
var minions_alive: bool = false

func _show_rescue_summary() -> void:
	if not is_instance_valid(_rescue_summary_node):
		push_warning("CRÍTICO: RescueSummaryUI no encontrado en la escena!")
		return
		
	if not ProgressionManager.session_achievements.is_empty():
		_rescue_summary_node.show_summary(ProgressionManager.session_achievements)
		await _rescue_summary_node.closed
		ProgressionManager.reset_session()

var card_scene = preload("res://scenes/cards/card_visual.tscn")
var targeting_line_scene = preload("res://scenes/ui/targeting_line.tscn")
var tooltip_scene = preload("res://scenes/ui/tooltip.tscn")
var relic_bar_scene = preload("res://scenes/ui/components/relic_bar.tscn")
var enemy_scene = preload("res://scenes/enemies/enemy_visual.tscn")
const PopupType = preload("res://scripts/ui/components/damage_popup.gd").Type

const MAX_HAND_SIZE: int = 10

var targeting_line: TargetingLine
var current_target: Node = null
var active_tooltips: Array[Tooltip] = []
var active_powers: Array[Dictionary] = [] # [{ "data": CardData, "duration": int }]
var delayed_effects: Array[Dictionary] = [] # [{ "type": String, "amount": int, "source": String }]
var current_inspection_index: int = -1
var current_inspection_list: Array[CardData] = []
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

var energy: int = 3
var player_max_health: int = 50
var player_current_health: int = 50
var player_block: int = 0
var player_strength: int = 0
var player_vulnerable_turns: int = 0
var player_weak_turns: int = 0
var turn_count: int = 0
var cards_played_this_turn: int = 0
var sanity_manager: SanityManager
var is_player_turn: bool = true
var is_conviccion_active: bool = false

var status_descriptions: Dictionary = {
	"strength": {
		"title": "FUERZA",
		"desc": "Aumenta el daño de los ataques en %d.",
		"style": Tooltip.Style.MECHANIC
	},
	"vulnerable": {
		"title": "VULNERABLE",
		"desc": "Recibe un 50%% más de daño de los ataques durante %d turnos.",
		"style": Tooltip.Style.STATE
	},
	"weak": {
		"title": "DÉBIL",
		"desc": "Hace un 25%% menos de daño con ataques durante %d turnos.",
		"style": Tooltip.Style.STATE
	},
	"block": {
		"title": "BLOQUEO",
		"desc": "Absorbe %d de daño. Se pierde al inicio del turno.",
		"style": Tooltip.Style.BLOCK
	}
}


var sanity_material: ShaderMaterial
var murmur_timer: Timer

func _ready() -> void:
	_cache_codex_ui()

	# 1. Resolver el enemigo de inmediato para tener sus datos
	var enemy_res: EnemyData = null
	if not RunState.current_enemy_path.is_empty():
		enemy_res = load(RunState.current_enemy_path)
	
	if not enemy_res:
		var enemies_pool: Array[String] = [
			"res://resources/enemies/el_cosechador.tres",
			"res://resources/enemies/heraldo_menor.tres",
			"res://resources/enemies/susurro_del_rey.tres",
			"res://resources/enemies/los_acolitos_divididos.tres",
			"res://resources/enemies/el_escriba_sin_ojos.tres",
			"res://resources/enemies/la_viuda_del_ladrillo.tres"
		]
		enemy_res = load(enemies_pool.pick_random())
		
	var e_name: String = enemy_res.enemy_name if enemy_res else "Ente Desconocido"

	RunState.is_in_combat = true
	var is_restoring: bool = not RunState.combat_state.is_empty()
	if not is_restoring:
		_play_combat_intro(e_name)

	# Inicializar material de shader
	sanity_material = ShaderMaterial.new()
	sanity_material.shader = preload("res://shaders/sanity_effects.gdshader")
	sanity_rect.material = sanity_material
	
	# Inicializar timer de murmullos
	murmur_timer = Timer.new()
	murmur_timer.wait_time = 3.0
	murmur_timer.timeout.connect(_spawn_random_murmur)
	add_child(murmur_timer)
	murmur_timer.start()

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
	
	# Inicializar sistema de cordura
	sanity_manager = SanityManager.new()
	sanity_manager.max_sanity = RunState.player_max_sanity
	sanity_manager.current_sanity = RunState.player_current_sanity
	add_child(sanity_manager)
	RelicManager.set_combat_context(self, sanity_manager)
	
	sanity_manager.sanity_changed.connect(func(val):
		_update_sanity_visuals()
		_update_player_sanity_ui()
		_update_player_status_ui()

		# Lógica para poderes que reaccionan a pérdida de cordura (Fragmento de Carcosa)
		if val < 0:
			for power in active_powers:
				var p_data = power.data
				if p_data.strength_on_sanity_loss > 0:
					player_strength += p_data.strength_on_sanity_loss
					_flash_status("PODER: +" + str(p_data.strength_on_sanity_loss) + " FUERZA")
					_update_player_status_ui()

		# Heartbeat dinámico: aparece al bajar al 40% de cordura
		var pct = float(sanity_manager.current_sanity) / float(sanity_manager.max_sanity)
		if pct < 0.40:
			if not AudioManager.is_loop_active(AudioManager.SFX_HEARTBEAT):
				AudioManager.play_loop(AudioManager.SFX_HEARTBEAT)
			var hb_vol = lerp(-22.0, -10.0, (0.40 - pct) / 0.40)
			AudioManager.update_loop_params(AudioManager.SFX_HEARTBEAT, hb_vol, 1.0)
		else:
			AudioManager.stop_loop(AudioManager.SFX_HEARTBEAT)
	)
	sanity_manager.threshold_changed.connect(func(threshold):
		_update_sanity_visuals()
		player_visual.update_passive_icon(threshold)
		# Mostrar/ocultar ojo de locura
		if threshold == SanityManager.Threshold.LOCURA:
			madness_eye.show_eye()
			# Whispers intensos en Locura
			AudioManager.update_loop_params(AudioManager.MUSIC_WHISPERS, -12.0, 1.0)
		elif threshold == SanityManager.Threshold.RABIA:
			madness_eye.hide_eye()
			# Iniciar capa de susurros suave al entrar en Rabia
			if not AudioManager.is_loop_active(AudioManager.MUSIC_WHISPERS):
				AudioManager.play_loop(AudioManager.MUSIC_WHISPERS)
			AudioManager.update_loop_params(AudioManager.MUSIC_WHISPERS, -25.0, 1.0)
		else:
			madness_eye.hide_eye()
			AudioManager.stop_loop(AudioManager.MUSIC_WHISPERS)
	)
	
	player_visual.passive_tooltip_requested.connect(_on_passive_tooltip_requested)
	combat_ui.deck_viewer_button.pressed.connect(_on_deck_viewer_button_pressed)
	if is_instance_valid(combat_ui.codex_button):
		combat_ui.codex_button.pressed.connect(_on_codex_button_pressed)
	combat_ui.toggle_log_btn.pressed.connect(_on_toggle_log_pressed)
	combat_ui.clear_log_btn.pressed.connect(_on_clear_log_pressed)

	# Instanciar línea de targeting
	targeting_line = targeting_line_scene.instantiate()
	var targeting_layer := CanvasLayer.new()
	targeting_layer.layer = 80
	targeting_layer.add_child(targeting_line)
	add_child(targeting_layer)

	# FSM + deck: normal start or restore from save
	fsm.setup(self)
	if is_restoring:
		_inject_combat_state()
	else:
		player_visual.setup(player_max_health, player_current_health, sanity_manager.max_sanity, sanity_manager.current_sanity)
		player_visual.update_passive_icon(sanity_manager.get_threshold())
		# Mostrar ojo si empieza en locura
		if sanity_manager.get_threshold() == SanityManager.Threshold.LOCURA:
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
		fsm.start_combat()
		RelicManager.call_on_combat_start(self)
		_spawn_relic_bar()
	
	# Conexiones
	combat_ui.turn_button.pressed.connect(_on_end_turn_pressed)
	enemy.intent_tooltip_requested.connect(_on_enemy_intent_tooltip)
	enemy.tooltip_dismissed.connect(_on_card_tooltip_dismissed)
	enemy.status_tooltip_requested.connect(_on_status_tooltip_requested)
	enemy.death.connect(func(): 
		ProgressionManager.add_stat("enemies_killed", 1)
		RelicManager.call_on_enemy_killed(self)
		_check_victory_condition()
	)

	player_visual.status_tooltip_requested.connect(_on_status_tooltip_requested)
	player_visual.tooltip_dismissed.connect(_on_card_tooltip_dismissed)
	
	# Conexiones del Handler de Efectos
	effect_handler.effect_logged.connect(log_event)
	effect_handler.status_flashed.connect(_flash_status)
	effect_handler.player_defeated.connect(_on_defeat)
	
	# Conexiones del DeckManager
	deck_manager.pile_counts_changed.connect(combat_ui.update_pile_counts)
	deck_manager.card_drawn.connect(_on_card_drawn)
	deck_manager.shuffle_started.connect(_on_shuffle_started)

	# Click en el overlay para cerrarlo
	combat_ui.detail_overlay.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.pressed:
			if event.button_index == MOUSE_BUTTON_LEFT:
				_hide_card_detail()
	)

	combat_ui.detail_prev_btn.pressed.connect(_on_detail_prev_pressed)
	combat_ui.detail_next_btn.pressed.connect(_on_detail_next_pressed)
	# Resultados
	results_ui.continue_pressed.connect(_on_victory_continue)
	results_ui.restart_pressed.connect(_on_defeat_restart)
	results_ui.reward_selected.connect(_on_reward_selected)
	results_ui.relic_reward_selected.connect(_on_relic_reward_selected)
	results_ui.skip_pressed.connect(_on_victory_continue)
	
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

	# Asegurar que la música esté sonando (por si se entra directo a combate sin pasar por el menú)
	if not AudioManager.is_loop_active(AudioManager.MUSIC_COMBAT):
		AudioManager.play_loop(AudioManager.MUSIC_COMBAT)
	# Sting de intro para el boss
	if RunState.current_enemy_path.contains("la_congregacion"):
		AudioManager.play(AudioManager.SFX_BOSS_INTRO)

func _on_codex_button_pressed() -> void:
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

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if is_instance_valid(_pause_menu) and _pause_menu.visible:
			_hide_pause_menu()
		elif combat_ui.detail_overlay.visible:
			_hide_card_detail()
		else:
			_show_pause_menu()
		return

	if not combat_ui.detail_overlay.visible: return

	if event.is_action_pressed("ui_left"):
		_on_detail_prev_pressed()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_right"):
		_on_detail_next_pressed()
		get_viewport().set_input_as_handled()

func _on_detail_prev_pressed() -> void:
	if current_inspection_list.is_empty(): return
	current_inspection_index = (current_inspection_index - 1 + current_inspection_list.size()) % current_inspection_list.size()
	_update_detail_card(current_inspection_list[current_inspection_index])

func _on_detail_next_pressed() -> void:
	if current_inspection_list.is_empty(): return
	current_inspection_index = (current_inspection_index + 1) % current_inspection_list.size()
	_update_detail_card(current_inspection_list[current_inspection_index])

func _get_current_hand_data() -> Array[CardData]:
	var data_list: Array[CardData] = []
	for child in combat_ui.hand_container.get_children():
		if child is CardVisual and not child.is_queued_for_deletion():
			data_list.append(child.card_data)
	return data_list

func _show_card_detail(card_node: CardVisual) -> void:
	# Determinar la lista de inspección (Mano o Recompensas)
	if results_ui.visible:
		current_inspection_list = []
		for child in results_ui.cards_container.get_children():
			if child is CardVisual: current_inspection_list.append(child.card_data)
	else:
		current_inspection_list = _get_current_hand_data()

	current_inspection_index = current_inspection_list.find(card_node.card_data)

	# Mostrar el overlay
	combat_ui.detail_overlay.visible = true
	_update_detail_card(card_node.card_data, card_node.is_madness_blocked)

	# Animación de entrada
	combat_ui.detail_overlay.modulate.a = 0
	var tween = create_tween()
	tween.tween_property(combat_ui.detail_overlay, "modulate:a", 1.0, 0.2)

func _update_detail_card(data: CardData, is_blocked: bool = false) -> void:
	# Limpiar hijos previos del contenedor de detalle
	var container = combat_ui.detail_overlay.get_node("CenterContainer")
	for child in container.get_children():
		child.queue_free()

	# Instanciar copia en modo detalle
	var detail_card = card_scene.instantiate()
	container.add_child(detail_card)
	detail_card.card_data = data
	detail_card.view_mode = CardVisual.ViewMode.DETAIL
	# Sincronizar todos los valores dinámicos para que el zoom coincida con la mano
	detail_card.current_strength = player_strength
	detail_card.update_sanity_values(sanity_manager.current_sanity, sanity_manager.get_threshold())
	detail_card.is_madness_blocked = is_blocked

	# Actualizar visibilidad de flechas según el tamaño de la lista actual
	var list_size = current_inspection_list.size()
	combat_ui.detail_prev_btn.visible = list_size > 1
	combat_ui.detail_next_btn.visible = list_size > 1

func _hide_card_detail() -> void:
	var tween = create_tween()
	tween.tween_property(combat_ui.detail_overlay, "modulate:a", 0.0, 0.2)
	tween.tween_callback(func(): 
		combat_ui.detail_overlay.visible = false
		# Limpiar la carta de detalle para detener audio
		var container = combat_ui.detail_overlay.get_node("CenterContainer")
		for child in container.get_children():
			child.queue_free()
	)

func _on_defeat() -> void:
	fsm.change_state(CombatStateMachine.State.DEFEAT)

func _on_reward_selected(card: CardData) -> void:
	RunState.current_deck.append(card)
	_flash_status("CARTA AÑADIDA: " + card.card_name.to_upper())

func _on_relic_reward_selected(relic: RelicData) -> void:
	RelicManager.add_relic(relic)
	log_event("Reliquia obtenida: " + relic.relic_name, "RELIC")
	_flash_status("RELIQUIA RECOGIDA: " + relic.relic_name.to_upper())

func _on_victory_continue() -> void:
	var is_final_victory = false
	var is_elite = RunState.last_combat_was_elite
	var is_boss = RunState.last_combat_was_boss
	
	if RunState.current_map and RunState.last_visited_node_idx != -1:
		var current_node = RunState.current_map.nodes[RunState.last_visited_node_idx]
		if current_node.type == MapNodeData.NodeType.BOSS:
			is_final_victory = true
		elif current_node.type == MapNodeData.NodeType.ELITE:
			is_elite = true
	
	if is_final_victory:
		ProgressionManager.add_stat("runs_completed", 1)
		ProgressionManager.finalize_run()
		
		if not ProgressionManager.session_achievements.is_empty():
			await _show_rescue_summary()
		
		RunState.reset_run_state()
		get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
	else:
		# Continuar partida normal: ir al mapa
		RunState.player_current_health = player_current_health
		RunState.player_current_sanity = sanity_manager.current_sanity
		RunState.is_in_combat = false
		RunState.combat_state = {}
		
		# Si fue élite o jefe, el mapa debe mostrar el modal de reliquias
		# Pasamos la información via RunState
		RunState.last_combat_was_elite = is_elite
		RunState.last_combat_was_boss = is_boss
		
		get_tree().change_scene_to_file("res://scenes/map/map.tscn")

func _on_defeat_restart() -> void:
	ProgressionManager.add_stat("runs_failed", 1)
	ProgressionManager.finalize_run()

	if not ProgressionManager.session_achievements.is_empty():
		await _show_rescue_summary()

	RunState.reset_run_state()
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
func draw_cards(count: int) -> void:
	var is_locura = sanity_manager.get_threshold() == SanityManager.Threshold.LOCURA
	await deck_manager.draw_cards(count, combat_ui.hand_container.get_child_count(), is_locura)

	_update_piles_ui()
	_update_hand_playability()

func _on_card_drawn(card_data: CardData, index: int, is_blocked: bool) -> void:
	AudioManager.play("card_draw")
	var card_inst = _add_card_to_hand(card_data, index)
	if not is_instance_valid(card_inst):
		return

	if is_blocked:
		card_inst.is_madness_blocked = true
		_flash_status("LOCURA: UNA CARTA HA SIDO BLOQUEADA")

func _on_shuffle_started() -> void:
	await _animate_shuffle()

func _animate_shuffle() -> void:
	var discard_pos = combat_ui.discard_pile_container.global_position + combat_ui.discard_pile_container.size / 2
	var draw_pos = combat_ui.draw_pile_container.global_position + combat_ui.draw_pile_container.size / 2

	# Crear cartas temporales volando del descarte al mazo
	for i in range(min(deck_manager.discard_pile.size(), 8)):
		var temp_card = ColorRect.new()
		temp_card.size = Vector2(40, 60) # Cartas pequeñas
		temp_card.color = Color(0.784, 0.659, 0.294, 0.8) # Dorado Clea
		$DistortedUILayer/DistortedUI.add_child(temp_card)
		temp_card.global_position = discard_pos - temp_card.size / 2

		var tween = create_tween().set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_QUAD)
		tween.tween_interval(i * 0.05)
		# Trayectoria curva (subiendo un poco)
		var mid_point = (discard_pos + draw_pos) / 2 + Vector2(0, -150)
		tween.tween_property(temp_card, "global_position", mid_point, 0.2)
		tween.tween_property(temp_card, "global_position", draw_pos - temp_card.size / 2, 0.2)
		tween.parallel().tween_property(temp_card, "rotation", PI * 2, 0.4)
		tween.tween_callback(func():
			if is_instance_valid(temp_card):
				temp_card.queue_free()
		)

	await get_tree().create_timer(0.6).timeout

@warning_ignore("unused_parameter")
func _add_card_to_hand(card_data: CardData, index: int = 0, is_restoring: bool = false) -> CardVisual:
	if not is_instance_valid(card_data):
		push_warning("Intento de añadir una carta inválida a la mano.")
		return null

	var card_inst = card_scene.instantiate()

	# Estado dinámico que no depende de nodos internos.
	card_inst.current_strength = player_strength
	# Establecer estado inicial ANTES de añadir al árbol para que HandManager anime desde aquí
	card_inst.scale = Vector2.ZERO
	card_inst.modulate.a = 0.0
	card_inst.is_locked = true
	
	# Añadir al contenedor (esto dispara reorganize_hand en HandManager)
	combat_ui.hand_container.add_child(card_inst)

	# Inyectar datos después de entrar al árbol: aquí los @onready del CardVisual ya existen.
	card_inst.card_data = card_data
	card_inst.update_sanity_values(sanity_manager.current_sanity, sanity_manager.get_threshold())

	if not is_restoring:
		# Posición inicial: el mazo de robo (solo si no estamos restaurando)
		var draw_pos = combat_ui.draw_pile_container.global_position + combat_ui.draw_pile_container.size / 2
		# Restamos la mitad del tamaño escalado (275x385 / 2 = 137, 192)
		card_inst.global_position = draw_pos - Vector2(137, 192)
	else:
		# Si restauramos, que aparezcan desde el centro de la mano para un efecto más limpio
		card_inst.global_position = combat_ui.hand_container.global_position - Vector2(137, 192)
	
	# Asegurar que los visuales se actualicen (ahora que está en el árbol)
	card_inst._update_visuals()

	# Conectar señales
	card_inst.targeting_started.connect(_on_card_targeting_started)
	card_inst.targeting_ended.connect(_on_card_targeting_ended)
	card_inst.flavor_tooltip_requested.connect(_on_card_tooltip_requested.bind(card_inst))
	card_inst.tooltip_dismissed.connect(_on_card_tooltip_dismissed)
	card_inst.inspection_requested.connect(_show_card_detail)
	card_inst.blocked_interaction_requested.connect(_on_blocked_card_interacted)

	return card_inst

func _on_blocked_card_interacted() -> void:
	_flash_status(madness_quotes.pick_random())

func discard_hand() -> void:
	AudioManager.play("card_discard")
	# Mover todas las cartas de la mano al descarte con animación secuencial
	var cards = combat_ui.hand_container.get_children().filter(func(c): return c is CardVisual and not c.is_queued_for_deletion())
	# Invertir el orden para que salgan de derecha a izquierda
	cards.reverse()

	var discard_pos = combat_ui.discard_pile_container.global_position + combat_ui.discard_pile_container.size / 2

	for i in range(cards.size()):
		var card = cards[i]
		card.is_leaving = true
		# Usar base_card_data para que siempre vuelva la versión original al mazo
		deck_manager.discard_card(card.base_card_data if card.base_card_data else card.card_data)

		# Animación de salida secuencial
		var tween = create_tween().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		var target_global_pos = discard_pos - card.size / 2

		tween.parallel().tween_property(card, "global_position", target_global_pos, 0.4)
		tween.parallel().tween_property(card, "rotation", card.rotation + PI * 0.5, 0.4)
		tween.parallel().tween_property(card, "scale", Vector2.ZERO, 0.4)
		tween.parallel().tween_property(card, "modulate:a", 0.0, 0.3)

		tween.tween_callback(func():
			if is_instance_valid(card):
				card.queue_free()
		)

		# Pequeña pausa entre cada carta
		await get_tree().create_timer(0.08).timeout

	if not cards.is_empty():
		await get_tree().create_timer(0.3).timeout

	_update_piles_ui()
func _on_card_tooltip_requested(text: String, _source: String, _width: float, card_node: CardVisual) -> void:
	_clear_tooltips()
	
	# 1. Añadimos Keywords y Mecánicas PRIMERO
	var data = card_node.card_data
	
	if data.block > 0:
		_add_tooltip("BLOQUEO", "Absorbe el daño recibido. Se pierde al inicio de tu siguiente turno.", Tooltip.Style.BLOCK, card_node)
		
	if data.is_sacred():
		_add_tooltip("SAGRADO", "Esta carta resuena con la fe de Clea. Activa sinergias sagradas.", Tooltip.Style.MECHANIC, card_node)
		
	if data.has_tag("exhaust"):
		_add_tooltip("EXHAUST", "Esta carta se elimina del mazo tras usarse en este combate.", Tooltip.Style.MECHANIC, card_node)

	if data.rarity == CardData.Rarity.LEGENDARY:
		_add_tooltip("LEGENDARIA", "Carta de poder absoluto. Marcada por el Signo Amarillo.", Tooltip.Style.STATE, card_node)
	
	# 2. Añadimos el Tooltip de Lore AL FINAL
	_add_tooltip("LORE", text, Tooltip.Style.LORE, card_node)

func _on_enemy_intent_tooltip(text: String) -> void:
	_clear_tooltips()
	var parts = text.split(": ")
	if parts.size() >= 2:
		# Si la intención hace daño o aplica vulnerable, podrías añadir tooltips extra aquí
		_add_tooltip(parts[0], parts[1], Tooltip.Style.STATE, enemy)

func _on_status_tooltip_requested(type: String, value: int, pos: Vector2) -> void:
	if not status_descriptions.has(type): return
	_clear_tooltips()
	
	var data = status_descriptions[type]
	var content = data.desc % value
	
	# Usamos un tooltip temporal con posición absoluta
	var tt = tooltip_scene.instantiate()
	combat_ui.tooltip_layer.add_child(tt)
	tt.display(data.title, content, pos, data.style, false)
	active_tooltips.append(tt)

func _add_tooltip(title: String, content: String, style: Tooltip.Style, anchor_node: Control) -> void:
	var tt = tooltip_scene.instantiate()
	combat_ui.tooltip_layer.add_child(tt)
	
	var anchor_pos = anchor_node.global_position
	var anchor_size = anchor_node.size
	var y_offset_anim = 0.0
	
	if anchor_node is CardVisual and anchor_node.has_node("VisualRoot"):
		y_offset_anim = anchor_node.get_node("VisualRoot").position.y
	
	var is_left = anchor_pos.x > get_viewport_rect().size.x / 2
	
	# Offset vertical acumulado para múltiples tooltips
	var offset_y = 0
	for prev_tt in active_tooltips:
		offset_y += prev_tt.get_combined_minimum_size().y + 6
	
	var target_pos = Vector2.ZERO
	var base_y = anchor_pos.y + y_offset_anim
	
	var tooltip_width = tt.custom_minimum_size.x
	if is_left:
		# Lado izquierdo: cerca de la carta
		target_pos = Vector2(anchor_pos.x - tooltip_width - 10, base_y + offset_y)
	else:
		# Lado derecho: cerca de la carta
		target_pos = Vector2(anchor_pos.x + anchor_size.x + 10, base_y + offset_y)
	
	active_tooltips.append(tt)
	tt.display(title, content, target_pos, style, is_left)

func _on_card_tooltip_dismissed() -> void:
	_clear_tooltips()

func _clear_tooltips() -> void:
	for tt in active_tooltips:
		if is_instance_valid(tt):
			tt.queue_free()
	active_tooltips.clear()

func _process(_delta: float) -> void:
	pass # Ya no seguimos al ratón

func _update_energy_ui() -> void:
	combat_ui.update_energy(energy, 3)
	_update_hand_playability()

func _update_hand_playability() -> void:
	for child in combat_ui.hand_container.get_children():
		if child is CardVisual and not child.is_queued_for_deletion():
			var data = child.card_data
			if not is_instance_valid(data):
				child.set_playable(false)
				child.set_conviction_discount(false)
				continue

			var actual_cost = data.energy_cost
			var has_conviction_discount := false
			
			# Tener en cuenta el descuento de Convicción para la primera carta del turno
			if cards_played_this_turn == 0 and is_conviccion_active:
				actual_cost = max(0, actual_cost - 1)
				has_conviction_discount = actual_cost < data.energy_cost
			
			child.set_playable(energy >= actual_cost)
			child.set_conviction_discount(has_conviction_discount, actual_cost)

func _update_piles_ui() -> void:
	combat_ui.update_pile_counts(deck_manager.draw_pile.size(), deck_manager.discard_pile.size())

func _update_turn_ui() -> void:
	if combat_ui.turn_button:
		combat_ui.turn_button.text = "TERMINAR TURNO (" + str(turn_count) + ")"

func _update_player_status_ui() -> void:
	if player_visual.has_method("update_statuses"):
		player_visual.update_statuses(player_strength, player_vulnerable_turns, player_weak_turns)

	# Actualizar todas las cartas en mano con los nuevos valores
	for card in combat_ui.hand_container.get_children():
		if card is CardVisual:
			card.current_strength = player_strength
			card.update_sanity_values(sanity_manager.current_sanity, sanity_manager.get_threshold())
			card._update_visuals()

func _update_player_sanity_ui() -> void:
	player_visual.update_sanity(sanity_manager.current_sanity)

func _on_card_targeting_started(card_node: CardVisual) -> void:

	if not is_player_turn: return
	
	card_node.set_targeting_active(true)
		
	targeting_line.start_targeting(card_node.get_targeting_origin(), _get_target_validator(card_node.card_data))

func _on_card_targeting_ended(card_node: CardVisual) -> void:
	card_node.set_targeting_active(false)
	var data = card_node.card_data
	var invalid_drop := targeting_line.is_over_invalid_target()
	var target = targeting_line.stop_targeting()
	
	# Si la carta es AUTO-TARGET (SELF), y no hay objetivo seleccionado, 
	# o el objetivo es el campo, la jugamos igual sobre Clea.
	if data.targeting_mode == CardData.TargetingMode.SELF:
		if invalid_drop:
			card_node.shake()
			_flash_status("OBJETIVO INVÁLIDO")
			return
		play_card(card_node, player_visual)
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
				return _is_valid_enemy_target(candidate)
			_:
				return false

func play_card(card_node: CardVisual, target: Node = null, is_free: bool = false) -> void:
	# Interrumpir intro si sigue activa
	if _skip_intro_callable.is_valid():
		_skip_intro_callable.call()

	var data = card_node.card_data
	AudioManager.play("card_play")
	log_event("Jugada: " + data.card_name, "PLAY")
	
	if data.is_sacred():
		ProgressionManager.add_stat("sacred_cards_played", 1)
	
	# Aplicar descuento de Convicción si es la primera carta
	var actual_cost = data.energy_cost
	if not is_free:
		if cards_played_this_turn == 0 and is_conviccion_active:
			actual_cost = max(0, actual_cost - 1)
			if actual_cost < data.energy_cost:
				_flash_status("¡CONVICCIÓN: -1 ENERGÍA!")
		
		if energy < actual_cost:
			_flash_status("¡SIN ENERGÍA!")
			return
			
		energy -= actual_cost
	else:
		actual_cost = 0
	
	_update_energy_ui()
	
	# 1. Aplicar efectos a enemigos (Daño principalmente)
	if data.is_aoe or data.targeting_mode == CardData.TargetingMode.ALL_ENEMIES:
		for enemy_node in $EnemyContainer.get_children():
			if _is_valid_enemy_target(enemy_node):
				_apply_card_effects(data, enemy_node)
	elif data.targeting_mode == CardData.TargetingMode.SINGLE_ENEMY:
		var final_target = target
		# Si es un juego automático por Locura y no hay target, elegimos el primero disponible
		if is_free and final_target == null:
			var enemies = $EnemyContainer.get_children().filter(func(node): return _is_valid_enemy_target(node))
			if not enemies.is_empty():
				final_target = enemies[0]

		if _is_valid_enemy_target(final_target):
			_apply_card_effects(data, final_target)
		elif not is_free:
			# Solo devolvemos energía si no era un juego gratuito
			energy += actual_cost
			_update_energy_ui()
			return

	# 2. Aplicar efectos al jugador (Bloqueo, Robo, Cordura, Poderes)
	# Siempre llamamos con player_visual para los efectos de 'self'
	_apply_card_effects(data, player_visual)
	
	cards_played_this_turn += 1
	RelicManager.call_on_card_played(self, data)
	_update_hand_playability()
		
	# Gestión de pilas — siempre usar la versión base para que no se filtren
	# transformaciones al mazo de descarte/exhaust
	var base = card_node.base_card_data if card_node.base_card_data else data
	if data.is_exhaust():
		deck_manager.exhaust_card(base)
	else:
		deck_manager.discard_card(base)
	
	# Animación de jugar carta
	card_node.is_leaving = true
	var tween = create_tween()
	tween.tween_property(card_node, "modulate:a", 0.0, 0.2)
	tween.parallel().tween_property(card_node, "scale", Vector2(1.2, 1.2), 0.2)
	tween.tween_callback(func():
		if is_instance_valid(card_node):
			card_node.queue_free()
	)

func _apply_card_effects(data: CardData, target: Object) -> void:
	await effect_handler.apply_effects(data, target, self)

func _is_valid_enemy_target(target: Object) -> bool:
	return is_instance_valid(target) and target is EnemyVisual and not target.is_queued_for_deletion()

func _start_player_turn_logic() -> void:
	turn_count += 1
	log_event("--- TURNO %d (JUGADOR) ---" % turn_count, "INFO")
	_update_turn_ui()

	energy = 3
	deck_manager.reset_turn_state()

	# Procesar poderes al inicio del turno
	var draw_bonus = 0
	for power in active_powers:
		var p_data = power.data
		if p_data.draw_per_turn > 0:
			draw_bonus += p_data.draw_per_turn

	if draw_bonus > 0:
		_flash_status("PODER: +" + str(draw_bonus) + " CARTAS")

	if player_vulnerable_turns > 0:
		player_vulnerable_turns -= 1
	
	if player_weak_turns > 0:
		player_weak_turns -= 1

	# El bloqueo se pierde al inicio del turno
	player_block = 0
	player_visual.update_block(player_block)

	# Aplicar efectos retrasados (ej: Guardia de Zigurats da bloqueo al inicio del turno)
	for effect in delayed_effects:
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
	RelicManager.call_on_player_turn_start(self)

	_update_energy_ui()
	await draw_cards(5 + draw_bonus)

	# Determinar si Convicción está activa para este turno
	var threshold = sanity_manager.get_threshold()
	if threshold == SanityManager.Threshold.DORADO:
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
	if threshold == SanityManager.Threshold.LOCURA:
		await get_tree().create_timer(0.6).timeout # Esperar a que las cartas se posicionen
		_play_random_card_free()

func _start_enemy_turn_logic() -> void:
	if is_instance_valid(enemy) and enemy.current_health > 0:
		combat_ui.set_status_text("TURNO DE " + enemy.enemy_data.enemy_name.to_upper() + "...")
	else:
		combat_ui.set_status_text("TURNO DE LOS ESBIRROS...")
	
	# Efectos de fin de turno del jugador (Rabia)
	if sanity_manager.get_threshold() <= SanityManager.Threshold.RABIA:
		player_strength += 1
		_flash_status("¡RABIA: +1 FUERZA!")
	
	# Pausa táctica
	await get_tree().create_timer(1.0).timeout

func _execute_enemy_turn_logic() -> void:
	# 1. Ejecutar intención del Boss (si está vivo y no fue liberado)
	if is_instance_valid(enemy) and enemy.current_health > 0:
		var intent = enemy.enemy_data.get_intention(enemy.current_intention_index)
		var e_name = enemy.enemy_data.enemy_name.to_upper()
		log_event(e_name + " intenta: " + intent.name.to_upper(), "ENEMY")

		# Fase 2 check (Desesperación)
		var boss_hp_ratio = float(enemy.current_health) / float(enemy.enemy_data.max_health)
		var phase_multiplier = 1.0
		if boss_hp_ratio <= 0.5:
			phase_multiplier = 1.5 # +50% daño/sanity en fase 2

		_execute_enemy_action(enemy, intent, phase_multiplier)
		enemy.advance_turn()
		await get_tree().create_timer(0.5).timeout

	# 2. Ejecutar acciones de Minions
	for minion in active_minions:
		if not is_instance_valid(minion) or minion.current_health <= 0:
			continue
		
		var m_intent = minion.enemy_data.get_intention(0) # Ataque fijo
		log_event(minion.enemy_data.enemy_name.to_upper() + " intenta: " + m_intent.name.to_upper(), "ENEMY")
		
		var boss_hp_ratio = float(enemy.current_health) / float(enemy.enemy_data.max_health) if (is_instance_valid(enemy) and enemy.current_health > 0) else 0.0
		var m_phase_mult = 1.3 if boss_hp_ratio <= 0.5 else 1.0 # Minions más agresivos en fase 2
		_execute_enemy_action(minion, m_intent, m_phase_mult)
		
		minion.advance_turn()
		await get_tree().create_timer(0.3).timeout

	# 3. Verificar muerte del jugador
	if player_current_health <= 0:
		fsm.change_state(CombatStateMachine.State.DEFEAT)
		return

func _execute_enemy_action(source: EnemyVisual, intent: Dictionary, mult: float = 1.0) -> void:
	var src_name = source.enemy_data.enemy_name.to_upper()
	
	match intent.type:
		"ATTACK", "ATTACK_DEBUFF":
			source.play_attack()
			await get_tree().create_timer(0.15).timeout

			var base_damage = int(intent.value * mult)
			var incoming_damage = base_damage + source.strength
			if source.weak_turns > 0:
				incoming_damage = int(incoming_damage * 0.75)
			if player_vulnerable_turns > 0:
				incoming_damage = int(incoming_damage * 1.5)

			var blocked = min(player_block, incoming_damage)
			var actual_damage = incoming_damage - blocked

			player_block -= blocked
			player_current_health = max(0, player_current_health - actual_damage)

			player_visual.update_health(player_current_health)
			player_visual.update_block(player_block)

			if blocked > 0:
				player_visual.spawn_popup(blocked, PopupType.BLOCK)
				AudioManager.play("shield_block")
			if actual_damage > 0:
				player_visual.play_hurt()
				player_visual.spawn_popup(actual_damage, PopupType.DAMAGE)
				AudioManager.play("player_hit")
				log_event("Recibiste %d de DAÑO" % actual_damage, "DAMAGE")

			# Debuffs opcionales data-driven: cualquier ataque puede llevar
			# campos "vulnerable" / "weak" sin hardcodear nombres de intención.
			var vul := int(intent.get("vulnerable", 0))
			var wk := int(intent.get("weak", 0))
			if vul > 0:
				player_vulnerable_turns += vul
				log_event("¡Eres VULNERABLE! (%d turnos)" % vul, "DAMAGE")
			if wk > 0:
				player_weak_turns += wk
				log_event("¡Eres DÉBIL! (%d turnos)" % wk, "DAMAGE")
			if vul > 0 or wk > 0:
				_flash_status("¡DEBILITADO!")
				_update_player_status_ui()

			_flash_status("¡" + src_name + " ATACA!")

		"ATTACK_IGNORE_BLOCK":
			# Ataque que ignora bloqueo completamente
			source.play_attack()
			await get_tree().create_timer(0.15).timeout

			var base_damage = int(intent.value * mult)
			var incoming_damage = base_damage + source.strength
			if source.weak_turns > 0:
				incoming_damage = int(incoming_damage * 0.75)

			player_current_health = max(0, player_current_health - incoming_damage)
			player_visual.update_health(player_current_health)
			player_visual.update_block(player_block)

			player_visual.play_hurt()
			player_visual.spawn_popup(incoming_damage, PopupType.DAMAGE)
			AudioManager.play("player_hit")
			log_event("¡SE PULTAR! %d de DAÑO IGNORANDO ESCUDO" % incoming_damage, "DAMAGE")
			_flash_status("¡" + src_name + " TE SEPULTA!")

		"SANITY_ATTACK", "SANITY_DAMAGE":
			source.play_attack()
			await get_tree().create_timer(0.2).timeout
			var sanity_damage = int(intent.value * mult)
			sanity_manager.change_sanity(-sanity_damage)
			player_visual.spawn_popup(sanity_damage, PopupType.SANITY)
			AudioManager.play(AudioManager.SFX_SANITY_HIT)
			_flash_status("¡MURMULLOS DE " + src_name + "!")
			log_event("Perdiste %d de CORDURA" % sanity_damage, "SANITY")

			# Débil opcional data-driven (campo "weak" en la intención)
			var wk := int(intent.get("weak", 0))
			if wk > 0:
				player_weak_turns += wk
				_flash_status("¡DÉBIL!")
				log_event("¡Eres DÉBIL! (%d turnos)" % wk, "DAMAGE")
				player_visual.spawn_popup(wk, PopupType.BUFF)
				_update_player_status_ui()

		"DEBUFF":
			source.play_attack()
			await get_tree().create_timer(0.2).timeout
			# Generalizado: value = turnos de Vulnerable (antes solo "Atar" funcionaba)
			player_vulnerable_turns += int(intent.value)
			_flash_status("¡VULNERABLE!")
			log_event("¡Eres VULNERABLE! (%d turnos)" % int(intent.value), "DAMAGE")
			player_visual.spawn_popup(int(intent.value), PopupType.BUFF)
			_update_player_status_ui()

		"DEBUFF_WEAK":
			source.play_attack()
			await get_tree().create_timer(0.2).timeout
			player_weak_turns += intent.value
			_flash_status("¡DÉBIL!")
			player_visual.spawn_popup(intent.value, PopupType.BUFF)
			_update_player_status_ui()

		"BUFF":
			source.play_buff()
			source.apply_strength(intent.value)
			source.spawn_popup(intent.value, PopupType.BUFF)
			_flash_status(src_name + " SE FORTALECE")
			log_event(src_name + " ganó %d de FUERZA" % intent.value, "ENEMY")

		"BLOCK":
			source.play_buff()
			source.set_block(intent.value)
			source.spawn_popup(intent.value, PopupType.BLOCK)
			_flash_status(src_name + " SE DEFIENDE")
			log_event(src_name + " ganó %d de BLOQUEO" % intent.value, "ENEMY")

		"SUMMON_AND_BLOCK":
			source.play_buff()
			if not minions_alive:
				_spawn_minions()
			source.set_block(intent.value)
			source.spawn_popup(intent.value, PopupType.BLOCK)
			_flash_status(src_name + " SE CONGREGA")
			log_event(src_name + " ganó %d de BLOQUEO" % intent.value, "ENEMY")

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
		
		m_visual.death.connect(func():
			ProgressionManager.add_stat("enemies_killed", 1)
			RelicManager.call_on_enemy_killed(self)
			_check_victory_condition()
		)
		
		log_event(m_res.enemy_name + " aparece", "ENEMY")

func _check_victory_condition() -> void:
	if _check_all_enemies_dead():
		fsm.change_state(CombatStateMachine.State.VICTORY)

func _check_all_enemies_dead() -> bool:
	if is_instance_valid(enemy) and enemy.current_health > 0:
		return false
	for m in active_minions:
		if is_instance_valid(m) and m.current_health > 0:
			return false
	return true

func _on_victory_logic() -> void:
	AudioManager.play("victory")
	# Verificar que todos los enemigos estén muertos
	if not _check_all_enemies_dead():
		# Si el boss murió pero quedan minions, permitir que el jugador siga jugando o morir si hay minions
		# En este diseño, si el boss muere, los minions huyen o mueren
		for m in active_minions:
			if is_instance_valid(m) and m.current_health > 0:
				m.queue_free()
		active_minions.clear()
	
	# Pausa dramática tras la muerte del enemigo
	await get_tree().create_timer(0.5).timeout
	RelicManager.call_on_combat_end(self, true)
	RelicManager.clear_combat_context()

	# Determinar el nivel actual del mapa para escalar las recompensas por tramo
	var current_map_level: int = 0
	var is_final_boss = false
	var is_elite = false
	if RunState.current_map and RunState.last_visited_node_idx != -1:
		var current_node = RunState.current_map.nodes[RunState.last_visited_node_idx]
		current_map_level = current_node.column
		if current_node.type == MapNodeData.NodeType.BOSS:
			is_final_boss = true
		elif current_node.type == MapNodeData.NodeType.ELITE:
			is_elite = true

	# Generar recompensas filtradas por tramo del mapa:
	# Niveles 0-4 → solo Comunes | 5-10 → +Poco Comunes | 11-14 → todo el pool
	var reward_cards = CardPoolManager.get_reward_cards(3, current_map_level)


	# Guardar estado para que el mapa sepa qué modal mostrar
	RunState.last_combat_was_elite = is_elite
	RunState.last_combat_was_boss = is_final_boss

	# Los combates de Jefe recompensan una reliquia además de las cartas.
	var boss_relic: RelicData = null
	if is_final_boss:
		boss_relic = RelicPoolManager.get_random_relic_of_rarity(RelicData.Rarity.JEFE)
		if not boss_relic:
			boss_relic = RelicPoolManager.get_random_relic()

	results_ui.show_victory(reward_cards, sanity_manager.current_sanity, sanity_manager.get_threshold(), player_strength, "Has derrotado al enemigo. Tu cordura aún resiste.", boss_relic)

	if is_final_boss:
		results_ui.continue_btn.text = "FINALIZAR EXPEDICIÓN"
	else:
		results_ui.continue_btn.text = "AÑADIR Y CONTINUAR"

	await get_tree().process_frame
	for card_inst in results_ui.cards_container.get_children():
		if card_inst is CardVisual:
			card_inst.inspection_requested.connect(_show_card_detail)

func _on_defeat_logic() -> void:
	AudioManager.stop_all()
	AudioManager.play("defeat")
	# No añadimos run_failed aquí, lo hacemos en _on_defeat_restart para dar opción de resumen
	RunState.is_in_combat = false
	RelicManager.call_on_combat_end(self, false)
	RelicManager.clear_combat_context()
	RunState.combat_state = {}
	results_ui.show_defeat("Tu sangre fertiliza las tierras de Valdris.")
	results_ui.restart_btn.text = "TERMINAR PARTIDA"


func _on_end_turn_pressed() -> void:
	if fsm.current_state == CombatStateMachine.State.PLAYER_TURN:
		await discard_hand()
		RelicManager.call_on_player_turn_end(self)
		fsm.change_state(CombatStateMachine.State.ENEMY_START)

func _flash_status(msg: String) -> void:
	combat_ui.flash_status(msg, is_player_turn)

func log_event(text: String, type: String = "INFO") -> void:
	combat_ui.log_event(text, type)

func _on_passive_tooltip_requested(title: String, desc: String, pos: Vector2) -> void:
	_on_card_tooltip_dismissed() # Limpiar previos
	var tt = tooltip_scene.instantiate()
	combat_ui.add_tooltip(tt)
	tt.display(title, desc, pos - Vector2(105 * 1.25, 50)) # Ajustar offset base
	active_tooltips.append(tt)

func _play_random_card_free() -> void:
	var hand = combat_ui.hand_container.get_children()
	if hand.is_empty(): return
	
	var random_card = hand.pick_random()
	if random_card is CardVisual:
		_flash_status("¡LOCURA: IMPULSO CIEGO!")
		play_card(random_card, null, true)

func _update_sanity_visuals() -> void:
	if not sanity_manager or not player_visual: return
	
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
			ca = 0.001 # Antes 0.003
			vig = 0.2  # Antes 0.3
		SanityManager.Threshold.RABIA:
			color = Color.ORANGE_RED
			ca = 0.003 # Antes 0.008
			vig = 0.35 # Antes 0.5
			dist = 0.005 # Antes 0.02 (Mucho más legible)
		SanityManager.Threshold.LOCURA:
			color = Color.DARK_RED
			ca = 0.006 # Antes 0.015
			vig = 0.5  # Antes 0.7
			dist = 0.012 # Antes 0.05 (Sigue siendo caótico pero legible)
			tint = 0.15 # Antes 0.2
			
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
		randf_range(100, screen_size.x - 400),
		randf_range(100, screen_size.y - 100)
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
		if data.sanity_regen_per_turn > 0:
			sanity_manager.change_sanity(data.sanity_regen_per_turn)
			_flash_status("ÉXTASIS: +" + str(data.sanity_regen_per_turn) + " CORDURA")
		
		# Decrementar duración
		power.duration -= 1
		if power.duration > 0:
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
	var hand_cards: Array[CardData] = []
	for child in combat_ui.hand_container.get_children():
		if child is CardVisual and not child.is_queued_for_deletion():
			hand_cards.append(child.card_data)

	RunState.combat_state = {
		"hand": hand_cards,
		"draw_pile": deck_manager.draw_pile.duplicate(),
		"discard_pile": deck_manager.discard_pile.duplicate(),
		"exhaust_pile": deck_manager.exhaust_pile.duplicate(),
		"player_hp": player_current_health,
		"player_block": player_block,
		"player_strength": player_strength,
		"player_vulnerable": player_vulnerable_turns,
		"player_weak": player_weak_turns,
		"energy": energy,
		"turn_count": turn_count,
		"cards_played_this_turn": cards_played_this_turn,
		"active_powers": active_powers.duplicate(true),
		"enemy_hp": enemy.current_health,
		"enemy_block": enemy.block,
		"enemy_strength": enemy.strength,
		"enemy_vulnerable": enemy.vulnerable_turns,
		"enemy_intention_idx": enemy.current_intention_index,
		"sanity": sanity_manager.current_sanity
	}

## Injects a previously saved combat snapshot into the live combat state.
## Called from _ready() when RunState.combat_state is non-empty.
func _inject_combat_state() -> void:
	var cs: Dictionary = RunState.combat_state

	# Player
	player_current_health = cs.get("player_hp", player_current_health)
	player_block          = cs.get("player_block", 0)
	player_strength       = cs.get("player_strength", 0)
	player_vulnerable_turns = cs.get("player_vulnerable", 0)
	player_weak_turns     = cs.get("player_weak", 0)
	energy                = cs.get("energy", 3)
	turn_count            = cs.get("turn_count", 1)
	cards_played_this_turn = cs.get("cards_played_this_turn", 0)
	var saved_powers: Array = cs.get("active_powers", [])
	active_powers.assign(saved_powers)

	# Sanity — already initialized from RunState; override with combat snapshot
	if cs.has("sanity"):
		sanity_manager.current_sanity = cs["sanity"]

	# Enemy — enemy_data setter already called _setup_enemy(); override values
	if cs.has("enemy_hp"):
		enemy.current_health = cs["enemy_hp"]
	if cs.has("enemy_block"):
		enemy.block = cs["enemy_block"]
	if cs.has("enemy_strength"):
		enemy.strength = cs["enemy_strength"]
	if cs.has("enemy_vulnerable"):
		enemy.vulnerable_turns = cs["enemy_vulnerable"]
	if cs.has("enemy_intention_idx"):
		enemy.current_intention_index = cs["enemy_intention_idx"]

	# Deck piles
	var draw:    Array[CardData] = []
	var discard: Array[CardData] = []
	var exhaust: Array[CardData] = []
	for c in cs.get("draw_pile", []):
		if c is CardData: draw.append(c)
	for c in cs.get("discard_pile", []):
		if c is CardData: discard.append(c)
	for c in cs.get("exhaust_pile", []):
		if c is CardData: exhaust.append(c)
	deck_manager.restore_piles(draw, discard, exhaust)

	# Hand — recreate card visuals without draw animation
	for c in cs.get("hand", []):
		if c is CardData:
			_add_card_to_hand(c, 0, true)

	# Refresh all UIs with restored values
	player_visual.setup(player_max_health, player_current_health, sanity_manager.max_sanity, sanity_manager.current_sanity)
	player_visual.update_passive_icon(sanity_manager.get_threshold())
	_update_energy_ui()
	_update_player_status_ui()
	_update_player_sanity_ui()
	_update_piles_ui()
	_update_turn_ui()
	_update_sanity_visuals()
	combat_ui.set_status_text("TU TURNO")
	enemy.refresh_display()

	fsm.resume_combat()

## Saves the current combat state and returns to the main menu.
## Only valid during the player's turn.
func _on_save_and_quit_pressed() -> void:
	if fsm.current_state != CombatStateMachine.State.PLAYER_TURN:
		_flash_status("Solo puedes guardar durante tu turno.")
		return

	save_combat_state()
	RunState.save_run_to_slot(ProgressionManager.current_slot)
	ProgressionManager.save_progression()

	var fade_overlay := ColorRect.new()
	fade_overlay.color = Color.BLACK
	fade_overlay.modulate.a = 0.0
	fade_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade_overlay.z_index = 100
	add_child(fade_overlay)

	var tween := create_tween().set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	tween.tween_property(fade_overlay, "modulate:a", 1.0, 0.6)
	tween.tween_callback(func(): get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn"))


func _spawn_relic_bar() -> void:
	# La RelicBar vive en su propia CanvasLayer para no interferir con el
	# HBoxContainer del DistortedUI ni con los botones del HUD.
	var bar: RelicBar = relic_bar_scene.instantiate()
	bar.name = "RelicBar"
	# Posición: esquina superior izquierda, con un pequeño margen.
	bar.position = Vector2(20, 20)

	var layer := CanvasLayer.new()
	layer.name = "RelicBarLayer"
	layer.layer = 10   # Por encima del juego (layer 0) pero debajo del HUD principal.
	layer.add_child(bar)
	add_child(layer)


func _show_pause_menu() -> void:
	if is_instance_valid(_pause_menu):
		return

	# CanvasLayer propio para renderizar encima de todo el combate.
	var layer := CanvasLayer.new()
	layer.layer = 85
	layer.name = "PauseMenuLayer"
	add_child(layer)
	_pause_menu = layer

	var overlay := ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.72)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(overlay)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(420, 0)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	overlay.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "PAUSA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color("#C8A84B"))
	vbox.add_child(title)

	var sep := HSeparator.new()
	vbox.add_child(sep)

	var save_btn := Button.new()
	save_btn.text = "GUARDAR Y SALIR"
	save_btn.custom_minimum_size = Vector2(380, 52)
	save_btn.pressed.connect(func():
		_hide_pause_menu()
		_on_save_and_quit_pressed()
	)
	vbox.add_child(save_btn)

	var quit_btn := Button.new()
	quit_btn.text = "SALIR SIN GUARDAR"
	quit_btn.custom_minimum_size = Vector2(380, 52)
	quit_btn.add_theme_color_override("font_color", Color(0.85, 0.30, 0.30))
	quit_btn.pressed.connect(func():
		var fade := ColorRect.new()
		fade.color = Color.BLACK
		fade.modulate.a = 0.0
		fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		layer.add_child(fade)
		var t := create_tween().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
		t.tween_property(fade, "modulate:a", 1.0, 0.4)
		t.tween_callback(func(): get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn"))
	)
	vbox.add_child(quit_btn)

	var sep2 := HSeparator.new()
	vbox.add_child(sep2)

	var cont_btn := Button.new()
	cont_btn.text = "CONTINUAR"
	cont_btn.custom_minimum_size = Vector2(380, 52)
	cont_btn.pressed.connect(_hide_pause_menu)
	vbox.add_child(cont_btn)


func _hide_pause_menu() -> void:
	if is_instance_valid(_pause_menu):
		_pause_menu.queue_free()
		_pause_menu = null
