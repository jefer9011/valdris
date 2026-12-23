class_name Glosario
extends RefCounted
## Fuente única de las definiciones de reglas que ven tooltips, tutorial y visor de mazo.
## Un texto con %d recibe el valor del estado. Los números fijos salen de las reglas reales:
## DamageRules (bloqueo y daño), letania.gd (Luz, Heridas, Herejía) y sanity_manager.gd (umbrales).

const ENTRIES := {
	"strength": {"title": "FUERZA", "style": Tooltip.Style.MECHANIC,
		"text": "Cada ataque inflige +%d de daño."},
	"vulnerable": {"title": "VULNERABLE", "style": Tooltip.Style.STATE,
		"text": "Recibe un 50 %% más de daño de los ataques. Quedan %d turnos."},
	"weak": {"title": "DÉBIL", "style": Tooltip.Style.STATE,
		"text": "Sus ataques hacen un 25 %% menos de daño. Quedan %d turnos."},
	"block": {"title": "BLOQUEO", "style": Tooltip.Style.BLOCK,
		"text": "Absorbe %d de daño hasta el próximo turno de quien lo tiene."},
	"stun": {"title": "ATURDIDO", "style": Tooltip.Style.STATE,
		"text": "No puede actuar durante %d turnos. Su intención queda anulada."},
	"bound": {"title": "ATADURA", "style": Tooltip.Style.STATE,
		"text": "La Atadura potencia Cosechar. Con menos de 9 de Bloqueo al recibir Atar, el daño aumenta aún más. Absolución elimina la Atadura. Quedan %d turnos."},
	"coda": {"title": "CODA", "style": Tooltip.Style.STATE,
		"text": "Con 39 de vida o menos, el Bailarín entra en su Coda: sus ataques infligen +3 de daño."},
	"fury": {"title": "FURIA", "style": Tooltip.Style.STATE,
		"text": "Con 27 de vida o menos, el Capitán pierde la compostura: su Guardia devuelve 2 de daño en lugar de 1."},
	"charged": {"title": "CARGA", "style": Tooltip.Style.STATE,
		"text": "La próxima Aguja del Capitán inflige +8 de daño."},
	"mirror_broken": {"title": "ESPEJO ROTO", "style": Tooltip.Style.STATE,
		"text": "El Capitán pierde la postura. Aguja queda sin carga y la Guardia sigue activa."},
	"mirror": {"title": "ESPEJO ÁUREO", "style": Tooltip.Style.STATE,
		"text": "Refleja el primer ataque recibido y se rompe. Si el Espejo sigue intacto al actuar, el Capitán carga Aguja."},
	"taunt": {"title": "BURLA", "style": Tooltip.Style.MECHANIC,
		"text": "Defensas consecutivas · %d/3. A la tercera, el Capitán pierde 1 de vida."},
	"late_reap": {"title": "SIEGA TARDÍA", "style": Tooltip.Style.STATE,
		"text": "Desde su quinto turno, Segar inflige +3 de daño."},
	"desperate": {"title": "COSECHA DESESPERADA", "style": Tooltip.Style.STATE,
		"text": "Con 37 de vida o menos, sus ataques infligen +5 de daño."},
	"phase_two": {"title": "SEGUNDA HOJA", "style": Tooltip.Style.STATE,
		"text": "La Congregación ha abierto el telón. Sus voces golpean con el multiplicador de la segunda fase."},
	"voices": {"title": "VOCES", "style": Tooltip.Style.MECHANIC,
		"text": "Quedan %d máscaras con voz. Cada máscara rota cede su memoria a la siguiente de la rueda."},
	"core": {"title": "NÚCLEO", "style": Tooltip.Style.STATE,
		"text": "El núcleo de La Congregación recibe el %d %% del daño de los ataques."},
	"light": {"title": "LUZ", "style": Tooltip.Style.MECHANIC,
		"text": "Plegaria Menor, Voto del alba, Absolución y Cera de los Pálidos otorgan 1 de Luz (máximo 3). Juicio del sol consume toda la Luz y suma 5 de daño por punto."},
	"wounds": {"title": "HERIDAS", "style": Tooltip.Style.STATE,
		"text": "Cada punto de vida perdido en combate suma 1 Herida (máximo 6). Diezmo las consume y suma ese daño."},
	"conviction": {"title": "CONVICCIÓN", "style": Tooltip.Style.MECHANIC,
		"text": "Al preparar Convicción, la siguiente carta de coste positivo de este turno cuesta 1 de Energía menos."},
	"exhaust": {"title": "AGOTA", "style": Tooltip.Style.MECHANIC,
		"text": "Tras jugarla, la carta sale del combate. Vuelve al mazo en el próximo combate."},
	"sacred": {"title": "SAGRADA", "style": Tooltip.Style.MECHANIC,
		"text": "Etiqueta de carta que activa efectos de poderes y reliquias."},
	"heresy": {"title": "HEREJÍA", "style": Tooltip.Style.MECHANIC,
		"text": "Cenizas de Ur, Ofrenda Dorada o un Rito de ceniza que agote una carta potencian la próxima Égida en 5 de daño."},
	"ember": {"title": "ASCUA", "style": Tooltip.Style.MECHANIC,
		"text": "La siguiente carta que otorgue Luz concede también 3 de Bloqueo."},
	"sealed": {"title": "SELLADA", "style": Tooltip.Style.STATE,
		"text": "El Ojo impide jugarla hasta recuperar 25 de cordura."},
	"energy": {"title": "ENERGÍA", "style": Tooltip.Style.MECHANIC,
		"text": "Cada arco representa 1 de Energía. La Energía se recupera al inicio de cada turno propio."},
	"sanity": {"title": "CORDURA", "style": Tooltip.Style.STATE,
		"text": "Cada turno enemigo cuesta 3 de Cordura o 7 si se pierde vida."},
}

