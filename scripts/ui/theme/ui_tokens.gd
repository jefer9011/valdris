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
const HOVER_DELAY_CARD := 0.55       # Foco continuo en una carta de la mano
const HOVER_DELAY_FAST := 0.10       # Intención enemiga
const HOVER_DELAY_STANDARD := 0.15   # Estados, pasivas y reliquias
const HOVER_DELAY_SATELLITE := 0.45  # Sub-keywords automáticas (o instantáneo con Alt/Shift)
const CARD_HELP_FADE := 0.15
const CARD_EXIT_FADE := 0.105
const FADE_IN_DURATION := 0.10
const FADE_OUT_DURATION := 0.08
const CARD_HOVER_SCALE := Vector2(1.14, 1.14)
const CARD_HOVER_LIFT_Y := -18.0
const CARD_HOVER_Z := 20
const CARD_HOVER_TWEEN := 0.12
