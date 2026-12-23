extends RefCounted
const NAMES=["Fe","Martirio","Herejía","Cordura"]
const KEYS=["avanzar","escudo","golpe","plegaria","cenizas","bronce","cera","egida","ofrenda","vigilia","contricion","absolucion","represalia","mandamiento","voto","juicio","cilicio","diezmo","rito","pira","hilo","voz","replica","quiebre","retorno","ceder","medida","segunda"]
const START=[[0,1,1,2,2,2,3,3,6,14,14,15,15],[0,1,1,2,2,2,3,5,12,16,16,17,17],[0,0,1,2,2,3,4,4,7,18,18,19,19],[0,1,2,2,2,3,4,4,10,20,20,21,21]]
static func card(i:int)->CardData:
	return load("res://resources/letania/"+KEYS[i]+".tres")
static func family(c:CardData)->int:
	var i:=KEYS.find(c.id.trim_prefix("bv_"))
	return (i-14)/2 if i>=14 and i<22 else -1
static func groups(deck:Array)->Array:
	var found:=[]
	for c in deck:
		var k:=family(c)
		if k>=0 and not found.has(k): found.append(k)
	return found
static func start(k:int):
	RunState.current_deck.clear()
	for i in START[k]: RunState.current_deck.append(card(i))
	RunState.run_metrics.initial_vows=[k]
static func mix(items:Array,rng:RandomNumberGenerator):
	for i in range(items.size()-1,0,-1):
		var j:=rng.randi_range(0,i)
		var tmp=items[i]
		items[i]=items[j]
		items[j]=tmp

# Previsualizar las rutas de los recursos sin cargar ilustraciones en el hilo principal.
# Cada consulta con semilla usa su propio generador, incluso la oferta definitiva.
static func offer_indices(deck:Array,count:int,key:int)->Array[int]:
	var rng:=RandomNumberGenerator.new()
	if key>=0: rng.seed=key
	var active:=groups(deck)
	if active.is_empty(): active=RunState.run_metrics.get("initial_vows",[0,2]).duplicate()
	var base:=[5,6,7,9,10,11,12,13]
	var others:=[]
	for i in range(14,22):
		if not active.has((i-14)/2): others.append(i)
	mix(others,rng)
	mix(base,rng)
	var first:int=14+2*active[rng.randi_range(0,active.size()-1)]+rng.randi_range(0,1)
	var second:int=base.pop_back() if others.is_empty() else others.pop_back()
	var rest:=base+others+[first^1,22,23,24,25,26,27]
	mix(rest,rng)
	var indices:Array[int]=[first,second]
	for j in range(count-2): indices.append(rest[j])
	return indices

static func offer(deck:Array,count:int,key:int=-1)->Array[CardData]:
	var rewards:Array[CardData]=[]
	for i in offer_indices(deck,count,key): rewards.append(card(i))
	return rewards

