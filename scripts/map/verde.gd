extends RefCounted
const ROWS=["JJJ","PAT","JCJ","ATR","CHJ","TRA","HIC","ART","IKH","RTA","KWC","TRA","WFK","TRA","DDD"]
const FOES={"J":"jauria","C":"palido","H":"cosechador","I":"interprete","K":"capitan","W":"testigo","F":"segador","D":"bailarin"}
const DOORS={1:"X",5:"A",7:"Y",8:"A",9:"A",11:"Z"}
const ROOMS={
	"?":["Desconocida","Misterio","Una señal sin traducir. Puede anunciar una decisión o un combate.","M8 10C8 -1 26 0 24 11C23 16 16 15 16 21M16 25L19 28L16 31L13 28Z"],
	"B":["Combate","Enemigo común","Una presencia hostil bloquea el camino.","M3 3L9 5L26 24M19 26L26 19M24 24L29 29M29 3L23 5L6 24M13 26L6 19M8 24L3 29"],
	"E":["Élite","Encuentro peligroso","Un adversario formidable custodia una reliquia.","M4 3L12 10L16 5L20 10L28 3L25 16L27 20L21 24L20 29H12L11 24L5 20L7 16Z M9 15L14 18M23 15L18 18M16 21V27"],
	"Q":["Tesoro","Arca del diezmo","Entre los sellos rotos queda una bolsa con 24 monedas de oro.","M3 14V10Q3 6 8 6H24Q29 6 29 10V26H3Z M3 14H13M19 14H29 M13 12H19V19H13Z M8 7V25M24 7V25"],
	"V":["Jefe","Fin del anillo","Tras el último paso del baile, siete voces toman aliento.","M3 8L11 15L16 3L21 15L29 8L25 24H7Z M8 28H24M16 15L19 19L16 22L13 19Z"],
	"J": ["Jauría", "Combate", "Tres sabuesos de tinta. El primero fortalece al segundo mientras siga vivo.", "M4 24L10 10 16 18 22 10 28 24 16 29Z M4 8L7 4M16 10V3M28 8L25 4"], "C": ["Caballero Pálido", "Combate", "El segundo ataque alimenta Estocada. Lee su intención antes de gastar tu última energía.", "M6 15L9 6 16 3 23 6 26 15 22 25 16 29 10 25ZM8 14L16 17 24 14M16 17V28"], "H": ["Cosechador", "Élite", "En los trigales, guarda 9 de bloqueo cuando anuncie Atar. Absolución elimina Vulnerable.", "M16 30V8M16 11Q9 7 16 2Q23 7 16 11ZM16 19Q6 19 5 10Q14 10 16 19Q26 19 27 10Q18 10 16 19M16 26L6 21M16 26L26 21"], "I": ["Intérprete", "Élite", "Sus gestos anuncian el peligro. Con menos de 50 de cordura comprendes una palabra. Bajo 25, las tres.", "M16 2L28 16 16 30 4 16ZM16 9L21 16 16 23 11 16Z"], "K": ["Capitán del Velo", "Élite", "Guardia responde al golpe. Su Espejo devuelve el primer ataque y carga la siguiente Aguja si lo dejas intacto.", "M5 6Q16 12 27 6L24 22 16 29 8 22ZM9 13L14 15M23 13L18 15M12 21Q16 25 20 21M16 7V1"], "W": ["Testigo de la Obra", "Élite", "El ojo abisal tiene la vida. Interrumpir el cuello deshace una mirada. Veredicto baja de 21 a 9.", "M2 16Q16 -1 30 16Q16 33 2 16ZM10 16A6 6 0 1 0 22 16A6 6 0 1 0 10 16M16 2V6M16 26V30"], "F": ["Último Segador", "Élite mayor", "Dos fases en el trigal. Al quedar con 37 de vida o menos, sus ataques ganan 5 de daño.", "M8 29L21 5M6 7Q25 1 29 22Q21 11 4 12ZM5 24L14 28"], "D": ["Bailarín del Velo", "Jefe del acto", "78 de vida. Ante Filo, evita jugar una tercera carta. Dos ataques debilitan Contradanza. Bloquea 9 ante Llanto. En Coda suma 3 de daño.", "M3 8L11 15 16 3 21 15 29 8 25 24H7ZM8 28H24M16 15L19 19 16 22 13 19Z"], "R": ["Refugio", "Descanso", "Recupera vida o reza para recuperar cordura. Con 20 de oro puedes comprar provisiones.", "M15 28Q-1 24 12 10L13 18Q21 13 17 2Q37 24 15 28ZM16 28Q10 24 18 19L20 25"], "P": ["Pacto", "Decisión", "Ofrenda Dorada entra en el mazo. El refugio cura 11 en vez de 15 y el bálsamo 12 en vez de 16.", "M9 7A9 9 0 1 0 24 22Q5 29 9 7ZM23 4V14M18 9H28"], "A": ["Augurio", "Decisión", "Un nombre en el registro del diezmo. Decide entre cordura, oro o una carta.", "M3 6Q9 4 16 9Q23 4 29 6V25Q22 23 16 28Q10 23 3 25ZM16 9V27"], "T": ["Botica", "Mercado", "Bálsamo e incienso por 24 de oro. Olvida una carta por 40 de oro si quedan más de seis.", "M11 4H21M13 4V13L5 25Q5 29 9 29H23Q27 29 27 25L19 13V4M10 19H22"], "X": ["La brecha del diezmo", "Umbral oculto", "Gana 30 de oro. Pierde 8 de cordura. Dejas atrás el pacto y el augurio.", "M16 2L29 16L16 30L3 16Z M9 16Q16 6 23 16Q16 26 9 16Z", "Los segadores esconden en el trigo la paga de los ausentes. El capataz se acerca con una hoz para abrir el escondite."], "Y": ["El pozo de los nombres", "Umbral oculto", "Recupera 14 de vida. Tu cordura cae a cero.", "M16 2L29 16L16 30L3 16Z M9 16Q16 6 23 16Q16 26 9 16Z", "Los cirujanos lavan sus vendas en este pozo. Cada herida que se cierra borra un nombre de los registros. En la sala de altas esperan doce personas sin papeles."], "Z": ["La casa del juramento", "Umbral oculto", "Entrega 24 de oro. Recupera 30 de cordura y 8 de vida.", "M16 2L29 16L16 30L3 16Z M9 16Q16 6 23 16Q16 26 9 16Z", "En el hospicio alquilan el descanso de los enfermos. Por cada moneda que cae en la bandeja, alguien se despierta en la sala de arriba."]}
