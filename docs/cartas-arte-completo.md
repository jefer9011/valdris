# Cartas: sombreado A y marco ritual C

La ilustración conserva toda la superficie. Un shader compartido oscurece de forma localizada cabecera y zona de lectura, sin convertir el arte en una ventana recortada. El borde dorado incorpora las esquinas del sistema ritual.

Mazo, mano y ampliada comparten nombre, coste, tipo y texto mecánico. La miniatura vuelve a mostrar el efecto. En mano, el coste ocupa la esquina izquierda para no quedar oculto por la siguiente carta del abanico. La descripción principal usa una cifra actual con unidad; condiciones y costes adicionales permanecen debajo. No se muestra el daño hipotético contra Vulnerable antes de tener objetivo. Durante el apuntado se conserva el resultado real a vida y bloqueo.

CardFaceRules organiza las descripciones sin cambiar CardData ni DamageRules. En archivo, las cifras principales son las de la versión consultada sin modificadores del combate. En mano, se usa el contexto de combate existente. Las frases no reconocidas se conservan completas para no ocultar reglas especiales. Se sustituye Exhaust por Se agota en la presentación.

La ampliada de combate y la del códice añaden CardReadingPanel junto a la ilustración; el archivo lo incluye dentro de su zona de inspección con desplazamiento. Allí se conserva la regla actual, el coste base, el coste y modificadores actuales cuando existen, el lore íntegro y las tres transformaciones con sus descripciones. Las flechas se desplazan fuera del conjunto. Los nombres y el arte mantienen la identidad base al bajar la cordura.

Se retiran el lore y las transformaciones diminutas de la cara de la carta; no se eliminan de sus recursos. Se reduce la repetición de CLEA en tipo y pie. Los datos de rareza siguen disponibles en ampliada.

Validación: card_face_regression cubre las tres vistas, área legible del nombre, sombreado/marco, efectos visibles, ausencia de la rama hipotética de Vulnerable, conservación completa del lore y las transformaciones, bloqueo con coste de cordura, robo y aplicación real de Vulnerable. Se conserva la batería general de combate, daño, cordura, archivos, eventos y guardado. Se revisan capturas reales de batalla, mano amplia, inspección, archivo y códice a 720p y 1080p.

## Coherencia de efectos y lectura
La vista de combate calcula el daño con Fuerza y condiciones activas. Sentencia de Bronce conserva una sola cifra calculada y la indicación de primera carta, sin repetir los 15 de daño base condicionado. El texto secundario es blanco marfil y cursivo, con palabras y valores coloreados por significado. Cartas, estados e intenciones comparten CombatPalette. El dorado identifica Fuerza y sus bonificaciones; Débil usa verde apagado. Los marcos de cartas se dibujan con trazos antialias para evitar escalones al rotar la mano.
