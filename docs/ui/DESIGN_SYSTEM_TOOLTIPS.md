# Design System — Tooltips, Hover de Cartas y Color Semántico (Godot 4)

> **0.65** · Fuerza usa oro envejecido y Fe usa marfil dorado. Los tonos de combate se mantienen en UITokens.

## 0. Objetivo y alcance
Unificar el sistema de tooltips y foco de cartas del combate (estética fantasía oscura / gótica) corrigiendo los problemas detectados en las capturas actuales:
1. Tooltips de estados (`El Ojo`) y pasivas (`Letanía`) sobredimensionados que mezclan estado actual, reglas globales y sub-definiciones y tapan el nombre/HP de `Clea`.
2. Tooltip de reliquia (`Candelabro de Hastur`) con escala desproporcionada, título verde neón `#56AE54` fuera de paleta, frase mecánica ambigua y fondo cuadrado negro detrás del icono circular.
3. Tooltip de intención enemiga (`Intérprete del Umbral`) con triple repetición de `27` y duplicación de `Vael`, pegado al velo del personaje.
4. Hover de carta (`Cuneiforme de Sangre`) con doble contorno dorado/rojo excesivo alrededor del marco.
5. Falta de codificación semántica consistente entre las palabras clave dentro de cartas, estados, pasivas, intenciones y reliquias.

---

## 1. Arquitectura de archivos sugerida
Adapta las rutas a la estructura real del proyecto si ya existen carpetas equivalentes:

```text
res://ui/
  theme/
    ui_tokens.gd             # Constantes de color, espaciado, radios, tipografía y timings
    keyword_registry.gd      # Diccionario semántico + formateador BBCode seguro
    ui_theme.tres            # Theme base para nodos de UI
  tooltips/
    tooltip_data.gd          # Resource tipado (TooltipData)
    tooltip_panel.tscn       # Escena base reutilizable (con barra lateral de acento)
    tooltip_panel.gd         # Sizing con max_width real + fade/tween
    tooltip_manager.gd       # Autoload en CanvasLayer (layer = 100), delay, clamp y satélites
  cards/
    card_hover_style.gd      # Elevación + sombra paralela sin marco dorado/rojo extra
```

---

## 2. Reglas duras de UX
- **Un tooltip = una sola responsabilidad:**
  - *Icono de estado bajo personaje* -> **solo el estado actual** (máx. 3 líneas de cuerpo).
  - *Regla global del sistema* (ej. tramos de Cordura `0–24`, pérdida base por turno) -> solo al hacer hover sobre la barra superior `Cordura 0/100` o en `Códice`.
  - *Definiciones de keywords secundarias* (ej. `Impulso`, `Fuerza`, `Convicción`) -> en **tooltip satélite** lateral (se muestra tras `0.45s` de hover sostenido o manteniendo `Alt` / `Shift`), nunca pegadas dentro de la caja principal.
  - *Lore / flavor* -> máximo 1 línea en cursiva gris separada por un divisor sutil, nunca mezclada con el texto mecánico.
- **Zonas prohibidas (no tapar):** nombre/barra de HP del héroe (`Clea`), cartas vecinas activas en la mano si se puede anclar afuera, ni la silueta/velo principal del enemigo.
- **Nunca robar foco de mouse:** el tooltip raíz y **todos sus hijos** deben usar `mouse_filter = Control.MOUSE_FILTER_IGNORE` para evitar parpadeos (`mouse_exited` / `mouse_entered` en bucle).
- **Cero repetición de cifras o nombres** en la misma tarjeta (ej. no repetir `27` tres veces en la intención enemiga).

---

## 3. Design Tokens (`res://ui/theme/ui_tokens.gd`)