const SHORT={"K":"Capitán","W":"Testigo","C":"Caballero","F":"Segador","D":"Bailarín","X":"Vael","Y":"Neth","Z":"Orva"}
const TYPE=MapNodeData.NodeType
static var icons:Dictionary={}

static func generate(key:int)->MapData:
	var map:=MapData.new()
	map.encounter_distribution_version=162
	var rng:=RandomNumberGenerator.new()
	rng.seed=key
	var opening:=["J","C","?"]
	for k in [2,1]:
		var pick:=rng.randi_range(0,k)
		var swap:String=opening[k]
		opening[k]=opening[pick]
		opening[pick]=swap
	var secret:String=["J","C","A"][rng.randi_range(0,2)]
	var previous:=[]
	for i in 15:
		var row:=[]
		var branch:=rng.randi_range(0,1)
		var extra:=rng.randf()<.45
		var shifts:=[rng.randi_range(0,1),rng.randi_range(1,2)]
		var drift:=rng.randf_range(-68.,68.)
		for lane in 4:
			if i==14 and lane!=1: continue
			if lane==3 and not DOORS.has(i): continue
			var mirror:=((key >> (i*2)) ^ i)&1
			var z:String=DOORS[i] if lane==3 else ROWS[i][2-lane if mirror else lane]
			if i==0:z=opening[lane]
			if lane!=3 and i in [5,9] and z=="A":z="Q"
			var encounter:=secret if z=="?" else z
			var n:=MapNodeData.new()
			n.column=i
			n.row=lane
			var x:float=960. if i==14 else ([240,909,1578,1900][lane]+drift+rng.randf_range(-70.,70.) if lane!=3 else 1900.)
			if i in [5,8,9]:x=[165.,696.,1227.,1758.][lane]+drift*.45
			n.position=Vector2(x,134+(14-i)*222)
			n.visual_symbol=z
			if lane==3 and z!="A": n.sanity_requirement_max=49 if z=="X" else 24
			n.type=TYPE.EVENT
			if z=="R": n.type=TYPE.REST
			if FOES.has(encounter):
				n.type=TYPE.BOSS if z=="D" else (TYPE.COMBAT if encounter in ["J","C"] else TYPE.ELITE)
				n.target_enemy="res://resources/umbral/"+FOES[encounter]+".tres"
			for parent in previous:
				var link:bool=i==14 or parent.row==lane
				if lane==3:link=parent.row==2
				elif parent.row==3:link=lane==2
				elif absi(parent.row-lane)==1:
					var gap:=mini(lane,parent.row)
					link=link or ((extra or gap==branch) and shifts[gap]==parent.row)
				if link:
					parent.connections.append(map.nodes.size())
			map.nodes.append(n)
			row.append(n)
		previous=row
	return map

