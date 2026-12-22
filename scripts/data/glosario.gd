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
		"text": "Cada turno enemigo cuesta 3 de cordura, o 7 si te hiere."},
}

## Reglas reales por tramo: letania.gd, combat_prototype.gd (Rabia y Ojo) y card_face_rules.gd.
## Cada tramo describe todo lo que está activo en él, no solo lo que cambia.
const SANITY_LEVELS := [
	{"min": 75, "name": "SERENA", "range": "75 o más",
		"text": "Escudo de la Fe bloquea 9. Plegaria Menor prepara Convicción. Tu segundo ataque da 6 de bloqueo."},
	{"min": 50, "name": "FIRME", "range": "50 a 74",
		"text": "Plegaria Menor prepara Convicción. Tu segundo ataque da 6 de bloqueo."},
	{"min": 25, "name": "RABIA", "range": "25 a 49",
		"text": "Ganas 1 de Fuerza tras cada turno enemigo. Tu segundo ataque solo da 1 de bloqueo."},
	{"min": 0, "name": "EL OJO", "range": "0 a 24",
		"text": "Ganas Fuerza y tu primer ataque hace 3 más, pero el Ojo te impone un impulso al empezar el turno."},
]

## Términos que se escriben en cursiva y se explican al pie del tooltip.
## Cada entrada: patrón (sin mayúsculas), nombre, color y definición de una línea.
const TERMS := [
	["impulsos?", "Impulso", "db91c5", "El Ojo juega una carta de tu mano al azar y gastas su energía."],
	["el ojo", "El Ojo", "db91c5", "Con menos de 25 de cordura te impone un impulso al empezar cada turno."],
	["conten(?:er|ido|ida)|contiene", "Contener", "99dedb", "Cancela el próximo impulso del Ojo."],
	["convicci[oó]n", "Convicción", "d6b66e", "Tu próxima carta con coste cuesta 1 de energía menos. Se prepara con Plegaria Menor o con F."],
	["luz", "Luz", "f7e3a1", "Sube 1 con cada plegaria, hasta 3. Juicio la consume."],
	["heridas?", "Heridas", "db91c5", "Suma 1 por cada punto de vida que pierdes, hasta 6. Diezmo las consume."],
	["herej[ií]a", "Herejía", "ff916f", "Se activa con Cenizas de Ur o Rito de ceniza. Égida hace 5 más."],
	["ascua", "Ascua", "ffb36b", "Tu próxima carta que dé Luz concede además 3 de bloqueo."],
	["fuerza", "Fuerza", "d6b66e", "Cada punto suma 1 de daño a tus ataques."],
	["vulnerable", "Vulnerable", "f0b36f", "Recibe un 50 % más de daño de los ataques."],
	["d[eé]bil", "Débil", "b6c69a", "Sus ataques hacen un 25 % menos de daño."],
	["aturdid[oa]", "Aturdido", "e4d3ff", "No puede actuar ese turno."],
	["bloqueo", "Bloqueo", "8ec9ea", "Absorbe daño hasta el inicio de tu próximo turno."],
	["agota(?:da|das|r)?", "Agota", "c8c0b0", "La carta sale del combate tras jugarla."],
	["energ[ií]a", "Energía", "8ee0e0", "Se gasta al jugar cartas y se recarga cada turno."],
	["cordura", "Cordura", "bda6ef", "La mente de Clea. Su tramo cambia las condiciones de tus cartas."],
]
const LETTERS := "[\\wáéíóúüñÁÉÍÓÚÜÑ]"
static var _term_regex: RegEx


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
	return raw % value if raw.contains("%d") else raw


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
	return "%s · %s.\n%s" % [level.name, level.range, level.text]

## Tabla completa de tramos, resaltando el actual. La usa la barra de cordura del HUD.
static func sanity_text(current: int) -> String:
	var lines := PackedStringArray()
	var marked := false
	for level in SANITY_LEVELS:
		var is_current: bool = not marked and current >= level.min
		marked = marked or is_current
		lines.append("%s%s · %s. %s" % ["▸ " if is_current else "   ", level.name, level.range, level.text])
	return ENTRIES.sanity.text + "\n\n" + "\n".join(lines)


## Pone en cursiva y color los términos de reglas y añade su definición al pie.
## `skip` lista nombres de términos que no se explican (el propio tema del tooltip).
static func rich(plain: String, skip: Array = []) -> String:
	if not _term_regex:
		var options := PackedStringArray()
		for term in TERMS: options.append("(" + term[0] + ")")
		_term_regex = RegEx.create_from_string("(?i)(?<!" + LETTERS + ")(?:" + "|".join(options) + ")(?!" + LETTERS + ")")
	var result := plain
	var found: Array[int] = []
	var matches := _term_regex.search_all(plain)
	for k in range(matches.size() - 1, -1, -1):
		var m: RegExMatch = matches[k]
		var index := _group(m)
		if not found.has(index): found.append(index)
		var term: Array = TERMS[index]
		var word := plain.substr(m.get_start(), m.get_end() - m.get_start())
		result = result.substr(0, m.get_start()) + "[i][color=#%s]%s[/color][/i]" % [term[2], word] + result.substr(m.get_end())
	var notes := PackedStringArray()
	found.sort()
	for index in found:
		var term: Array = TERMS[index]
		if skip.any(func(name): return str(name).to_lower() == term[1].to_lower()): continue
		notes.append("[i][color=#%s]%s[/color][/i]: %s" % [term[2], term[1], term[3]])
	if notes.is_empty(): return result
	return result + "\n[font_size=13][color=#b8ab98]" + "\n".join(notes) + "[/color][/font_size]"

static func _group(m: RegExMatch) -> int:
	for i in TERMS.size():
		if m.get_string(i + 1) != "": return i
	return 0
