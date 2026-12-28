extends Node

## Singleton to manage persistent meta-progression, achievements and stats.

signal achievement_unlocked(id: String, title: String)
signal unread_changed
var unread_achievements:Array[String]=[]

func mark_journal_read(id: String):
	if id not in unread_achievements: return
	unread_achievements.erase(id)
	unread_changed.emit()
	if save_progression()!=OK:push_warning("No se pudo guardar la lectura del Códice.")

signal stats_updated(stat_name: String, new_value: int)

const ACHIEVEMENT_CARDS: Dictionary = {
	"AC_MARTIR": ["martirio_de_bronce", "ofrenda_sangre_dorada", "cuneiforme_de_sangre", "cenizas_de_giramecia", "cera_de_los_palidos", "despertar_de_la_cosecha"],
	"AC_BASTION": ["egida_del_rey", "muro_de_negacion_maldito", "guardia_de_zigurats", "pilares_de_la_cordura"],
	"AC_VERDUGO": ["cosecha_de_giramecia", "cosecha_roja", "cosecha_del_atardecer", "voz_de_la_cripta"],
	"AC_DESCENSO": ["signo_amarillo", "fragmento_de_carcosa", "trascendencia_amarilla", "susurros_de_casilda", "tablilla_del_destino_ciego"],
	"AC_DEVOTO": ["doctrina_palida", "mantra_del_sol", "viento_sagrado", "ofrenda_del_luciente", "caliz_de_los_palidos"],
}

var witness_memory: Dictionary = {}
var listener_memory: Dictionary = {}
var current_slot: int = 0
var save_path_template = "user://progression_slot_%d.tres"

# --- Public API ---

func load_progression(slot_idx: int = -1) -> void:
	if slot_idx != -1:
		current_slot = slot_idx
	
	var data = SaveManager.load_progression(current_slot)
	stats = data.stats.duplicate(true)
	unread_achievements = data.unread_achievements.duplicate()
	unread_changed.emit()
	witness_memory = data.witness_memory.duplicate(true)
	listener_memory = data.listener_memory.duplicate(true)
	unlocked_achievements = data.unlocked_achievements.duplicate()
	unlocked_cards = data.unlocked_cards.duplicate()
	pending_card_unlocks = data.pending_card_unlocks.duplicate()
	session_achievements = data.session_achievements.duplicate(true)
	_recover_achievement_unlocks()

func save_progression() -> Error:
	var data = ProgressionData.new()
	data.witness_memory = witness_memory.duplicate(true)
	data.listener_memory = listener_memory.duplicate(true)
	data.stats = stats
	data.unlocked_achievements = unlocked_achievements
	data.unread_achievements = unread_achievements.duplicate()
	data.unlocked_cards = unlocked_cards.duplicate()
	data.pending_card_unlocks = pending_card_unlocks.duplicate()
	data.session_achievements = session_achievements.duplicate(true)
	return SaveManager.save_progression(current_slot, data)

func add_stat(stat_name: String, amount: int) -> void:
	if RunState.practice or RunState.dev_duel:return
	if stats.has(stat_name):
		stats[stat_name] += amount
		stats_updated.emit(stat_name, stats[stat_name])
		_check_achievements()

func is_card_unlocked(card_id: String) -> bool:
	return unlocked_cards.has(card_id)

func reset_session() -> void:
	session_achievements = []
	save_progression()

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

