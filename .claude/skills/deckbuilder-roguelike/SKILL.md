---
name: deckbuilder-roguelike
description: "Framework de diseño para juegos roguelike de construcción de mazos tipo Slay the Spire. Cubre sistema de energía, tipos de cartas, rareza, reliquias, synergias, balance numérico y estructuras de mapa. Usar para diseñar cartas, reliquias, builds, balance y flujo de combate. Palabras clave: deckbuilder, card game, mazo, energía, reliquia, relic, carta, card, synergy, balance, Slay the Spire, turn-based, roguelite."
---

# Deckbuilder Roguelike — Framework de Diseño

Framework para juegos de construcción de mazos tipo Slay the Spire.

## NUNCA Hacer

- **NUNCA diseñar cartas sin trade-off** — Cada carta debe tener un costo o limitación. Las cartas "siempre buenas" destruyen la toma de decisiones.
- **NUNCA ignorar la dilución del mazo** — Más cartas = menos probabilidad de sacar las claves. Enseña al jugador que no siempre conviene coger una carta.
- **NUNCA hacer reliquias de puro número** — "Daña +5" es aburrido. Las reliquias deben cambiar estrategias o habilitar nuevos builds.
- **NUNCA dejar opciones sin elección real** — En cada recompensa, las 3 opciones deben ser viables. Si una domina el 80%+ de elecciones, necesita nerf.
- **NUNCA hacer la defensa aburrida** — Las cartas de bloqueo también deben ser satisfactorias. Diseña contraataque, bloqueo que escala, o bloqueo que se convierte en ataque.

---

## Sistema de Energía

**Base:** 3 energía por turno. Se puede aumentar con reliquias o cartas.

### Distribución de costos recomendada

| Costo | % del mazo | Propósito |
|-------|-----------|-----------|
| 0 | 10–15% | Soporte / activadores condicionales |
| 1 | 40–50% | Cartas principales y base |
| 2 | 25–30% | Efectos fuertes / compuestos |
| 3 | 10–15% | Finalizadores / habilidades definitivas |
| X | ~5% | Variables / vaciado de recursos |

### Benchmark: 1 energía equivale a...
- 6–8 de daño
- 5–6 de bloqueo
- Robar 1 carta
- Generar 1 energía
- Debuff leve (1 turno)

---

## Tipos de Cartas

| Tipo | Función |
|------|---------|
| **Ataque** | Causa daño, puede aplicar debuffs |
| **Habilidad** | Bloqueo, robo, buffs/debuffs, manipulación del mazo |
| **Poder** | Efecto permanente, no va al descarte al usarse |
| **Estado** | Efecto negativo, se elimina al acabar el combate |
| **Maldición** | Negativo permanente, requiere método especial para eliminar |

### Rareza

| Rareza | Aparición | Rol |
|--------|-----------|-----|
| Base | Mazo inicial | Simple y directa |
| Común | 60% | Pilar de construcción |
| Poco común | 37% | Define estrategia |
| Rara | 3%* | Núcleo del build |

*Pity timer: cada vez que aparece una carta común, +1% de chance de rara.*

---

## Palabras Clave de Cartas

| Keyword | Efecto |
|---------|--------|
| **Exhaust** | Se elimina del combate al usarse |
| **Ethereal** | Se consume al final del turno si está en mano |
| **Innate** | Siempre aparece en la mano inicial |
| **Retain** | No se descarta al final del turno |
| **Bloqueo** | Absorbe daño, desaparece al inicio del siguiente turno |
| **Vulnerable** | Recibe 50% más de daño |
| **Weak** | Inflige 25% menos de daño |
| **Frail** | Genera 25% menos de bloqueo |
| **Fuerza** | Incrementa el daño de ataques en +X |
| **Destreza** | Incrementa el bloqueo generado en +X |

### Valor de modificadores al balance

| Modificador | Ajuste de valor |
|-------------|----------------|
| Exhaust | −0.5 energía |
| Ethereal | −0.3 energía |
| Innate | +0.3 energía |
| Retain | +0.2 energía |
| Mejorada (upgraded) | +0.5–1.0 energía |

---

## Estructura del Turno