### 3.1 Superficies, bordes y neutros
| Token | Hex | Opacidad / Alpha | Uso |
| :--- | :--- | :--- | :--- |
| `BG_TOOLTIP` | `#110E14` | `0.94` (240/255) | Fondo de todo tooltip |
| `BORDER_SUBTLE` | `#3A3342` | `1.0` | Borde de `1px` en todo el perímetro |
| `DIVIDER` | `#2B2532` | `1.0` | Línea horizontal de `1px` entre secciones |
| `SHADOW_TOOLTIP` | `#000000` | `0.55` | Sombra paralela del tooltip |
| `SHADOW_CARD_HOVER` | `#000000` | `0.62` | Sombra paralela al elevar una carta |
| `TEXT_PRIMARY` | `#EDE8F2` | `1.0` | Conectores y cuerpo mecánico (15.89:1) |
| `TEXT_SECONDARY` | `#B6ADBE` | `1.0` | Subtítulos / datos secundarios (8.85:1) |
| `TEXT_MUTED` | `#9A90A0` | `1.0` | Micro-headers y citas de lore (6.26:1) |

### 3.2 Paleta semántica por categoría de palabra clave
Colorear **únicamente la palabra clave y su número/modificador directo**, nunca frases completas:

| Categoría | Token | Hex | Contraste vs `#110E14` | Palabras clave asociadas |
| :--- | :--- | :--- | :--- | :--- |
| Daño / Ofensivo | `CAT_DAMAGE` | `#D4867C` | 6.84:1 | `daño`, `ataque`, `ataques`, `Vael`, `hiere`, `50%`, `+3` (daño directo) |
| Debuff / Vulnerabilidad | `CAT_DEBUFF` | `#D49C7E` | 8.07:1 | `Vulnerable`, penalizadores de estado |
| Buff físico / Positivo | `CAT_BUFF` | `#C2A15D` | 7.80:1 | `Fuerza`, `1 de Fuerza`, buffs positivos / valores mejorados |
| Cordura / Locura | `CAT_SANITY` | `#B49AD6` | 7.78:1 | `Cordura`, `El Ojo`, `Impulso`, `Neth`, `Locura` |
| Fe / Pasivas sagradas | `CAT_FAITH` | `#E1CFA2` | 12.44:1 | `Letanía`, `Plegaria`, `Plegaria Menor`, `Convicción`, títulos de reliquia |
| Defensa | `CAT_BLOCK` | `#91B1C6` | 8.49:1 | `Bloqueo` |

> Si una reliquia otorga un buff físico (ej. `Fuerza`), su **título** usa `CAT_FAITH` (`#E1CFA2`, reemplaza el verde neón antiguo) y su **barra lateral izquierda + keyword mecánica** usan `CAT_BUFF` (`#C2A15D`).

### 3.3 Espaciado, radios, tipografía (base `1920×1080`) y timings
```gdscript
class_name UITokens

# Superficies y neutros
const BG_TOOLTIP := Color("#110E14F0")
const BORDER_SUBTLE := Color("#3A3342")
const DIVIDER := Color("#2B2532")
const SHADOW_TOOLTIP := Color(0.0, 0.0, 0.0, 0.55)
const SHADOW_CARD_HOVER := Color(0.0, 0.0, 0.0, 0.62)
const TEXT_PRIMARY := Color("#EDE8F2")
const TEXT_SECONDARY := Color("#B6ADBE")
const TEXT_MUTED := Color("#9A90A0")

# Semánticos
const CAT_DAMAGE := Color("#D4867C")
const CAT_DEBUFF := Color("#D49C7E")
const CAT_BUFF := Color("#C2A15D")
const CAT_SANITY := Color("#B49AD6")
const CAT_FAITH := Color("#E1CFA2")
const CAT_BLOCK := Color("#91B1C6")

# Geometría (1920x1080)
const CORNER_RADIUS := 8
const BORDER_WIDTH := 1
const ACCENT_BAR_WIDTH := 4          # En 1080p (~2-3px efectivos a 720p/1280px)
const PAD_X := 16
const PAD_Y := 12
const LINE_GAP := 4
const SECTION_GAP := 8
const TOOLTIP_GAP_FROM_TARGET := 14
const SATELLITE_GAP := 8
const VIEWPORT_MARGIN := 16
const MAX_WIDTH_COMPACT := 300       # Status, keyword de carta, intención
const MAX_WIDTH_RELIC := 340         # Reliquias con título + cita

# Tipografía (en px a 1920x1080; usar la serif gótica existente para títulos y sans limpia para cuerpo)
const FONT_SIZE_HEADER := 13         # Micro-header en MAYÚSCULAS (+letter spacing si la fuente lo permite)
const FONT_SIZE_RELIC_TITLE := 20    # Serif display para nombre de reliquia
const FONT_SIZE_BODY := 15           # Cuerpo mecánico (NO bajar de 14px en 1080p)
const FONT_SIZE_META := 13           # Citas de lore en cursiva (único uso permitido de cursiva)

# Tiempos y hover
const HOVER_DELAY_FAST := 0.10       # Cartas e intención enemiga
const HOVER_DELAY_STANDARD := 0.15   # Estados, pasivas y reliquias
const HOVER_DELAY_SATELLITE := 0.45  # Sub-keywords automáticas (o instantáneo con Alt/Shift)
const FADE_IN_DURATION := 0.10
const FADE_OUT_DURATION := 0.08
const CARD_HOVER_SCALE := Vector2(1.14, 1.14)
const CARD_HOVER_LIFT_Y := -18.0
const CARD_HOVER_Z := 20
const CARD_HOVER_TWEEN := 0.12
```

