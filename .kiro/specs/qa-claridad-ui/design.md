# Diseño

## Glosario (R1)
Nuevo `scripts/data/glosario.gd` (`class_name Glosario`) con un diccionario `id -> {title, short, long, style}` y `static func get_entry(id)`.
Consumidores a migrar: `status_descriptions` y tooltips de carta en `combat_prototype.gd`, `_update_keywords` en `deck_viewer.gd`, tooltips de HUD en `battle_ritual_layout.gd` (`lectura.explain`), `card_reading_panel.gd`.

## Intenciones (R2)
Texto por intención en `resources/umbral/palido.tres` (`description` y `tactical_hint` distintos por intención). Los números dinámicos (+9, +2) se leen de `anillo.gd` y se insertan en `lectura.gd::_entry`. Fuente única: `ring.intent()`.

## Tooltips de carta (R3)
En `_on_card_tooltip_requested` generar una línea por keyword detectada a partir de `CardData` (energía, daño, bloqueo, luz, heridas, cordura, agota) usando `Glosario`. `card_reading_panel.gd` añade la sección de glosario. `card_face_rules.gd` muestra "Agota" como marca visible.

## Iconos (R4, R6)
Nuevo `scripts/ui/ritual/iconos.gd` que dibuja oro, vida, cordura, luz, heridas con `draw_*`, siguiendo `insignia.gd`. `status_icon.gd` pasa de abreviaturas (FUE, DÉB) a estos iconos.

## Cordura (R5)
`sanity_bar.gd` dibuja marcas en 25/50/75 y el nombre del umbral. Tooltip de cordura compartido entre combate y mapa, desde `Glosario`.

## Tutorial (R7)
- `lectura.gd` no oculta el panel del tutorial por hover. Condición en `aprendizaje.gd:177` se cambia para ignorar `reading.tip` salvo en el paso READ.
- Nuevos pasos entre FAITH y PASS para energía, estados y Luz. Tras TRIAL, la pelea continúa hasta victoria o derrota y el tutorial no la corta.
- Los textos fijos (11, 14, 9, 18, 5) pasan a leerse de `ring.intent()` y de los datos de carta.

## Augurios (R8)
- `event_ui.gd::_type_text`: 0,02 → 0,012 s/carácter. Clic sobre el texto llama a `_skip_typing`.
- Nuevo `EventEffectPreview` que convierte `effects` en líneas con icono. Se usa en el botón (hover) y en el resumen post-elección, en lugar de depender solo de `consequence_text`.
- `_apply_effects` y `_check_requirements`: añadir `gold` y `gold_above` vía `Verde.gold()` y `RunState.run_metrics["gold"]`.
- Reescritura de 3 o 4 eventos `.tres` (muestra).

## Rito de ceniza (R9)
Editar `resources/letania/rito.tres` para alinear con `letania.gd:134-139` y `card_face_rules.gd:41-42`.
