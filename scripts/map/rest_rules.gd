class_name RestRules
extends RefCounted
const MINIMUM_DECK_SIZE := 5
static func healing() -> int:
	if RunState.letania: return mini(maxi(0, RunState.player_max_health - RunState.player_current_health), 11 if RunState.pacto_grano else 15)
	return mini(maxi(0,RunState.player_max_health-RunState.player_current_health),ceili(float(RunState.player_max_health)*.25))
static func composure() -> int:
	return mini(24 if RunState.letania else 15,maxi(0,RunState.player_max_sanity-RunState.player_current_sanity))
static func removable(card: CardData) -> bool:
	if card == null or card.id == "bv_ofrenda": return false
	for tag in card.tags:
		if tag.to_lower() in ["maldicion","maldición","curse","cursed","estado","status","wound","herida"]: return false
	return true
static func eligible_cards() -> Array[CardData]:
	var result: Array[CardData] = []
	if RunState.current_deck.size() <= MINIMUM_DECK_SIZE: return result
	for card in RunState.current_deck:
		if removable(card): result.append(card)
	return result
static func has_pending_visit() -> bool:
	var index: int = RunState.pending_rest_node_idx
	return RunState.current_map != null and index >= 0 and index < RunState.current_map.nodes.size() and RunState.current_map.nodes[index].type == MapNodeData.NodeType.REST and RunState.current_map.nodes[index].is_visited and RunState.last_visited_node_idx == index and not RunState.is_in_combat
static func resolve(action: String,card: CardData = null) -> Dictionary:
	if not has_pending_visit(): return {"ok":false,"message":"Este descanso ya terminó."}
	var old_health: int = RunState.player_current_health
	var old_sanity: int = RunState.player_current_sanity
	var old_deck: Array[CardData] = RunState.current_deck.duplicate()
	var old_pending: int = RunState.pending_rest_node_idx
	var old_metrics: Dictionary = RunState.run_metrics.duplicate(true)
	var message := ""
	match action:
		"heal":
			var amount := healing()
			if amount == 0: return {"ok":false,"message":"Tu vida ya está completa."}
			RunState.player_current_health += amount
			message = "Las vendas contienen la herida. Recuperaste %d de vida." % amount
		"sanity":
			var amount := composure()
			if amount == 0: return {"ok":false,"message":"Tu cordura ya está completa."}
			RunState.player_current_sanity += amount
			message = "El ritmo del fuego acompasa tu respiración. Recuperaste %d de cordura." % amount
		"remove":
			if not eligible_cards().has(card): return {"ok":false,"message":"Esa carta no puede abandonarse aquí."}
			RunState.current_deck.remove_at(RunState.current_deck.find(card))
			message = "Dejaste atrás %s. Se retiró una copia de tu mazo." % card.card_name
		"leave": message = "El fuego sigue encendido cuando te alejas."
		_: return {"ok":false,"message":"Acción desconocida."}
	RunState.pending_rest_node_idx = -1
	RunState.record_metric("rest_action",{"action":action})
	var error: Error = RunState.save_run_to_slot()
	if error != OK:
		RunState.player_current_health = old_health
		RunState.player_current_sanity = old_sanity
		RunState.current_deck = old_deck
		RunState.pending_rest_node_idx = old_pending
		RunState.run_metrics = old_metrics
		return {"ok":false,"message":"No se pudo guardar el descanso. Puedes intentarlo de nuevo."}
	AudioManager.cambios(RunState.player_current_health-old_health,RunState.player_current_sanity-old_sanity)
	return {"ok":true,"message":message}