---

## 4. Diccionario y formateador BBCode (`res://ui/theme/keyword_registry.gd`)
Un solo origen de verdad para colorear texto en **cartas y tooltips** sin duplicar colores a mano.

Requisitos obligatorios para el formateador:
1. Hacer **un solo paso de regex** con alternación ordenada **de mayor a menor longitud** (ej. `Plegaria Menor` antes que `Plegaria`, `1 de Fuerza` antes que `Fuerza`, `ataques` antes que `ataque`), delimitada por límites de palabra unicode (`(?<![\p{L}\p{N}])...(?![\p{L}\p{N}])`) para no romper palabras ni re-etiquetar texto que ya tenga BBCode.
2. Permitir que el diccionario devuelva también las definiciones cortas para el **tooltip satélite** (`definition_bbcode` y `accent_color`).
3. Ejemplo mínimo de entradas:

```gdscript
class_name KeywordRegistry

const ENTRIES: Dictionary = {
    "Plegaria Menor": {"color": "#E1CFA2", "accent": UITokens.CAT_FAITH, "def": ""},
    "Convicción":     {"color": "#E1CFA2", "accent": UITokens.CAT_FAITH, "def": "Tu próxima carta con coste cuesta 1 de energía menos."},
    "Letanía":        {"color": "#E1CFA2", "accent": UITokens.CAT_FAITH, "def": ""},
    "Plegaria":       {"color": "#E1CFA2", "accent": UITokens.CAT_FAITH, "def": ""},
    "Vulnerable":     {"color": "#D49C7E", "accent": UITokens.CAT_DEBUFF, "def": "Recibe un 50% más de daño."},
    "Fuerza":         {"color": "#C2A15D", "accent": UITokens.CAT_BUFF, "def": "Cada punto suma +1 de daño a tus ataques."},
    "Cordura":        {"color": "#B49AD6", "accent": UITokens.CAT_SANITY, "def": ""},
    "El Ojo":         {"color": "#B49AD6", "accent": UITokens.CAT_SANITY, "def": "Con menos de 25 de Cordura impone un Impulso al empezar cada turno."},
    "Impulso":        {"color": "#B49AD6", "accent": UITokens.CAT_SANITY, "def": "El Ojo juega una carta al azar de tu mano y gastas su energía."},
    "Neth":           {"color": "#B49AD6", "accent": UITokens.CAT_SANITY, "def": ""},
    "Vael":           {"color": "#D4867C", "accent": UITokens.CAT_DAMAGE, "def": ""},
    "ataques":        {"color": "#D4867C", "accent": UITokens.CAT_DAMAGE, "def": ""},
    "ataque":         {"color": "#D4867C", "accent": UITokens.CAT_DAMAGE, "def": ""},
    "hiere":          {"color": "#D4867C", "accent": UITokens.CAT_DAMAGE, "def": ""},
    "daño":           {"color": "#D4867C", "accent": UITokens.CAT_DAMAGE, "def": ""},
    "Bloqueo":        {"color": "#91B1C6", "accent": UITokens.CAT_BLOCK, "def": ""},
}
```
> Regla tipográfica: escribir porcentajes pegados (`50%`, no `50 %`) y números de daño/bono en color de la categoría cuando se trate de modificadores directos (`[color=#D4867C]27 daño[/color]`, `[color=#C2A15D]1 de Fuerza[/color]`).

