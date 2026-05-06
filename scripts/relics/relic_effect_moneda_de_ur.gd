class_name RelicEffectMonedaDeUr
extends RelicEffect

## Efecto: +1 energía al inicio del turno del jugador

func on_player_turn_start(combat: Node) -> void:
    if combat.has_method("restore_energy"):
        combat.restore_energy(1)
    else:
        # Fallback: modificar directamente la variable energy
        if "energy" in combat:
            combat.energy += 1
            combat._update_energy_ui() if combat.has_method("_update_energy_ui") else null
