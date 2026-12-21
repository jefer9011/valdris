# Requisitos: Claridad de UI y tutorial (QA dic 2026)

Supuestos: reescribir 3 o 4 augurios como muestra de tono; implementar `gold` en eventos; dibujar iconos por código (estilo `insignia.gd`).

## R1 Glosario único
Toda definición de término (Luz, Heridas, Convicción, Agota, Vulnerable, Débil, Fuerza, Bloqueo, Aturdido, Sagrada, umbrales de cordura) vive en un solo archivo. Tooltips, tutorial y visor de mazo leen de ahí. No hay definiciones contradictorias.

## R2 Intenciones de enemigos
Cada intención del Caballero Pálido (Estocada, Tajo, Sentencia) tiene texto propio que dice qué hace, cuánto sube al reforzarse y qué condición la activa. "Refuerza" y "Tajo" quedan definidos.

## R3 Tooltips de cartas
Al hacer hover y en la versión ampliada, la carta explica cada índice que usa: daño, bloqueo, Luz, Heridas, Cordura, Convicción y Agota. Agota se muestra también en la cara de la carta.

## R4 Iconos de recursos
Oro, vida y cordura tienen icono propio y consistente en mapa, combate, augurios y refugio. Luz y Heridas tienen icono y tooltip explicativo en combate.

## R5 Cordura
La barra de cordura muestra los umbrales 75, 50 y 25 y el nombre del umbral actual. Su tooltip explica el efecto de cada nivel, también en el mapa.

## R6 Estados
Vulnerable, Débil, Fuerza, Bloqueo y Aturdido se ven como iconos en Clea y en los enemigos, con valor, y tienen tooltip. Aturdido tiene descripción.

## R7 Tutorial
- Hacer hover sobre el enemigo no quita el foco ni oculta la guía.
- Enseña energía, estados (Vulnerable/Débil), Luz y Heridas.
- Termina con la pelea completa, no al llegar a 9/9.
- Los números del texto salen de los datos reales, no están fijos.

## R8 Augurios
- El texto se escribe progresivamente a velocidad media. Un clic lo completa de inmediato.
- Las opciones muestran iconos de su recompensa o coste.
- Al hacer hover en una opción se ve la recompensa real (carta, reliquia, números) generada desde `effects`.
- `gold` y `gold_above` funcionan en eventos.
- 3 o 4 augurios reescritos con tono Lovecraft/Chambers como muestra.

## R9 Rito de ceniza
La descripción del `.tres` coincide con la mecánica real y con la cara de la carta.