static func green()->bool:
	return RunState.letania and RunState.current_map!=null and RunState.current_map.encounter_distribution_version==162

static func gold()->int:
	return RunState.run_metrics.get("gold",0)

static func route(n:MapNodeData)->String:
	if not n or n.column<4 or n.column>12 or n.row not in [0,2]: return ""
	if n.visual_symbol in ["J","C"]: return "Sello"
	return "Eco" if n.visual_symbol in ["H","I","K","W"] else ""

static func mark(z:String)->String:
	match z:
		"J","C":return "B"
		"H","I","K","W","F":return "E"
		"D":return "V"
		"A","P","X","Y","Z":return "?"
	return z

const STELLAR={
	"J":"M3 5L12 11L16 8L20 11L29 5L25 19L16 29L7 19Z M8 14L13 17M24 14L19 17M13 22L16 25L19 22 M16 1V6 M13 4H19",
	"C":"M16 2L26 9L24 22L16 30L8 22L6 9Z M6 12L16 17L26 12M16 17V29 M16 5V12M13 9H19",
	"A":"M2 9Q9 6 16 12Q23 6 30 9V26Q22 23 16 29Q10 23 2 26Z M16 12V29 M16 1V8 M12 5H20 M6 14L12 16M20 16L26 14",
	"P":"M19 3A13 13 0 1 0 29 20Q9 26 19 3Z M25 4L26 9L31 10L26 11L25 16L24 11L19 10L24 9Z",
	"T":"M11 3H21 M13 3V12L4 25L7 29H25L28 25L19 12V3 M10 18H22 M16 20V26 M13 23H19",
	"R":"M16 2C24 11 8 13 25 9Q34 26 16 30Q1 28 6 13L10 17Q10 8 16 2Z M16 17L19 24L16 28L13 24Z"
}
static func icon(z:String)->Texture2D:
	if not icons.has(z):
		var img:=Image.new()
		img.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 32 32"><path fill="none" stroke="white" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round" d="'+str(STELLAR.get(z,ROOMS[z][3]))+'"/></svg>')
		icons[z]=ImageTexture.create_from_image(img)
	return icons[z]

static func choices(z:String)->Array:
	var heal:=11 if RunState.pacto_grano else 15
	var balm:=12 if RunState.pacto_grano else 16
	match z:
		"Q": return [["Recoger la bolsa · +24 oro",0,0,24,"treasure"]]
		"P": return [["Sellar la deuda · Ofrenda Dorada · Refugio +11 · Bálsamo +12",0,0,0,"pact"],["Devolver el oro · +8 cordura",0,8,0,"return"]]
		"A": return [["Cerrar el libro · +14 cordura",0,14,0,"close"],["Vender la página · +26 oro · −8 cordura",0,-8,26,"sell"],["Copiar un nombre · Cera de los Pálidos · −8 cordura",0,-8,0,"wax"]]
		"R": return [["Descansar · +%d vida"%heal,heal,0,0,"heal"],["Rezar · +24 cordura",0,24,0,"sanity"]]
		"T":
			var opts:=[["Bálsamo · 24 oro · +%d vida"%balm,balm,0,-24,"balm"],["Incienso · 24 oro · +25 cordura",0,25,-24,"incense"],["Conservar el oro",0,0,0,"skip"]]
			# La carta concreta se elige después, en el selector del mazo (map_ui._pick_removal).
			if not removable_cards().is_empty():
				opts.append(["Olvidar una carta · 40 oro · Elige qué carta abandona tu mazo",0,0,-40,"remove"])
			return opts
		"X": return [["Cruzar la brecha · +30 oro · −8 cordura",0,-8,30,"breach"]]
		"Y": return [["Entregar el nombre · +14 vida · Cordura a cero",14,-RunState.player_current_sanity,0,"well"]]
		"Z": return [["Jurar · 24 oro · +30 cordura · +8 vida",8,30,-24,"oath"]]
	return []

## Una copia por carta que puede olvidarse en la botica. Vacío si el mazo tiene 6 o menos.
static func removable_cards()->Array[CardData]:
	var result:Array[CardData]=[]
	if RunState.current_deck.size()<=6: return result
	var seen:=[]
	for card in RunState.current_deck:
		if card.id=="bv_ofrenda" or card.id in seen: continue
		seen.append(card.id)
		result.append(card)
	return result