---

## 5. Escena base `tooltip_panel.tscn` (Implementación exacta en Godot 4)

### 5.1 Jerarquía de nodos
```text
TooltipPanel (PanelContainer)           # mouse_filter = IGNORE, StyleBoxFlat base (sin barra lateral)
  └─ HBox (HBoxContainer)               # separation = 0, mouse_filter = IGNORE
       ├─ AccentBar (Panel)             # custom_minimum_size.x = UITokens.ACCENT_BAR_WIDTH, size_flags_vertical = EXPAND_FILL
       └─ ContentMargin (MarginContainer) # padding: left/right = PAD_X, top/bottom = PAD_Y
            └─ Body (VBoxContainer)     # separation = LINE_GAP
                 ├─ HeaderLabel (Label)          # opcional; oculto si está vacío
                 ├─ PrimaryText (RichTextLabel)  # bbcode_enabled = true, fit_content = true, scroll_active = false
                 ├─ Divider (ColorRect)          # opcional; custom_minimum_size.y = 1, color = DIVIDER
                 ├─ SecondaryHeader (Label)      # opcional (ej. "ÚLTIMO GESTO")
                 ├─ SecondaryText (RichTextLabel)# opcional; mecánico secundario
                 └─ LoreText (Label)             # opcional; cursiva, FONT_SIZE_META, TEXT_MUTED
```

### 5.2 Notas críticas de Godot 4 (no omitir)
1. **Barra lateral de color sin `clip_children`:** `StyleBoxFlat.border_color` afecta los 4 bordes con un único color. NO intentar cambiar solo `border_width_left` esperando un segundo color. Usar `AccentBar` (`Panel`) con un `StyleBoxFlat` propio que tenga `corner_radius_top_left = CORNER_RADIUS`, `corner_radius_bottom_left = CORNER_RADIUS`, radios derechos en `0`, `border_width_all = 0` y `bg_color = accent_color`.
2. **Duplicar recursos `StyleBoxFlat`:** llamar `.duplicate()` sobre el `StyleBoxFlat` antes de mutar `bg_color` para no teñir todas las instancias compartidas del `Theme`.
3. **Ajuste real de ancho (`max_width`) en `RichTextLabel`:** Godot 4 no tiene `max-width` nativo para `fit_content` + `autowrap`. Implementar este algoritmo en `tooltip_panel.gd`:
   - Setear temporalmente `autowrap_mode = TextServer.AUTOWRAP_OFF` y `custom_minimum_size.x = 0`.
   - Medir el ancho natural del texto plano sin tags (`font.get_string_size(plain_line).x` por cada línea separada por `\n`, usando el ancho máximo + `4px` de holgura).
   - Calcular `target_w = minf(natural_max_w, max_width)`.
   - Si `natural_max_w > max_width`: activar `autowrap_mode = TextServer.AUTOWRAP_WORD_SMART` y fijar `custom_minimum_size.x = max_width`.
   - Si no: mantener `AUTOWRAP_OFF` y `custom_minimum_size.x = target_w` (evita huecos vacíos a la derecha como ocurría en `Vulnerable`).
   - Luego `reset_size()` y esperar un frame (o `call_deferred`) antes de posicionar/clampear en viewport.
