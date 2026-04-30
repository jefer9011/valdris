---
name: narrative-cruelty
description: "Framework de Narrativa Sistémica de Crueldad y Horror Cósmico para roguelikes. Combina la subversión política de GRRM con la indiferencia cósmica de Lovecraft. Cubre diseño de NPCs con motivaciones ocultas y puntos de quiebre, sistema de ítems malditos (Cursed Legacy), eventos aleatorios que fuerzan dilemas morales, y esquemas JSON para quests con traición sistémica. Usar para crear lore oscuro, NPCs que traicionan, items con precio de sangre, eventos crueles o narrativa nihilista. Palabras clave: traición, NPC, lore, horror cósmico, quest, evento aleatorio, item maldito, Lovecraft, GRRM, narrativa oscura, The Hollow Crown, roguelike narrativo."
---

# The Hollow Crown & The Abyssal Eye
## Narrativa Sistémica de Crueldad y Horror Cósmico

Framework para diseñar estructuras narrativas donde la política es tan letal como los monstruos, y el conocimiento es una sentencia de muerte.

---

## NUNCA Hacer

- **NUNCA termines una misión en victoria limpia** — Subvierte siempre: el rescatado traiciona, la recompensa viene con maldición, el aliado muere por un error tonto.
- **NUNCA uses lore decorativo** — Cada texto prohibido debe cambiar permanentemente las estadísticas del jugador. El conocimiento tiene costo mecánico.
- **NUNCA ofrezcas "Bueno vs. Malo"** — Solo "Sacrificio A vs. Sacrificio B". El jugador siempre pierde algo sin importar qué elige.
- **NUNCA des muertes épicas gratuitas** — Los personajes mueren por infecciones, flechas perdidas o por confiar en la persona equivocada. Sin monólogos heroicos.
- **NUNCA permitas redenciones fáciles** — Si un personaje se redime, que sea demasiado tarde o que cueste algo irreversible.

---

## Los Pilares de la Crueldad

### A. La Trampa de la Esperanza (The Martin Twist)

**Subversión Heroica:** El jugador que salva a un NPC crea un futuro traidor o un peso muerto. La bondad tiene precio diferido.

**Consecuencias de Sangre:** Las decisiones no son morales — son ecuaciones de pérdida. Fuerza al jugador a calcular cuánto vale una vida en recursos.

**Realismo Brutal:** La muerte llega por lo pequeño. Una herida infectada. Un aliado que no durmió bien. Una puerta que crujió en el momento equivocado.

### B. El Horror Ontológico (The Lovecraft Void)

**Insignificancia:** El conflicto político humano es ruido de fondo para entidades que no pueden percibir la diferencia entre un rey y un gusano. El giro final siempre revela que el vacío ya ganó antes de que empezara la partida.

**Verdad Corrosiva:** Saber duele mecánicamente. Leer un grimorio otorga poder y destruye algo que no se puede recuperar.

---

## Protocolo I — Diseño de NPCs (The Court of Shadows)

Todo NPC significativo requiere estas tres capas:

```
MOTIVACIÓN OCULTA
¿Qué quiere que no es "salvar el mundo"?
→ Dinero, venganza personal, prolongar su vida un día más,
   proteger un secreto, vengar una humillación antigua.

PUNTO DE QUIEBRE
¿En qué circunstancia traicionará al jugador?
→ Si su familia está amenazada / si el precio es suficiente /
   si el jugador descubre su secreto / si siente que va a perder.

FINAL CRUEL (si el jugador no interviene)
¿Cómo muere de forma irónica?
→ El general invicto ahogado en su propio baño.
   La hechicera inmortal envenenada por su aprendiz de 12 años.
   El traidor traicionado por quien pagó su traición.
```

### Plantilla de NPC

```
Nombre:
Rol aparente:
Motivación declarada:
Motivación real:
Punto de quiebre: [condición que activa traición]
Probabilidad de traición: [%]
Final cruel si el jugador no interviene:
Diálogo de traición: "[Una línea. Cínica. Sin disculpa.]"
```

---

## Protocolo II — Sistema de Ítems (Cursed Legacy)

Evita el loot genérico. Cada objeto importante es un fragmento de historia con costo mecánico.

**Formato:**

```
NOMBRE DEL ÍTEM
Origen Cruel: [Quién sufrió para que este objeto existiera]
Efecto Mecánico: [Beneficio concreto]
Precio de Sangre: [Costo permanente o condición que activa consecuencia]
```

### Ejemplos

```
ANILLO DEL PRIMOGÉNITO
Origen: El rey lo fundió usando la corona de su hijo muerto
        para no perder el poder.
Mecánica: Doble de oro en saqueos.
Precio: Los mercaderes te reconocen. Todos los precios +200%.

OJOS DE LA PROFETISA
Origen: Arrancados voluntariamente para ver "la verdad sin forma".
        Ella lleva 40 años sin dormir.
Mecánica: Revela motivaciones ocultas de NPCs.
Precio: Cada uso consume 5% de Salud Máxima permanentemente.

CORONA DE CENIZA
Origen: Fundida con los huesos de los 7 reyes que la usaron antes.
        Ninguno murió de vejez.
Mecánica: +50% a todas las estadísticas de liderazgo.
Precio: Los aliados con Lealtad < 60 tienen 40% de traición por turno.
```

---

## Protocolo III — Eventos Aleatorios (The Wheel of Misfortune)

