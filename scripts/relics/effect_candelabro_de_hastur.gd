extends RelicEffect
## Candelabro de Hastur — Reliquia poco común.
## Al inicio de cada combate, el jugador gana 1 de Fuerza permanente.

func on_combat_start(combat: Node) -> void:
	combat.player_strength += 1
	combat._update_player_status_ui()
	combat._flash_status("RELIQUIA: Candelabro de Hastur — +1 Fuerza")
	combat.log_event("Candelabro de Hastur: la llama ilumina tus golpes. +1 Fuerza.", "RELIC")
