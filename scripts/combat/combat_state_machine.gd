class_name CombatStateMachine
extends Node
## Máquina de Estados para el flujo del combate.

signal state_changed(new_state: State)

enum State {
	PRE_COMBAT,
	PLAYER_START,
	PLAYER_TURN,
	ENEMY_START,
	ENEMY_TURN,
	VICTORY,
	DEFEAT
}

var current_state: State = State.PRE_COMBAT
var manager: Node

func setup(p_manager: Node) -> void:
	manager = p_manager

func change_state(new_state: State) -> void:
	if new_state == State.VICTORY and not manager._check_all_enemies_dead(): return
	if current_state in [State.VICTORY, State.DEFEAT] or current_state == new_state:
		return
	_exit_state(current_state)
	current_state = new_state
	state_changed.emit(current_state)
	_enter_state(current_state)

func _enter_state(state: State) -> void:
	match state:
		State.PRE_COMBAT:
			# Ya se manejó en el _ready del manager, o podemos moverlo aquí
			pass
			
		State.PLAYER_START:
			await manager._start_player_turn_logic()
			if current_state == State.PLAYER_START:
				change_state(State.PLAYER_TURN)
			
		State.PLAYER_TURN:
			manager.is_player_turn = true
			manager.combat_ui.set_turn_button_enabled(true)
			manager.combat_ui.set_status_text("TU TURNO")
			
		State.ENEMY_START:
			manager.is_player_turn = false
			manager.combat_ui.set_turn_button_enabled(false)
			# La conexión se libera con la máquina si se cierra durante la pausa.
			var listo:Signal=manager._start_enemy_turn_logic()
			listo.connect(_enemy_ready,CONNECT_ONE_SHOT)
			
		State.ENEMY_TURN:
			await manager._execute_enemy_turn_logic()
			if current_state == State.ENEMY_TURN: # Si no ha muerto
				change_state(State.PLAYER_START)
				
		State.VICTORY:
			manager.is_player_turn = false
			await manager._on_victory_logic()
			
		State.DEFEAT:
			manager.is_player_turn = false
			await manager._on_defeat_logic()

func _enemy_ready() -> void:
	if current_state == State.ENEMY_START:
		change_state(State.ENEMY_TURN)

func _exit_state(state: State) -> void:
	match state:
		State.PLAYER_TURN:
			manager.combat_ui.set_turn_button_enabled(false)
		
		State.ENEMY_TURN:
			pass

func start_combat() -> void:
	change_state(State.PLAYER_START)

## Skips PLAYER_START (draw + energy reset) and enters PLAYER_TURN directly.
## Used when restoring a mid-combat save where the hand is already populated.
func resume_combat() -> void:
	change_state(State.PLAYER_TURN)