4. **Clamping y anti-solapamiento:** En `TooltipManager`:
   - Instanciar bajo un `CanvasLayer` (`layer = 100`).
   - Posicionar respecto al `Rect2` global del nodo objetivo + `TOOLTIP_GAP_FROM_TARGET`.
   - Si el rectángulo se sale del viewport (`VIEWPORT_MARGIN`) o cruza el `Rect2` prohibido del objetivo/HP/mano, invertir el lado preferido (ej. derecha <-> izquierda, abajo <-> arriba).
   - Clampear finalmente `position` dentro de `[VIEWPORT_MARGIN, viewport_size - tooltip_size - VIEWPORT_MARGIN]`.

---

## 6. Especificación exacta de los 5 componentes

### 6.1 Estado de Cordura — `El Ojo`
- **Acento:** `CAT_SANITY` (`#B49AD6`)
- **Ancho máx.:** `MAX_WIDTH_COMPACT` (`300px`)
- **Anclaje preferido:** Zona despejada superior sobre `Clea` (o junto al icono si no cruza el nombre `Clea` ni la barra `22 / 50`).
- **Contenido exacto:**
  - `Header`: `EL OJO · 0–24` (`CAT_SANITY`)
  - `Primary`: `Ganas [color=#C2A15D]Fuerza[/color] ([color=#D4867C]+3[/color] en tu 1.er ataque).\nAl empezar el turno sufres [color=#B49AD6]Impulso[/color].`
  - **Satélite (hover sostenido `0.45s` o `Alt`/`Shift`):** mini-tooltips separados para `Fuerza` e `Impulso`.
  - **Reubicado:** la frase `"Cada turno enemigo cuesta 3 de cordura, o 7 si te hiere."` y la definición general de tramos se mueven al hover de la barra `Cordura 0/100` del HUD superior y al `Códice`.

### 6.2 Pasiva — `Letanía`
- **Acento:** `CAT_FAITH` (`#E1CFA2`)
- **Ancho máx.:** `MAX_WIDTH_COMPACT` (`280–300px`)
- **Anclaje preferido:** Debajo de los iconos de estado / sobre el orbe de `Energía`, **alineado a la izquierda del borde de la primera carta en mano** para no tapar ninguna carta ni la barra HP de `Clea`.
- **Contenido exacto:**
  - `Header`: `LETANÍA` (`CAT_FAITH`)
  - `Primary`: `-3 [color=#B49AD6]Cordura[/color] por turno enemigo (-7 si te [color=#D4867C]hiere[/color]).\nCon ≥50: [color=#E1CFA2]Plegaria Menor[/color] prepara [color=#E1CFA2]Convicción[/color].`
  - **Satélite opcional:** `Convicción`.
  - **Eliminado:** definición extensa de `Cordura` (ya es visible en el HUD superior).

### 6.3 Hover en Carta (`Cuneiforme de Sangre`) y Tooltip de Keyword (`Vulnerable`)
- **Estado visual de la carta en hover (REEMPLAZAR actual):**
  - **Eliminar completamente** el reborde dorado extra y el halo/glow rojo exterior.
  - Conservar **únicamente el marco fino oscuro original** de la carta.
  - Aplicar foco mediante: `scale = Vector2(1.14, 1.14)`, `position.y += -18` (relativo al slot base), `z_index = 20` y sombra paralela suave (`SHADOW_CARD_HOVER`, blur medio, sin stroke exterior).
  - Transición suave con `Tween` (`0.12s`, `TRANS_CUBIC`, `EASE_OUT`).
  - Usar `KeywordRegistry` dentro del cuerpo de la carta para que `Vulnerable` se renderice en `#D49C7E` (mismo color exacto que en su tooltip).
  - *(Opcional)* Si el daño mostrado ya incluye bonos de `Fuerza` (ej. `14 DAÑO`), teñir el número de `CAT_BUFF` (`#C2A15D`) si supera el valor base o `CAT_DAMAGE` (`#D4867C`) si está penalizado.
