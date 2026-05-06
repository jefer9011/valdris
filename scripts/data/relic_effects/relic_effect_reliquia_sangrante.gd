class_name RelicEffectReliquiaSangrante
extends RelicEffect

## Efecto: +2 de daño al jugar una carta con tag "sagrado"

func on_card_played(combat: Node, card: CardData) -> void:
    if "sagrado" in card.tags:
        # Aplicamos 2 de daño adicional al enemigo actual
        if combat.has_method("apply_damage_to_current_enemy"):
            combat.apply_damage_to_current_enemy(2)
        else:
            push_warning("RelicEffectReliquiaSangrante: El nodo de combate no tiene método para aplicar daño.")
