class_name Glosario
extends RefCounted
## Fuente única de las definiciones de reglas que ven tooltips, tutorial y visor de mazo.
## Un texto con %d recibe el valor del estado. Los números fijos salen de las reglas reales:
## DamageRules (bloqueo y daño), letania.gd (Luz, Heridas, Herejía) y sanity_manager.gd (umbrales).

const ENTRIES := {
	"strength": {"title": "FUERZA", "style": Tooltip.Style.MECHANIC,
		"text": "Cada ataque hace %d más de daño. No caduca durante el combate."},
	"vulnerable": {"title": "VULNERABLE", "style": Tooltip.Style.STATE,
		"text": "Recibe un 50 %% más de daño de los ataques. Quedan %d turnos."},
	"weak": {"title": "DÉBIL", "style": Tooltip.Style.STATE,
		"text": "Sus ataques hacen un 25 %% menos de daño. Quedan %d turnos."},
	"block": {"title": "BLOQUEO", "style": Tooltip.Style.BLOCK,
		"text": "Absorbe %d de daño. Se pierde al inicio del turno de quien lo tiene. Los ataques que rompen escudo atraviesan parte del bloqueo."},
	"stun": {"title": "ATURDIDO", "style": Tooltip.Style.STATE,
		"text": "No puede actuar durante %d turnos. Su intención queda anulada."},
	"bound": {"title": "ATADURA", "style": Tooltip.Style.STATE,
		"text": "El Cosechador te ha atado. Su próximo Cosechar hace más daño, y aún más si no tenías 9 de bloqueo al ser atada. Absolución la rompe. Quedan %d turnos."},
	"coda": {"title": "CODA", "style": Tooltip.Style.STATE,
		"text": "Con 39 de vida o menos, el Bailarín entra en su Coda: todos sus ataques hacen 3 más."},
	"fury": {"title": "FURIA", "style": Tooltip.Style.STATE,
		"text": "Con 27 de vida o menos, el Capitán pierde la compostura: su Guardia devuelve 2 de daño en lugar de 1."},
	"charged": {"title": "CARGA", "style": Tooltip.Style.STATE,
		"text": "El Espejo no se rompió. Su próxima Aguja hace 8 más."},
	"mirror": {"title": "ESPEJO ÁUREO", "style": Tooltip.Style.STATE,
		"text": "Devuelve el daño de tu siguiente ataque y se rompe. Si sigue intacto al actuar, el Capitán gana Carga."},
	"taunt": {"title": "BURLA", "style": Tooltip.Style.MECHANIC,
		"text": "Llevas %d de 3 defensas seguidas. A la tercera, el Capitán se burla y pierde 1 de vida."},
	"late_reap": {"title": "SIEGA TARDÍA", "style": Tooltip.Style.STATE,
		"text": "Desde su quinto turno, Segar hace 3 más."},
	"desperate": {"title": "COSECHA DESESPERADA", "style": Tooltip.Style.STATE,
		"text": "Con 37 de vida o menos, sus ataques hacen 5 más."},
	"phase_two": {"title": "SEGUNDA HOJA", "style": Tooltip.Style.STATE,
		"text": "La Congregación ha abierto el telón. Sus voces golpean con el multiplicador de la segunda fase."},
	"voices": {"title": "VOCES", "style": Tooltip.Style.MECHANIC,
		"text": "Quedan %d máscaras con voz. Cada máscara rota cede su memoria a la siguiente de la rueda."},
	"core": {"title": "NÚCLEO", "style": Tooltip.Style.STATE,
		"text": "Tus ataques al núcleo de la Congregación hacen el %d %% de su daño."},
	"light": {"title": "LUZ", "style": Tooltip.Style.MECHANIC,
		"text": "Sube 1 al jugar una carta de plegaria (máximo 3). Juicio la consume: hace 5 de daño por cada Luz."},
	"wounds": {"title": "HERIDAS", "style": Tooltip.Style.STATE,
		"text": "Cada punto de vida que pierdes en combate suma 1 Herida (máximo 6). Diezmo las consume y suma ese daño."},
	"conviction": {"title": "CONVICCIÓN", "style": Tooltip.Style.MECHANIC,
		"text": "Si la preparas (tecla F), tu próxima carta de coste positivo este turno cuesta 1 de energía menos."},
	"exhaust": {"title": "AGOTA", "style": Tooltip.Style.MECHANIC,
		"text": "Tras jugarla, la carta sale del combate. Vuelve a tu mazo en el próximo combate."},
	"sacred": {"title": "SAGRADA", "style": Tooltip.Style.MECHANIC,
		"text": "Activa las sinergias de Fe de Clea."},
	"heresy": {"title": "HEREJÍA", "style": Tooltip.Style.MECHANIC,
		"text": "Se activa al jugar Cenizas de Ur o Rito de ceniza. Égida hace 5 más mientras dure."},
	"ember": {"title": "ASCUA", "style": Tooltip.Style.MECHANIC,
		"text": "Tu próxima carta que dé Luz concede además 3 de bloqueo."},
	"sealed": {"title": "SELLADA", "style": Tooltip.Style.STATE,
		"text": "El Ojo impide jugarla hasta recuperar 25 de cordura."},
	"energy": {"title": "ENERGÍA", "style": Tooltip.Style.MECHANIC,
		"text": "Cada arco encendido es 1 de energía. Jugar una carta gasta su coste. Se recupera al empezar tu turno."},
	"sanity": {"title": "CORDURA", "style": Tooltip.Style.STATE,
		"text": "La mente de Clea. Cada turno enemigo cuesta 3, o 7 si te hirió. Las cartas no cambian: cambian sus condiciones.\n\n%s"},
}

## Reglas reales por tramo: letania.gd, combat_prototype.gd (Rabia y Ojo) y card_face_rules.gd.
const SANITY_LEVELS := [
	{"min": 75, "name": "SERENA", "text": "75 o más. Escudo de la Fe bloquea 9 (con 76+). Juicio con 2 de Luz da 3 de bloqueo."},
	{"min": 50, "name": "FIRME", "text": "50 a 74. Plegaria Menor prepara Convicción. Tu segundo ataque del turno da 6 de bloqueo."},
	{"min": 25, "name": "RABIA", "text": "25 a 49. +1 Fuerza tras cada turno enemigo. El segundo ataque solo da 1 de bloqueo."},
	{"min": 0, "name": "EL OJO", "text": "0 a 24. Tu primer ataque hace 3 más, pero el Ojo sella cartas y juega una por ti al empezar el turno."},
]


static func entry(id: String) -> Dictionary:
	return ENTRIES.get(id, {})


## Texto de la entrada. `value` sustituye al %d de los estados.
static func text(id: String, value: int = 0) -> String:
	if id == "sanity": return sanity_text(value)
	var data := entry(id)
	if data.is_empty():
		push_error("Glosario: no existe la entrada '%s'" % id)
		return ""
	var raw: String = data.text
	return raw % value if raw.contains("%d") else raw


## Nombre del tramo de cordura que corresponde a `current`.
static func sanity_level(current: int) -> String:
	for level in SANITY_LEVELS:
		if current >= level.min: return level.name
	return SANITY_LEVELS[-1].name

## Una línea por nivel de cordura, resaltando el actual.
static func sanity_text(current: int) -> String:
	var lines := PackedStringArray()
	for level in SANITY_LEVELS:
		var mark := "▸ " if current >= level.min and (lines.is_empty() or not lines[-1].begins_with("▸")) else "   "
		lines.append("%s%s · %s" % [mark, level.name, level.text])
	return ENTRIES.sanity.text % "\n".join(lines)