- **Tooltip lateral de keyword:**
  - **Acento:** `CAT_DEBUFF` (`#D49C7E`)
  - **Ancho máx.:** `260–280px` (snug al texto; sin hueco muerto a la derecha)
  - **Anclaje:** Derecha de la carta elevada (`+14px`); si la carta está en el extremo derecho de la mano, invertir a la izquierda.
  - **Contenido exacto:** `[color=#D49C7E]Vulnerable[/color] recibe un [color=#D4867C]50%[/color] más de [color=#D4867C]daño[/color].`

### 6.4 Intención Enemiga — `Intérprete del Umbral`
- **Acento:** `CAT_DAMAGE` (`#D4867C`) cuando el próximo ataque causa daño (usar `CAT_BLOCK` para defensa o `CAT_SANITY` para efecto mental).
- **Ancho máx.:** `MAX_WIDTH_COMPACT` (`300px`)
- **Anclaje:** **Izquierda** del icono circular de intención con separación mínima de `16px` (`~12px` a 720p) para no invadir el velo/silueta del enemigo.
- **Contenido exacto (sin repetir `27` ni duplicar `Vael`):**
  - `Header`: `INTÉRPRETE DEL UMBRAL` (`TEXT_MUTED`)
  - `Primary`: `[color=#D4867C]Vael[/color] · Hendir\n[color=#D4867C]27 daño[/color] · Interrumpe: 2 [color=#D4867C]ataques[/color]`
  - `Divider`: `1px` `DIVIDER`
  - `SecondaryHeader`: `ÚLTIMO GESTO` (`TEXT_MUTED`)
  - `SecondaryText`: `Velo al cuello · [color=#B49AD6]Neth[/color] / Sustraer 6`

### 6.5 Reliquia — `Candelabro de Hastur`
- **Icono de reliquia:** máscara circular real (recortar PNG transparente fuera del círculo o aplicar shader/máscara circular); **eliminar el fondo cuadrado negro** alrededor del emblema.
- **Acento:** `CAT_BUFF` (`#C2A15D`) porque otorga `Fuerza` (adaptar según la categoría del efecto de cada reliquia).
- **Ancho máx.:** `MAX_WIDTH_RELIC` (`340px`, **igualar escala tipográfica al combate**, no gigante).
- **Contenido exacto:**
  - `Header / Title`: `Candelabro de Hastur` (serif display `20px`, `CAT_FAITH` `#E1CFA2` — **reemplaza el verde neón `#56AE54`**)
  - `Primary`: `Al inicio del combate,\ngana [color=#C2A15D]1 de Fuerza[/color] permanente.`
  - `Divider`: `1px` `DIVIDER`
  - `LoreText`: `"La llama no alumbra. Revela."` (cursiva, `13px`, `TEXT_MUTED`)
  - **Eliminado:** `"La llama de Carcosa ilumina tus golpes."` (resultaba ambigua como falsa regla mecánica).

---

## 7. Criterios de aceptación (QA antes de dar por terminado)
- [ ] Ningún tooltip de estado o pasiva tapa el nombre `Clea`, su barra `22 / 50`, ni las cartas vecinas.
- [ ] Ninguna intención enemiga repite el número de daño ni el nombre de la postura en líneas consecutivas.
- [ ] Al hacer hover en cualquier carta no aparece ningún borde dorado ni glow rojo adicional; solo elevación (`1.14x`), `z_index` superior y sombra oscura suave.
- [ ] Todas las palabras clave comparten el mismo color hex en cartas, tooltips principales, intenciones, reliquias y satélites.
- [ ] El icono de `Candelabro de Hastur` se recorta limpiamente en círculo sin cuadrado oscuro detrás, y su tooltip comparte el mismo fondo, borde, padding y escala de fuente que el resto del combate.
- [ ] `TooltipManager` responde sin parpadeo al mover el mouse, soporta cambio rápido entre cartas (`HOVER_DELAY_FAST`) y nunca se sale del viewport en `1280×720`, `1920×1080` ni `2560×1440`.
- [ ] Los tooltips satélite aparecen con `Alt`/`Shift` o tras `0.45s` de hover sostenido y desaparecen limpiamente al salir del objetivo.