## Reglas reales por tramo: letania.gd, combat_prototype.gd (Rabia y Ojo) y card_face_rules.gd.
## Cada tramo describe todo lo que está activo en él, no solo lo que cambia.
const SANITY_LEVELS := [
	{"min": 75, "name": "SERENA", "range": "75 o más",
		"text": "Con más de 75 de Cordura, Escudo de la Fe otorga 9 de Bloqueo. Plegaria Menor prepara Convicción. Abrir con dos ataques otorga 6 de Bloqueo, salvo si el segundo es Égida."},
	{"min": 50, "name": "FIRME", "range": "50 a 74",
		"text": "Plegaria Menor prepara Convicción. Abrir con dos ataques otorga 6 de Bloqueo, salvo si el segundo es Égida."},
	{"min": 25, "name": "RABIA", "range": "25 a 49",
		"text": "Cada turno enemigo otorga 1 de Fuerza al terminar. Abrir con dos ataques otorga 1 de Bloqueo, salvo si el segundo es Égida."},
	{"min": 0, "name": "EL OJO", "range": "0 a 24",
		"text": "Cada turno enemigo otorga 1 de Fuerza al terminar. El Ojo impone un Impulso. Con 1 a 24 de Cordura, el primer ataque suma 3 de daño o 1 si es automático."},
]

static func entry(id: String) -> Dictionary:
	return ENTRIES.get(id, {})


## Texto de la entrada. `value` sustituye al %d de los estados.
## En la cordura, `value` es la cordura actual y solo se describe el tramo actual.
static func text(id: String, value: int = 0) -> String:
	if id == "sanity": return sanity_current(value)
	var data := entry(id)
	if data.is_empty():
		push_error("Glosario: no existe la entrada '%s'" % id)
		return ""
	var raw: String = data.text
	var result := raw % value if raw.contains("%d") else raw
	if value == 1:
		result = result.replace("Quedan 1 turnos", "Queda 1 turno").replace("durante 1 turnos", "durante 1 turno").replace("Quedan 1 máscaras", "Queda 1 máscara")
	return result


static func _level(current: int) -> Dictionary:
	for level in SANITY_LEVELS:
		if current >= level.min: return level
	return SANITY_LEVELS[-1]

## Nombre del tramo de cordura que corresponde a `current`.
static func sanity_level(current: int) -> String:
	return _level(current).name

## Solo el tramo actual: lo que ve Clea bajo su retrato.
static func sanity_current(current: int) -> String:
	var level := _level(current)
	var effects := PackedStringArray()
	if current > 75: effects.append("Escudo de la Fe otorga 9 de Bloqueo.")
	if current >= 50:
		effects.append("Plegaria Menor puede preparar Convicción.")
	else:
		effects.append("+1 de Fuerza al finalizar el turno enemigo.")
	if current < 25:
		effects.append("El Ojo impone un Impulso.")
		if current > 0: effects.append("Primer ataque +3 de daño (+1 si es automático).")
	effects.append("Abrir con dos ataques da %d de Bloqueo, salvo si el segundo es Égida." % (6 if current >= 50 else 1))
	return "%s · %s\n%s" % [level.name, level.range, "\n".join(effects)]

## Tabla completa de tramos, resaltando el actual. Referencia completa para consultas fuera del combate.
static func sanity_text(current: int) -> String:
	var lines := PackedStringArray()
	var marked := false
	for level in SANITY_LEVELS:
		var is_current: bool = not marked and current >= level.min
		marked = marked or is_current
		lines.append("%s%s · %s. %s" % ["▸ " if is_current else "   ", level.name, level.range, level.text])
	return ENTRIES.sanity.text + "\n\n" + "\n".join(lines)


static func rich(plain:String, _skip:Array = []) -> String:
	return KeywordRegistry.rich(plain)
