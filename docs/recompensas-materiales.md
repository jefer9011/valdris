# Recompensas materiales de Augurios

Las 11 opciones que antes entregaban un bono invisible de Fuerza ahora entregan reliquias identificables con nombre, icono y descripción. El alcance elegido es esta expedición: +1 Fuerza al inicio de cada combate para premios antiguos de 1–4, y +2 para los de 5–10. Es un punto inicial de balance; no se añade +4 o +10 permanentemente.

El objeto se añade antes del aviso de obtención y se guarda por su ID mediante el inventario de reliquias existente. Aceptar solo cierra el aviso. Los hooks se ejecutan al iniciar un combate nuevo, nunca al restaurar una instantánea. Al terminar una run se elimina el inventario como antes. Conservar una reliquia no impide perderla si una decisión exige sacrificarla.

Las reliquias de evento tienen `event_only = true`: se cargan para el inventario y los guardados, pero no entran en ofertas aleatorias ni por rareza. Repetir una opción cuya reliquia ya posees está desactivado y no vuelve a cobrar su coste. El resultado de un minijuego conserva sus otros efectos sin duplicar una reliquia ya poseída.

`add_relic` ahora entrega y anuncia las reliquias que ya prometían el Mercader de Susurros y la Tablilla del Olvido. Sus textos identifican el objeto; también se explicitan costes existentes de cordura omitidos en tres opciones, sin cambiar su aplicación.

Compatibilidad: el antiguo campo `pending_strength_bonus` sigue pudiendo leerse. Al cargar un valor positivo se convierte una vez en un Vestigio del Augurio de +1 o +2, y el campo se vacía para impedir doble aplicación. Un combate ya guardado conserva la Fuerza de su instantánea.

Ver `tests/event_relic_regression.tscn`: catálogo completo, obtención única, costes, propiedad, inventario, exclusión del botín, guardado, recarga del combate, siguiente combate, migración y limpieza de run. Puede generar capturas con `--capture`.
