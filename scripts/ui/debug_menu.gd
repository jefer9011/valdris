class_name DebugMenuUI
extends CanvasLayer

## Menú de desarrollador para pruebas rápidas.

signal set_sanity_requested(value: int)
signal add_energy_requested(amount: int)
signal kill_enemy_requested
signal force_transformations_requested
signal fill_codex_requested
signal add_all_cards_requested
signal force_boss_fight_requested
signal reset_progression_requested
signal force_event_requested(event_id: String)

@onready var panel: PanelContainer = %DebugPanel
@onready var toggle_btn: Button = %ToggleDebugBtn

func _ready() -> void:
	panel.visible = false

func _on_toggle_debug_btn_pressed() -> void:
	panel.visible = !panel.visible

func _on_sanity_100_pressed() -> void:
	set_sanity_requested.emit(100)

func _on_sanity_70_pressed() -> void:
	set_sanity_requested.emit(70)

func _on_sanity_45_pressed() -> void:
	set_sanity_requested.emit(45)

func _on_sanity_20_pressed() -> void:
	set_sanity_requested.emit(20)

func _on_add_energy_pressed() -> void:
	add_energy_requested.emit(3)

func _on_kill_enemy_pressed() -> void:
	kill_enemy_requested.emit()

func _on_force_transformations_pressed() -> void:
	force_transformations_requested.emit()

func _on_fill_codex_pressed() -> void:
	fill_codex_requested.emit()

func _on_add_all_cards_pressed() -> void:
	add_all_cards_requested.emit()

func _on_force_boss_pressed() -> void:
	force_boss_fight_requested.emit()

func _on_reset_progression_pressed() -> void:
	reset_progression_requested.emit()

func _on_force_event_random_pressed() -> void:
	force_event_requested.emit("")

func _on_force_event_dice_pressed() -> void:
	force_event_requested.emit("dados_del_destino")

func _on_force_event_pairs_pressed() -> void:
	force_event_requested.emit("el_archivo_de_simbolos")

func _on_force_event_roulette_pressed() -> void:
	force_event_requested.emit("ruleta_de_carcosa")

func _on_force_event_doors_pressed() -> void:
	force_event_requested.emit("tres_puertas_hali")