# Las proezas del Anillo solo se inscriben en el Códice. Los cinco
# juramentos conservan sus identificadores, umbrales y cartas de rescate.
const JOURNAL := {
	"AC_MARTIR": {"title":"Senda del Sufrimiento", "goal":"Cae en una expedición.", "stat":"runs_failed", "total":1, "feat":"Has caído en combate, pero tu sacrificio no ha sido en vano."},
	"AC_BASTION": {"title":"Bastión del Ziguratt", "goal":"Acumula 100 de Bloqueo.", "stat":"total_block_gained", "total":100, "feat":"Donde cedió la piedra, tu escudo resistió."},
	"AC_VERDUGO": {"title":"Cosecha Impía", "goal":"Derrota a 15 enemigos.", "stat":"enemies_killed", "total":15, "feat":"La tierra recuerda cada espada que cayó sobre ella."},
	"AC_DESCENSO": {"title":"Abismo Dorado", "goal":"Entra 5 veces en el tramo del Ojo.", "stat":"times_insane", "total":5, "feat":"El vacío ya conoce tu nombre."},
	"AC_DEVOTO": {"title":"Fe Inquebrantable", "goal":"Juega 50 cartas sagradas.", "stat":"sacred_cards_played", "total":50, "feat":"Queda una plegaria entre las ruinas."},
	"AV_PERFECTO": {"title":"Ni una grieta", "goal":"Consigue un Bloqueo perfecto."},
	"AV_PALIDO": {"title":"La espada en reposo", "goal":"Vence al Caballero Pálido.", "enemy":"palido"},
	"AV_JAURIA": {"title":"Tras el último aullido", "goal":"Sobrevive a la jauría de sabuesos.", "enemy":"jauria"},
	"AV_COSECHA": {"title":"La hoz vacía", "goal":"Vence al Cosechador.", "enemy":"cosechador"},
	"AV_SEGADOR": {"title":"La tierra en barbecho", "goal":"Vence al Último Segador.", "enemy":"segador"},
	"AV_ESPIGA": {"title":"El último surco", "goal":"Vence a la Espigadora de Ecos.", "enemy":"espigadora"},
	"AV_COSTURA": {"title":"El cabo suelto", "goal":"Vence al Descosido.", "enemy":"descosido"},
	"AV_VIDRIO": {"title":"Una ventana vacía", "goal":"Vence a la Portadora de Vidrio.", "enemy":"portadora"},
	"AV_LENGUA": {"title":"Lengua muerta", "goal":"Vence a la Intérprete del Umbral.", "enemy":"interprete"},
	"AV_TESTIGO": {"title":"Sin hilos", "goal":"Libera al Testigo de la Obra.", "enemy":"testigo"},
	"AV_CAPITAN": {"title":"Duelo de honor", "goal":"Vence al Capitán del Velo.", "enemy":"capitan"},
	"AV_JUEZ": {"title":"El peso del silencio", "goal":"Vence al Juez de Lutos.", "enemy":"pesador"},
	"AV_VALS": {"title":"Se detuvo el vals", "goal":"Vence al Bailarín del Velo.", "enemy":"bailarin"},
	"AV_CORO": {"title":"El teatro en silencio", "goal":"Vence a las siete máscaras de La Congregación.", "enemy":"la_congregacion"},
}

func _check_achievements() -> void:
	for id in ACHIEVEMENT_CARDS:
		if id in unlocked_achievements: continue
		var record:Dictionary = JOURNAL[id]
		if stats.get(record.stat, 0) >= record.total:
			_unlock_achievement(id, record.title, record.feat, _get_achievement_cards(id))

func record_green_victory(path:String, seven_masks:bool) -> void:
	var rival := path.get_file().get_basename()
	if rival == "la_congregacion" and not seven_masks: return
	for id in JOURNAL:
		if JOURNAL[id].get("enemy","") == rival and not rival.is_empty():
			inscribe(id)
			return

func inscribe(id:String) -> void:
	if RunState.practice or RunState.dev_duel or not preload("res://scripts/map/verde.gd").green(): return
	if id in unlocked_achievements or not JOURNAL.has(id) or ACHIEVEMENT_CARDS.has(id): return
	unlocked_achievements.append(id)
	unread_achievements.append(id)
	unread_changed.emit()
	achievement_unlocked.emit(id, JOURNAL[id].title)
	save_progression()

func _unlock_achievement(id: String, title: String, feat: String, card_ids: Array[String]) -> void:
	unlocked_achievements.append(id)
	unread_achievements.append(id)
	unread_changed.emit()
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
	witness_memory = {}
	listener_memory = {}
	stats = {
		"enemies_killed": 0, "total_damage_dealt": 0, "total_block_gained": 0,
		"sanity_lost_total": 0, "sanity_restored_total": 0, "sacred_cards_played": 0,
		"self_damage_taken": 0, "energy_gained_total": 0, "times_insane": 0,
		"runs_failed": 0, "runs_completed": 0
	}
	unlocked_achievements = []
	unread_achievements.clear()
	unread_changed.emit()
	unlocked_cards = []
	pending_card_unlocks.clear()
	session_achievements = []

## Repara también slots antiguos que guardaron el logro sin sus cartas pendientes.
func _recover_achievement_unlocks() -> void:
	for achievement in unlocked_achievements:
		for card_id in ACHIEVEMENT_CARDS.get(achievement, []):
			if not unlocked_cards.has(card_id) and not pending_card_unlocks.has(card_id):
				pending_card_unlocks.append(card_id)

func _get_achievement_cards(id: String) -> Array[String]:
	var cards: Array[String] = []
	cards.assign(ACHIEVEMENT_CARDS.get(id, []))
	return cards
