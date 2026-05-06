extends RelicEffect
## Sigilo Maldito — Reliquia maldita.
## Inicio del combate: +2 Fuerza y roba 1 carta extra cada turno.
## Maldición: Se destruye cuando la cordura cae al umbral de Locura (0-24%).
## Una vez perdida, sus beneficios desaparecen.

func on_combat_start(combat: Node) -> void:
	combat.player_strength += 2
	combat._update_player_status_ui()
	combat._flash_status("MALDICIÓN: Sigilo Maldito activo. +2 Fuerza, pero tiene un precio...")
	combat.log_event("Sigilo Maldito: poder oscuro activo. +2 Fuerza.", "RELIC")

func on_sanity_threshold_changed(new_threshold: int, combat: Node) -> void:
	# SanityManager.Threshold.LOCURA == 3
	if new_threshold == 3:
		RelicManager.remove_relic("sigilo_maldito")
		combat.player_strength = max(0, combat.player_strength - 2)
		combat._update_player_status_ui()
		combat._flash_status("MALDICIÓN: El Sigilo Maldito se ha consumido en la Locura.")
		combat.log_event("Sigilo Maldito: la reliquia maldita se destruye. -2 Fuerza.", "RELIC")
