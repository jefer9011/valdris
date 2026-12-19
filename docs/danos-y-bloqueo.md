# Daño, previsiones y bloqueo

## Corrección

El enemigo perdía su bloqueo en advance_turn, inmediatamente después de haberlo ganado. La barra de vida no recibía ese reinicio: mostraba un escudo que internamente ya era cero. Ahora advance_turn conserva el bloqueo y start_turn lo elimina con actualización de la interfaz, justo antes de la siguiente acción del enemigo.

La segunda fase estaba activándose para cualquier enemigo por debajo de la mitad de vida. Ahora es un dato explícito de EnemyData: por defecto no hay segunda fase; La Congregación conserva el umbral 50% y multiplicador 1,5. Los esbirros conservan su multiplicador de fase 1,3 cuando corresponde.

## Contrato de cálculo

DamageRules comparte la aritmética entre ejecución y previsión. Orden para ataques de vida: daño base y bonos, Fuerza, Débil (75%, truncado), multiplicador de ataque/fase (truncado), Vulnerable (150%, truncado), bloqueo y vida restante. No hay multiplicador adicional oculto dentro de un golpe ya calculado.

El daño mostrado por una intención es el total del golpe antes de absorberlo con bloqueo. Su tooltip indica por separado lo absorbido y la pérdida de vida. Sepultar se identifica como ataque que ignora bloqueo y usa los mismos modificadores de daño. El daño de cordura se distingue del daño de vida y no consume bloqueo.

Las cartas muestran una previsión en negrita y conservan el texto base de su regla. La previsión incorpora primera carta, Fuerza, reliquias, Débil, daño duplicado y condiciones de cordura. Sin objetivo seleccionado, muestra también el daño contra Vulnerable; al apuntar muestra la distribución real entre escudo y vida para ese enemigo. Las cifras mecánicas se mantienen legibles aunque el nombre y el texto narrativo sufran los efectos visuales de cordura.

Se eliminó el reemplazo global de cifras en la descripción, que podía cambiar otros números o condiciones. Los modificadores de una carta no reescriben su regla base.

Débil de un turno ya no desaparece al comenzar el turno del jugador antes de que pueda afectar a sus cartas. Vulnerable aplicado por un enemigo no consume un turno inmediatamente al aplicarse. Las previsiones de los esbirros tienen en cuenta Vulnerable que un enemigo anterior aplicará en esa misma secuencia.

## Verificación

La suite nueva tests/damage_regression.gd comprueba 22 casos de integración y 2.000 invariantes aritméticos de absorción, conservación de escudo y vida. Incluye:

- Escudo 14 contra golpe 10: escudo restante 4 y pérdida de vida 0.
- Reinicio del escudo al empezar el siguiente turno del enemigo, con barra sincronizada.
- Ausencia de fase oculta en enemigos normales.
- Previsión y golpe real con Fuerza, Débil, Vulnerable y fase del jefe.
- Ataque que ignora bloqueo, identificado y conservando el escudo.
- Golpe de Clea con fuerza, reliquia, primera carta, debilidad, daño doble y objetivo vulnerable: 30 de daño total, 6 bloqueados y 24 de vida.
- Secuencia de enemigos donde el primero aplica Vulnerable y los siguientes atacan.

El ejecutor tests/run_regressions.py incluye esta suite además de las pruebas generales y la carga desde un segundo proceso. Las pruebas usan guardados de validación separados. También se comprobó una captura real de la interfaz en Godot.

Para probar los cambios hay que detener y volver a iniciar la ejecución del juego en Godot. Las partidas guardadas del usuario no se modifican al aplicar el parche.
