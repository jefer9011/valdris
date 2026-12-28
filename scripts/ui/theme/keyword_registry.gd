class_name KeywordRegistry
extends RefCounted

const GROUPS := {
	UITokens.CAT_DAMAGE: ["daño","ataques","ataque","Vael","hiere","reflejo","a vida"],
	UITokens.CAT_BUFF: ["Fuerza","1 de Fuerza","Descarta","Descartar","Descarte","Descartes","Ascua"],
	UITokens.CAT_DEBUFF: ["Atadura","Orva","Herejía","Agotado","Agotados","Agotan","Agota","Agotar","Agotada","Agotadas","Vulnerable","Débil","debil","Maldición","Herida","Heridas","Aturdido"],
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
	"agotar":"Retira la carta del combate actual. Volverá a tu mazo en el próximo combate.",
	"atadura":"Mientras dure, Cosechar inflige daño adicional.",
	"orva":"Maldición que suma 8 de daño al ataque del Intérprete. Plegaria o Absolución la disipan.",
	"descartar":"La carta va al descarte. Podrás volver a robarla cuando se baraje esa pila.",
	"cordura":"Mide la estabilidad de Clea y cambia los efectos de algunas cartas. Con menos de 25, el Ojo puede jugar una carta al azar al inicio del turno.",
	"heridas":"Cada punto de vida perdido suma una Herida, hasta 6. Diezmo las consume para aumentar el daño.",
	"herejía":"Potencia la próxima Égida del Rey con 5 de daño adicional. Se consume al usarla.",
	"ascua":"La próxima vez que ganes Luz, recibes también 3 de Bloqueo.",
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

const ALIAS={
	"agota":"agotar","agotan":"agotar","agotada":"agotar","agotadas":"agotar","agotado":"agotar","agotados":"agotar",
	"descarta":"descartar","descarte":"descartar","descartes":"descartar","herida":"heridas","impulsos":"impulso"
}

static func definition_bbcode(word:String) -> String:
	var clave:=word.to_lower()
	return rich(DEFINITIONS.get(ALIAS.get(clave,clave),""))

# Solo se analiza la regla de la carta, nunca el lore ni las definiciones generadas.
static func glosario(data:CardData,vista:String="",sellada:=false)->Dictionary:
	prepare()
	var palabras:={}
	var texto:=data.description.replace("Exhaust","Agotar")+" "+vista
	for hit in pattern.search_all(texto):
		var termino:=hit.get_string(1).to_lower()
		palabras[ALIAS.get(termino,termino)]=true
	if data.is_exhaust() or data.exhaust_random_sanity:palabras["agotar"]=true
	if data.sanity_restore!=0 or data.sanity_loss!=0 or data.bonus_block_high_sanity!=0 or data.bonus_block_low_sanity!=0 or sellada or palabras.has("impulso"):
		palabras["cordura"]=true
	if data.block>0:palabras["bloqueo"]=true
	if data.vulnerable_apply>0:palabras["vulnerable"]=true
	if data.strength_gain>0:palabras["fuerza"]=true
	if data.is_sacred():palabras["sagrada"]=true
	if data.id=="bv_golpe":palabras["fe"]=true
	if data.id=="bv_cilicio":palabras["heridas"]=true
	if data.id=="bv_rito":palabras.erase("fe") # Aquí designa la escuela del mazo.
	var resultado:={}
	for nombre in ["Agotar","Descartar","Cordura","Impulso","Contener","Convicción","Heridas","Luz","Fe","Herejía","Ascua","Bloqueo perfecto","Bloqueo","Vulnerable","Atadura","Orva","Fuerza","Sagrada"]:
		if palabras.has(nombre.to_lower()):resultado[nombre]=DEFINITIONS[nombre.to_lower()]
	if data.id=="bv_contricion":
		resultado["Agotar"]="Contrición sale del combate tras jugarla. Volverá a tu mazo en el próximo combate."
		resultado["Descartar"]="La otra carta, la de más a la derecha, va al descarte. Podrás robarla de nuevo cuando se baraje esa pila."
	return resultado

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
