extends RelicEffect
## Bono fijo por combate; no guarda estado mutable en el recurso compartido.
@export var strength: int = 1
func on_combat_start(combat: Node) -> void:
	combat.player_strength += strength
	combat._update_player_status_ui()
	combat.log_event("Reliquia de Augurios: +%d Fuerza." % strength, "RELIC")
