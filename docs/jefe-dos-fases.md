# La Congregación: dos fases visibles

## Dificultad inicial

Las nuevas partidas de combate comienzan con 150 de vida. La fase I conserva el ciclo existente y reproduce la canción de introducción/título (`intro_title_song`). Una marca sobre el jefe identifica FASE I · EL CORO.

La fase II se activa al llegar a 75 de vida o menos, sin recuperar vida y sin infligir daño inmediato. Se anuncia con un panel breve, cambia la marca permanente a FASE II · DESESPERACIÓN y se funde hacia `combat_boss_song`, la música de jefe que se usaba anteriormente. El multiplicador del jefe es ×1,5; los esbirros conservan ×1,3. La transición queda enclavada aunque posteriormente se cure.

## Ciclo de fase II

1. El Coro Desatado: 16 de escudo e invocación de los dos esbirros si no queda ninguno.
2. Aplastar: 14 base → 21 de daño antes de otros estados.
3. Manos del Coro: dos impactos de 7 base → dos de 10 por el redondeo de DamageRules.
4. El Último Cántico: 14 base → 21 de cordura y dos turnos de Débil.
5. Sepultar: 18 base → 27 de daño que ignora bloqueo.

El primer paso defensivo da al jugador oportunidad de reaccionar al cambio. No hay invocación ni golpe gratuito al cruzar el umbral: se ejecuta la intención anunciada en el siguiente turno enemigo. El ciclo se reinicia una sola vez al entrar en fase II. Las cifras finales se siguen calculando con DamageRules, incluidos Fuerza, Débil, Vulnerable y bloqueo por impacto.

## Persistencia

EnemyVisual guarda la fase y la vida máxima junto a su estado. Al reanudar se conserva la posición del ciclo y se elige directamente la pista correspondiente. No se repiten el anuncio ni la invocación. Los snapshots antiguos sin vida máxima conservan el jefe de 125 HP y deducen su fase a partir de la vida actual; las nuevas partidas utilizan 150.

La victoria sigue requiriendo eliminar al jefe y a todos los esbirros. Menús, resultados y cambios de escena conservan la limpieza de música y ambientes.

## Verificación

boss_phase_regression comprueba umbral exacto, primera intención, anuncio único, música, escudo, invocación, previsión y resolución de ráfagas, multiplicador de esbirros, enclavamiento de fase, guardado/reanudación y migración del máximo antiguo. Se incluye en el ejecutor general. Las pruebas existentes de daño y audio se actualizan para seleccionar explícitamente la fase y la música inicial.

## Aviso y música al impacto
El cartel se muestra completamente visible cuando la carta cruza el umbral. La pista de segunda fase empieza al volumen de combate inmediatamente; la pista anterior sale en 0,15 segundos. Las demás transiciones musicales conservan su fundido normal. El escudo y la invocación siguen siendo una intención anunciada para la próxima acción del jefe. La prueba de fase utiliza una carta real y comprueba visibilidad, volumen y permanencia en el mismo turno en el instante del cambio de vida.
