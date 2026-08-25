extends Node
## AutoLoad: gestiona el inventario de reliquias activas del jugador.
## Persiste entre escenas (Mapa ↔ Combate) por ser un AutoLoad.
## Los efectos se ejecutan mediante hooks llamados desde combat_prototype.gd.

signal relic_added(relic: RelicData)
signal relic_removed(relic_id: String)

var active_relics: Array[RelicData] = []

var _combat_node: Node = null
var _sanity_manager: Node = null

# === Ciclo de vida del combate ===

## Llama esto al inicio de cada combate para registrar el contexto
## y conectar las señales de cordura.
func set_combat_context(combat: Node, sanity: Node) -> void:
	_combat_node = combat
	if is_instance_valid(sanity) and not sanity.threshold_changed.is_connected(_on_sanity_threshold_changed):
		sanity.threshold_changed.connect(_on_sanity_threshold_changed)
	_sanity_manager = sanity

## Llama esto al terminar el combate para limpiar las conexiones.
func clear_combat_context() -> void:
	if is_instance_valid(_sanity_manager) and _sanity_manager.threshold_changed.is_connected(_on_sanity_threshold_changed):
		_sanity_manager.threshold_changed.disconnect(_on_sanity_threshold_changed)
	_combat_node = null
	_sanity_manager = null

# === Gestión del inventario ===

func add_relic(relic: RelicData) -> void:
	if has_relic(relic.id):
		return
	active_relics.append(relic)
	relic_added.emit(relic)

func remove_relic(relic_id: String) -> void:
	for i in active_relics.size():
		if active_relics[i].id == relic_id:
			active_relics.remove_at(i)
			relic_removed.emit(relic_id)
			return

func has_relic(relic_id: String) -> bool:
	for relic in active_relics:
		if relic.id == relic_id:
			return true
	return false

## Limpia todas las reliquias (usar al empezar una nueva run).
func clear_relics() -> void:
	active_relics.clear()

# === Llamadores de hooks ===
## Cada función itera sobre las reliquias activas y llama al hook correspondiente.

func call_on_combat_start(combat: Node) -> void:
	for relic in active_relics:
		if relic.effect:
			relic.effect.on_combat_start(combat)

func call_on_player_turn_start(combat: Node) -> void:
	for relic in active_relics:
		if relic.effect:
			relic.effect.on_player_turn_start(combat)

func call_on_player_turn_end(combat: Node) -> void:
	for relic in active_relics:
		if relic.effect:
			relic.effect.on_player_turn_end(combat)

func call_on_card_played(combat: Node, card: CardData) -> void:
	for relic in active_relics:
		if relic.effect:
			relic.effect.on_card_played(combat, card)

func call_on_enemy_killed(combat: Node) -> void:
	for relic in active_relics:
		if relic.effect:
			relic.effect.on_enemy_killed(combat)

func call_on_combat_end(combat: Node, victory: bool) -> void:
	for relic in active_relics:
		if relic.effect:
			relic.effect.on_combat_end(combat, victory)

## Suma las bonificaciones de daño de ataque de todas las reliquias activas
## para una carta concreta. Lo llama card_effect_handler.gd al calcular daño.
func get_total_attack_damage_bonus(card: CardData) -> int:
	var total := 0
	for relic in active_relics:
		if relic.effect:
			total += relic.effect.get_attack_damage_bonus(card)
	return total

# === Señal interna de cordura ===

func _on_sanity_threshold_changed(new_threshold: int) -> void:
	if not is_instance_valid(_combat_node):
		return
	# Iteramos sobre una copia para evitar errores si un efecto llama a remove_relic().
	var snapshot = active_relics.duplicate()
	for relic in snapshot:
		if relic.effect:
			relic.effect.on_sanity_threshold_changed(new_threshold, _combat_node)