static func apply(opt:Array)->bool:
	if gold()+opt[3]<0 or (opt[4]=="pact" and RunState.pacto_grano): return false
	if opt[4]=="remove":
		if opt.size()<6 or RunState.current_deck.size()<=6 or opt[5].id=="bv_ofrenda" or not RunState.current_deck.has(opt[5]): return false
		RunState.current_deck.erase(opt[5])
	var vida:=RunState.player_current_health
	var mente:=RunState.player_current_sanity
	if opt[4]=="wax": RunState.current_deck.append(preload("res://resources/letania/cera.tres"))
	if opt[4]=="pact": RunState.aceptar_deuda_fc()
	if opt[4]=="sanity": RunState.record_metric("rest_action",{"action":"sanity"})
	RunState.run_metrics.gold=gold()+opt[3]
	RunState.player_current_health=mini(RunState.player_max_health,RunState.player_current_health+opt[1])
	RunState.player_current_sanity=clampi(RunState.player_current_sanity+opt[2],0,RunState.player_max_sanity)
	AudioManager.cambios(RunState.player_current_health-vida,RunState.player_current_sanity-mente,opt[3])
	RunState.record_metric("green_choice",{"choice":opt[4],"gold":gold()})
	return true


# Resolve only on entry. Saved nodes keep their actual opponent across branches.
const ACOLITOS := "res://resources/enemies/los_acolitos_divididos.tres"
const PENITENTES := [ACOLITOS,"res://resources/umbral/golpea.tres","res://resources/umbral/llora.tres"]
const PESADOR := "res://peso/pesador.tres"
const ELITES_RELEVABLES := [
	"res://resources/umbral/cosechador.tres",
	"res://resources/umbral/interprete.tres",
	"res://resources/umbral/testigo.tres",
]
const NEW_FOES=["res://eco/espigadora.tres","res://sastre/descosido.tres"]
const GLASS := "res://glass/portadora.tres"
const COMMON_POOL := ["res://resources/umbral/palido.tres", "res://resources/umbral/jauria.tres",
	"res://eco/espigadora.tres", "res://sastre/descosido.tres", GLASS]
const GLASS_POOL_PERCENT := 65

# Separate roll per expedition. Inspecting a branch never consumes combat RNG.
static func _rotating_pool(node:MapNodeData, original:String, expedition:int)->String:
	var remaining:=COMMON_POOL.duplicate()
	for visited in RunState.current_map.nodes:
		if visited.is_visited:remaining.erase(visited.target_enemy)
	if remaining.size()==COMMON_POOL.size() or remaining.is_empty():return original
	var picker:=RandomNumberGenerator.new()
	picker.seed=expedition*7919+node.column*151
	return remaining[picker.randi_range(0,remaining.size()-1)]

static func rival_for(node:MapNodeData)->String:
	var original:=node.target_enemy
	# La ruta efectivamente recorrida decide el relevo. El mapa guarda el rival resuelto.
	if node.is_visited: return original
	# Sólo relevar al Capitán repetido en las últimas bifurcaciones.
	if node.type==MapNodeData.NodeType.ELITE and node.column>=10 and original=="res://resources/umbral/capitan.tres":
		var repetido:=false
		var disponibles:=PENITENTES.duplicate()
		for anterior in RunState.current_map.nodes:
			if not anterior.is_visited or anterior.column>=node.column:continue
			if anterior.target_enemy==original:repetido=true
			disponibles.erase(anterior.target_enemy)
		if repetido and not disponibles.is_empty():
			return disponibles[posmod(int(RunState.run_metrics.get("green_seed",0)),disponibles.size())]
	if node.type == MapNodeData.NodeType.ELITE and original in ELITES_RELEVABLES:
		var seen := false
		for past in RunState.current_map.nodes:
			if not past.is_visited or past.column >= node.column: continue
			if past.target_enemy == PESADOR: return original
			if past.target_enemy == original: seen = true
		return PESADOR if seen else original
	if original not in ["res://resources/umbral/palido.tres","res://resources/umbral/jauria.tres"]:return original
	var expedition:=int(RunState.run_metrics.get("green_seed",0))
	var eligibility:=RandomNumberGenerator.new()
	eligibility.seed=expedition ^ 0x716A95
	if eligibility.randi_range(0,99)<GLASS_POOL_PERCENT:
		return _rotating_pool(node,original,expedition)
	var repeated:=false
	var used:=[]
	for visited in RunState.current_map.nodes:
		if not visited.is_visited:continue
		if visited.target_enemy==original:repeated=true
		if visited.target_enemy in NEW_FOES:used.append(visited.target_enemy)
	if repeated:
		var first:=int(RunState.run_metrics.get("green_seed",0))%2
		for i in 2:
			var path:String=NEW_FOES[(first+i)%2]
			if path not in used:return path
	return original
