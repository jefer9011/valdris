extends RelicEffect
## Ídolo Sangrante — ídolo ritual que sangra con cada plegaria.
## Las cartas con tag "sagrado" hacen +2 de daño al jugarse.
## El bonus se consulta desde card_effect_handler.gd vía
## RelicManager.get_total_attack_damage_bonus(), así se integra
## en el cálculo normal (bloqueo, Débil y popups ya lo contemplan).

const SACRED_BONUS_DAMAGE := 2

func get_attack_damage_bonus(card: CardData) -> int:
	if card.is_sacred():
		return SACRED_BONUS_DAMAGE
	return 0

signal latido(combate:Node)

func on_card_played(combat:Node, card:CardData) -> void:
	if card.is_sacred():
		latido.emit(combat)
