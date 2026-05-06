class_name RelicEffect
extends Resource
## Clase base para efectos de reliquias.
## Sobreescribe solo los hooks que necesita cada reliquia.
## El parámetro 'combat' es el nodo de combate principal (sin tipo para evitar dependencias circulares).

func on_combat_start(combat: Node) -> void:
	pass

func on_player_turn_start(combat: Node) -> void:
	pass

func on_player_turn_end(combat: Node) -> void:
	pass

func on_card_played(combat: Node, card: CardData) -> void:
	pass

func on_enemy_killed(combat: Node) -> void:
	pass

func on_combat_end(combat: Node, victory: bool) -> void:
	pass

## new_threshold es un SanityManager.Threshold (int). No lo tipamos para evitar dependencia circular.
func on_sanity_threshold_changed(new_threshold: int, combat: Node) -> void:
	pass