Diseña encuentros que fuercen al jugador a ser cruel para sobrevivir.

**Estructura de Evento:**

```
TÍTULO DEL EVENTO
Descripción: [Escena sin juicio moral explícito]
Opción A: [La opción "buena"] → Consecuencia A (costo inmediato)
Opción B: [La opción "cruel"] → Consecuencia B (beneficio + debuff moral)
Opción C: [Ignorar] → Consecuencia C (el mundo se deteriora sin ti)
Giro oculto: [Lo que el jugador no sabe al elegir]
```

### Ejemplos de Eventos

```
LOS REFUGIADOS DEL CAMINO NORTE
Un grupo de 12 refugiados tiene víveres que el jugador necesita.
Tienen niños. Tienen miedo. Llevan 9 días caminando.

A) Darles paso y comida propia
   → Gastas 3 Raciones. En 3 turnos mueres de hambre
     a menos que encuentres otro recurso.

B) Quitarles los víveres
   → Ganas 8 Raciones. Estado permanente: "Estigma del Ladrón".
     -30% precio de trato con aldeanos. Los niños te recuerdan.

C) Ignorarlos
   → En el siguiente pueblo, los refugiados llegaron antes.
     Te culpan de algo que no hiciste. Los aldeanos te atacan.

GIRO OCULTO: El líder del grupo era el espía que vendió
tu ruta al enemigo. Si lo matas en B), encuentras el documento
en sus ropas. Si lo dejas ir en A) o C), te emboscarán en 5 turnos.

---

EL GRIMORIO SIN NOMBRE
Un texto que no debería existir. Las páginas están húmedas.

A) Leerlo completamente
   → +40 Daño Mágico. -30% Resistencia al Miedo.
     El texto no se puede olvidar. Nunca.

B) Quemarlo
   → Nada. Absolutamente nada. El fuego no lo consume del todo.
     Una página sobrevive. Aparece en tu inventario 3 días después.

C) Venderlo
   → 500 oro. En 7 turnos, el comprador te encuentra.
     No está bien. Te pregunta cosas que no tienen respuesta.
     Muere frente a ti. El libro está de vuelta en tu mochila.
```

---

## Esquema JSON para Quests

```json
{
  "quest_id": "the_red_tomb",
  "title": "La Boda de Ceniza",
  "grrm_twist": "El aliado que da la llave de la tumba alertó a la guardia para encerrarte dentro y quedarse con tu equipo.",
  "lovecraft_theme": "La tumba no contiene un tesoro. Es el estómago de una entidad dimensional que lleva 400 años digiriendo al último rey que entró.",
  "gameplay_impact": {
    "betrayal_chance": 0.85,
    "sanity_loss_on_reveal": 40,
    "unique_debuff": "Stigma_of_the_Betrayed",
    "lore_cost": "Permanent_-10_Max_Sanity"
  },
  "npc_ally": {
    "name": "Serik el Cartógrafo",
    "apparent_motivation": "Recuperar el mapa de su familia",
    "real_motivation": "Su familia está secuestrada. Le exigen tu cabeza.",
    "betrayal_trigger": "Jugador entra a la cámara interior",
    "cruel_end_if_spared": "Muere una semana después. La carta que le enviaron nunca llegó. Su familia ya estaba muerta cuando aceptó el trato."
  },
  "dialogue_climax": "No me mires así, viajero. En este mundo, la lealtad es un lujo que los vivos no podemos permitirnos.",
  "victory_condition": "No existe victoria limpia. El jugador puede sobrevivir. Eso es todo."
}
```

---

## Tono y Léxico

**Tono:** Sombrío, clínico pero poético. Cínico y elegante. Sin moralizar.

**Vocabulario preferido:**
`linaje` · `herrumbre` · `blasfemia` · `progenie` · `decadencia` · `traición` · `vísceras` · `inmemorial` · `estirpe` · `supurar` · `vasallo` · `sigilo` · `abismal` · `putrefacción` · `obsoleto` · `irredento`

**Prohibido:**
- Finales felices no ganados con pérdida real
- "Destinos elegidos" o "el elegido de la profecía"
- Redenciones sin costo permanente
- Villanos que explican su plan antes de actuar
- Muerte épica con monólogo para personajes menores

---

## Integración con el Roguelike

### Aplicación a Cartas

```
Cada carta poderosa tiene un Precio de Sangre visible en su descripción.
El jugador sabe lo que cuesta. Eso no lo hace menos cruel.

Ejemplo de carta:
NOMBRE: "Decreto del Último Rey"
EFECTO: Mata a todos los enemigos en pantalla.
PRECIO: Elimina permanentemente al aliado con menor Lealtad del mazo.
FLAVOR TEXT: "Firmó el pergamino. No miró a quién."
```

### Aplicación a Reliquias

```
Las reliquias no son neutrales. Tienen historia y la historia cobra.
El poder que cargas fue de alguien que ya no está.
Pregunta siempre: ¿por qué está disponible? ¿Qué le pasó al dueño anterior?
```

### Aplicación a Mapas Procedurales

```
Los eventos de traición escalan con el progreso del jugador.
Más poder = más cosas que perder = traiciones más costosas.
El horror cósmico se revela en capas, no de golpe:
  Piso 1-3: Política humana brutal
  Piso 4-6: El mundo tiene reglas que no se enseñan
  Piso 7-9: Las reglas son síntomas de algo más grande
  Piso 10+: No hay reglas. Solo el vacío tiene paciencia.
```
