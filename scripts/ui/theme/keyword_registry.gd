class_name KeywordRegistry
extends RefCounted

const GROUPS := {
	UITokens.CAT_DAMAGE: ["daño","ataques","ataque","Vael","hiere","reflejo","a vida"],
	UITokens.CAT_BUFF: ["Fuerza","1 de Fuerza"],
	UITokens.CAT_DEBUFF: ["Vulnerable","Débil","debil","Maldición","Herida","Heridas","Aturdido"],
	UITokens.CAT_SANITY: ["Cordura","El Ojo","Impulso","Impulsos","Neth","Locura","Contener"],
	UITokens.CAT_FAITH: ["Letanía","Plegaria Menor","Plegaria","Convicción","Fe","Sagrada","Luz","Energía"],
	UITokens.CAT_BLOCK: ["Bloqueo perfecto","Bloqueo","bloqueado","escudo"]
}
const DEFINITIONS := {
	"bloqueo perfecto":"Absorber un impacto completo y quedar con 0 de Bloqueo. Se premia una vez por turno enemigo.",
	"sagrada":"Etiqueta de carta. Algunos poderes y reliquias dan bonificaciones al jugar cartas sagradas.",
	"fe":"Cera de los Pálidos prepara +4 de daño para el próximo Golpe Consagrado. El golpe consume Fe.",
	"luz":"Se acumulan hasta 3 puntos de Luz. Juicio del sol consume toda la Luz e inflige +5 de daño por punto.",
	"convicción":"Una vez preparada, reduce en 1 de Energía el coste de la siguiente carta de coste positivo del turno.",
	"vulnerable":"Aumenta un 50% el daño recibido de los ataques.",
	"fuerza":"Cada punto suma 1 de daño a los ataques.",
	"el ojo":"Con menos de 25 de Cordura impone un Impulso al empezar cada turno.",
	"impulso":"El Ojo juega una carta al azar de la mano y consume la Energía correspondiente.",
	"bloqueo":"Absorbe daño hasta el siguiente turno de quien lo obtiene.",
	"energía":"Se gasta al jugar cartas y se recarga cada turno.",
	"agota":"La carta sale del combate tras jugarla.",
	"contener":"Cancela el próximo Impulso del Ojo."
}
static var pattern: RegEx
static var colors := {}

static func prepare() -> void:
	if pattern: return
	for tone in GROUPS:
		for word in GROUPS[tone]: colors[word.to_lower()] = tone
	var keys := colors.keys()
	keys.sort_custom(func(a,b): return a.length() > b.length())
	var terms := "|".join(keys)
	# Las etiquetas y los segmentos ya coloreados son opacos al formateador.
	pattern = RegEx.create_from_string("(?is)\\[color=[^\\]]+\\].*?\\[/color\\](*SKIP)(*F)|\\[[^\\]]*\\](*SKIP)(*F)|(?<![\\p{L}\\p{N}])(?:(?:[+−-]?\\d+\\h+(?:de\\h+)?)?("+terms+")|\\d+\\h*%|\\+3(?= en tu 1\\.er ataque))(?![\\p{L}\\p{N}])")

static func accent_color(word:String, fallback:=UITokens.CAT_FAITH) -> Color:
	prepare()
	return colors.get(word.to_lower(),fallback)

static func definition_bbcode(word:String) -> String:
	return rich(DEFINITIONS.get(word.to_lower(),""))

static func rich(text:String) -> String:
	prepare()
	var result := ""
	var start := 0
	for hit in pattern.search_all(text):
		var tone := accent_color(hit.get_string(1),UITokens.CAT_DAMAGE)
		var token := hit.get_string()
		if token.ends_with("%"): token = token.replace(" ","").replace("\t","")
		result += text.substr(start,hit.get_start()-start)+"[color=#%s]%s[/color]"%[tone.to_html(false).to_upper(),token]
		start = hit.get_end()
	return result+text.substr(start)
