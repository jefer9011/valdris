extends Node

## Singleton to manage persistent meta-progression, achievements and stats.

signal achievement_unlocked(id: String, title: String)
signal stats_updated(stat_name: String, new_value: int)

var current_slot: int = 0
var save_path_template = "user://progression_slot_%d.tres"

# --- Public API ---

func load_progression(slot_idx: int = -1) -> void:
	if slot_idx != -1:
		current_slot = slot_idx
	
	var data = SaveManager.load_progression(current_slot)
	stats = data.stats
	unlocked_achievements = data.unlocked_achievements
	unlocked_cards = data.unlocked_cards

func save_progression() -> void:
	var data = ProgressionData.new()
	data.stats = stats
	data.unlocked_achievements = unlocked_achievements
	data.unlocked_cards = unlocked_cards
	SaveManager.save_progression(current_slot, data)

func add_stat(stat_name: String, amount: int) -> void:
	if stats.has(stat_name):
		stats[stat_name] += amount
		stats_updated.emit(stat_name, stats[stat_name])
		_check_achievements()

func is_card_unlocked(card_id: String) -> bool:
	return unlocked_cards.has(card_id)

func reset_session() -> void:
	session_achievements = []

## Resets all global progression (stats, achievements, unlocks) for the current slot.
func reset_all_progression() -> void:
	_reset_stats_to_default()
	save_progression()
	print("Progression: All global progress has been reset for slot %d" % current_slot)

# --- Private Logic ---

var stats: Dictionary = {}
var unlocked_achievements: Array[String] = []
var unlocked_cards: Array[String] = []
var session_achievements: Array[Dictionary] = []
var pending_card_unlocks: Array[String] = [] # Cards unlocked during current run but not yet persistent

func _ready() -> void:
	load_progression(0) # Load slot 0 by default

## Called when a run ends (victory or defeat) to commit pending unlocks.
func finalize_run() -> void:
	var newly_unlocked = 0
	for card_id in pending_card_unlocks:
		if not unlocked_cards.has(card_id):
			unlocked_cards.append(card_id)
			newly_unlocked += 1
	
	pending_card_unlocks.clear()
	save_progression()
	print("Progression: Run finalized. %d cards permanently unlocked." % newly_unlocked)

func _check_achievements() -> void:
	# AC_MARTIR
	if stats.get("runs_failed", 0) >= 1 and not unlocked_achievements.has("AC_MARTIR"):
		_unlock_achievement("AC_MARTIR", "Senda del Sufrimiento", 
			"Has caído en combate, pero tu sacrificio no ha sido en vano.",
			["martirio_de_bronce", "ofrenda_sangre_dorada", "cuneiforme_de_sangre"])
	# AC_BASTION
	if stats.get("total_block_gained", 0) >= 100 and not unlocked_achievements.has("AC_BASTION"):
		_unlock_achievement("AC_BASTION", "Bastión del Ziguratt", 
			"Tu defensa es inquebrantable como las murallas de Ur.",
			["egida_del_rey", "muro_de_negacion", "guardia_de_zigurats"])
	# AC_VERDUGO
	if stats.get("enemies_killed", 0) >= 15 and not unlocked_achievements.has("AC_VERDUGO"):
		_unlock_achievement("AC_VERDUGO", "Cosecha Impía", 
			"La sangre de tus enemigos fertiliza las arenas.",
			["cosecha_de_giramecia", "cosecha_roja", "cosecha_del_atardecer"])
	# AC_DESCENSO
	if stats.get("times_insane", 0) >= 5 and not unlocked_achievements.has("AC_DESCENSO"):
		_unlock_achievement("AC_DESCENSO", "Abismo Dorado", 
			"Has mirado al vacío tantas veces que el vacío ahora te saluda.",
			["signo_amarillo", "fragmento_de_carcosa", "trascendencia_amarilla"])
	# AC_DEVOTO
	if stats.get("sacred_cards_played", 0) >= 50 and not unlocked_achievements.has("AC_DEVOTO"):
		_unlock_achievement("AC_DEVOTO", "Fe Inquebrantable", 
			"Tu devoción resuena en los templos olvidados.",
			["doctrina_palida", "mantra_del_sol", "viento_sagrado"])

func _unlock_achievement(id: String, title: String, feat: String, card_ids: Array[String]) -> void:
	unlocked_achievements.append(id)
	session_achievements.append({
		"id": id,
		"title": title,
		"feat": feat,
		"unlocked_cards": card_ids
	})
	
	# Add to pending instead of permanent
	for card_id in card_ids:
		if not unlocked_cards.has(card_id) and not pending_card_unlocks.has(card_id):
			pending_card_unlocks.append(card_id)
			
	achievement_unlocked.emit(id, title)
	save_progression()

func _reset_stats_to_default() -> void:
	stats = {
		"enemies_killed": 0, "total_damage_dealt": 0, "total_block_gained": 0,
		"sanity_lost_total": 0, "sanity_restored_total": 0, "sacred_cards_played": 0,
		"self_damage_taken": 0, "energy_gained_total": 0, "times_insane": 0,
		"runs_failed": 0, "runs_completed": 0
	}
	unlocked_achievements = []
	unlocked_cards = []
	session_achievements = []