```
Inicio de turno → Obtener energía (3) + Robar (5) + Bloqueo a 0
      ↓
Acción del jugador → Jugar cartas / Usar pociones / Terminar turno
      ↓
Fin de turno → Activar efectos + Descartar (Ethereal se consume) + Energía a 0
      ↓
Turno del enemigo → Ejecutar intención + Decidir próxima intención
```

---

## Sistema de Reliquias

### Filosofía de diseño
> "Una reliquia debe cambiar tu forma de jugar, no solo añadir números."

**Buenas reliquias:**
- Cambian la prioridad estratégica del jugador
- Crean nuevas synergias con cartas existentes
- Definen la dirección del build

**Evitar:**
- Bonificaciones numéricas puras (sin impacto estratégico)
- Efectos demasiado complejos de evaluar en el momento
- Reliquias incondicionalmente poderosas (siempre se cogen → sin decisión)

### Origen por rareza

| Rareza | Fuente | Objetivo |
|--------|--------|----------|
| Inicial | Personaje | Define el estilo de juego |
| Común | Élite / Tienda | Mejora general |
| Poco común | Élite / Tienda | Define el build |
| Rara / Boss | Boss | Cambia las reglas |

---

## Builds y Synergias

### Arquetipos de build comunes

| Build | Core | Synergy |
|-------|------|---------|
| Fuerza | Acumular buff de fuerza | Fuerza + multiataque |
| Bloqueo | Bloqueo excesivo / permanente | Barricade + escalar bloqueo |
| Exhaust | Activar efectos al consumir | +X por cada Exhaust |
| Mazo delgado | Mucho robo / mazo pequeño | Ciclo infinito |
| Veneno/DOT | Acumular daño acumulativo | Duplicar veneno + sobrevivir |

### Principios de diseño de synergias
- Cada build necesita 2–3 cartas "núcleo del build"
- Las cartas "opción segura" mantienen la jugabilidad base
- Las cartas "alto riesgo / alta recompensa" crean momentos de emoción

---

## Mapa y Progresión

### Tipos de nodo

| Nodo | Recompensa |
|------|-----------|
| Combate normal | Carta |
| Élite | Reliquia + Carta |
| Evento desconocido | Aleatorio (puede ser bueno o malo) |
| Tienda | Comprar / Eliminar cartas |
| Descanso | Curar O mejorar una carta |
| Boss | Reliquia de boss al vencer |

### Estructura de tres actos

| Acto | HP enemigos | Daño enemigos | Objetivo |
|------|------------|--------------|---------|
| 1 | 30–50 | 8–15 | Dar forma al build |
| 2 | 50–100 | 15–25 | Pulir las synergias |
| 3 | 100–200 | 25–40 | Demostrar el build |

---

## Balance y Métricas

### Indicadores de alerta

| Métrica | Umbral | Acción |
|---------|--------|--------|
| Tasa de selección > 80% | Demasiado fuerte | Nerf |
| Tasa de selección < 5% | Muy débil / sin rol claro | Buff o rediseño |
| Diferencia de tasa de victoria > 10% | Desequilibrio | Analizar causa |

### Prioridades de ajuste
1. Corregir bugs e interacciones no previstas — **máxima prioridad**
2. Debilitar opciones "must-pick" — alta prioridad
3. Fortalecer opciones que nadie coge — media prioridad
4. Ajustar números finos — baja prioridad

---

## Problemas de Diseño Comunes

### Inflación del mazo
**Problema:** Coger demasiadas cartas → no sacas las importantes
**Solución:** Ofrecer oportunidades de eliminar cartas, diseñar mazos pequeños como estrategia viable, enseñar que pasar también es una decisión.

### Carta / Reliquia "obligatoria"
**Problema:** Una opción es tan fuerte que siempre se coge → sin decisiones reales
**Solución:** Cada opción debe tener trade-offs. Tasa de selección >80% = necesita nerf.

### Defensa aburrida
**Problema:** Los jugadores sienten que bloquear es pasivo y sin gracia
**Solución:** Diseña cartas de bloqueo que sean satisfactorias — contraataques, bloqueo que escala, o bloqueo que se convierte en ataque.

### Suerte vs. Habilidad
**Problema:** Jugadores sienten que la aleatoriedad decide el resultado
**Solución:** Garantiza jugabilidad base en cualquier situación. Proporciona elecciones, no pura aleatoriedad. Pity timers para cartas raras. Múltiples rutas de build viables.
