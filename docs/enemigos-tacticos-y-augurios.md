# Enemigos tácticos y augurios ilustrados

## Reglas visibles

- **El Insepulto:** 30 de vida. La primera derrota lo deja caído, con 1 de vida, sin Escudo y con intención Revivir. Otro ataque lo remata. Si llega a actuar caído, vuelve con 11 de vida (35%, redondeado hacia arriba). Ese retorno se consume al caer; ni el guardado ni el Oficiante pueden devolverle otro. Caer no cuenta como muerte ni activa recompensas por matar.
- **Oficiante del Último Coro:** 28 de vida. Alterna ataque de 5, Alzar y pérdida de 5 de Cordura. Alzar levanta un aliado caído; sin caídos cura hasta 6 a un aliado herido. Nunca recrea enemigos rematados. Su intención indica ambos resultados: 35% / 6.
- **Custodio de las Urnas:** 30 de vida. Alterna 6 de Escudo para todo el grupo y ataque de 9. En los grupos actúa el último: sus aliados conservan el Escudo durante el siguiente turno del jugador. El Escudo se pierde cuando cada objetivo vuelve a actuar.
- **Penitente del Bronce:** 30 de vida. Inmune a todo daño directo, incluso ataques que ignoran Escudo. Cada impacto positivo absorbido le da +1 Fuerza. Sus ataques base siguen el ciclo 6 / 10 / 8. Pierde exactamente la cantidad de daño de su ataque absorbida por el Escudo del jugador. La parte que atraviesa el Escudo daña al jugador. Esta devolución ignora el Escudo y Vulnerable del Penitente, y no le da Fuerza adicional. Un ataque de valor cero no lo fortalece. La previsualización sobre él muestra 0 de daño y el precio de provocarlo.

## Composiciones y progresión

Además de los seis encuentros normales anteriores, el mapa dispone de cuatro enemigos nuevos por separado y tres composiciones: Insepulto + Custodio, dos Insepultos y Oficiante + Insepulto + Custodio. El Penitente solo aparece solo.

Los tres primeros niveles conservan enemigos sencillos. Los nuevos rasgos individuales entran después, los dúos desde la columna 5 y el trío desde la 9 (índices de mapa desde cero). No se añade un multiplicador global de vida ni de daño. La amenaza nace de elegir entre rematar, eliminar soporte, contener el grupo o defenderse para devolver daño.

La distribución v2 es determinista y evita repeticiones cercanas cuando hay alternativas. Al cargar mapas anteriores solo reasigna combates pendientes; conserva los visitados y el combate en curso. Las composiciones se crean una sola vez; una carga restaura los participantes reales, los caídos, los retornos consumidos y la Fuerza acumulada. No repone enemigos derrotados.

## Arte

Ocho ilustraciones originales generadas con ImageGen, guardadas dentro del proyecto. La dirección final evita la primera propuesta descartada de armaduras recargadas y fondos épicos repetidos:
- Cuatro retratos con poses y siluetas distintas: cuerpo que se arrastra, oficiante velado en perfil cerrado, custodio agazapado alrededor de una urna y penitente encorvado de bronce liso. Fondos reducidos y orientación hacia el jugador.
- Cuatro escenas verticales para el panel de augurios: fragmento de máscara recortado por un borde (sin rostro entero ni centrado), pozo pequeño en vista isométrica distante, mercader lejano tras una cortina y manos del oráculo con huesos sobre una superficie vacía. Espacio negativo, un foco por escena y misterio mediante información omitida.

El panel muestra el archivo completo con KEEP_ASPECT_CENTERED: respeta las proporciones y deja margen si hace falta, sin recortar la imagen para llenar el panel. El recorte de la máscara forma parte de la composición del archivo.

Los otros augurios mantienen su ornamentación ritual. Las decisiones, precios y recompensas de los eventos no cambian.

## Validación

`tactical_enemies_regression.tscn` comprueba composiciones, orden protector, remates, límite de retorno, curación, guardado con caídos y con líder derrotado, inmunidad, provocación, devolución exacta de Escudo, interacción con Débil/Vulnerable, previsualización y victoria durante el turno enemigo. El runner general incluye esta escena junto con las regresiones anteriores.

El balance de dificultad queda preparado para pruebas de partidas reales: las pruebas automáticas verifican las reglas y la progresión, no una tasa de victoria objetivo.

## Retiro elegido en La Tablilla del Olvido

La opción de eliminar carta abre el archivo del mazo en modo selección. Se elimina exactamente una copia de la carta base elegida, aunque se esté mostrando su versión transformada por Cordura. Cerrar el archivo devuelve las opciones sin coste. El precio visible incluye los 5 de Cordura. Se bloquean selecciones repetidas durante el proceso y el resultado se guarda. El rechazo del augurio mantiene su flujo anterior.

`event_removal_regression.tscn` comprueba selector, cancelación, doble clic, identidad de cartas transformadas, copias duplicadas, coste único, continuación y persistencia.
