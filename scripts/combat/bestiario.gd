extends RefCounted
## Los índices del visor viven solo durante el proceso. Las reglas, cartas y vida
## se leen de los recursos del juego. No hay un segundo motor de combate.
const Votos = preload("res://scripts/combat/votos.gd")
const Stage = preload("res://scripts/ui/ritual/escenario.gd")
const ESCENA = "res://scenes/ui/bestiario.tscn"
const COMBATE = "res://scenes/combat/combat_prototype.tscn"
const GRUPOS = ["Anillo Verde", "Élites", "Jefes", "Archivo", "Compañías"]
const INDICE = [
	["portadora","espigadora","descosido","jauria","palido"],
	["pesador","capitan","interprete","testigo","cosechador","segador","golpea","llora","los_acolitos_divididos"],
	["bailarin","coro","la_congregacion","el_guardian_del_umbral","vareth_voz_del_signo"],
	["el_cosechador","heraldo_menor","susurro_del_rey","el_escriba_sin_ojos","la_viuda_del_ladrillo","el_insepulto","custodio_de_las_urnas","penitente_del_bronce","oficiante_del_ultimo_coro"],
	["sabueso_i","sabueso_ii","sabueso_iii","los_dos_insepultos","guardia_funeraria","cortejo_del_ultimo_coro","minion_golpeador","minion_susurrador"]
]
const TITULOS = {
	"jauria":"Jauría de tinta", "coro":"La Congregación · Siete máscaras",
	"la_congregacion":"La Congregación · Clásica", "los_dos_insepultos":"Los dos Insepultos",
	"guardia_funeraria":"Guardia funeraria", "cortejo_del_ultimo_coro":"Cortejo del Último Coro",
	"el_cosechador":"El Cosechador · Clásico"
}
const RUTAS = {"los_acolitos_divididos":"resources/enemies/los_acolitos_divididos","portadora":"glass/portadora","espigadora":"eco/espigadora","pesador":"peso/pesador","descosido":"sastre/descosido",
	"sabueso_i":"resources/umbral/jauria","coro":"resources/enemies/la_congregacion"}
const SALAS = ["Propio del rival","Invernadero de vidrio","Trigal de los ecos","Perrera del Juez","Calle de la Jauría","Capilla del Umbral","Salón del Velo","Galería de la Intérprete","Tribunal Sumergido","Teatro del Velo","Umbral ritual"]
const LUGARES = ["","","","","jauria","palido","capitan","interprete","testigo","bailarin",""]
const ARTE = ["","glass/vacio","art/trigo/campo","peso/perrera","art/escenarios/jauria","art/testigo/capilla","art/escenarios/capitan","art/escenarios/interprete","art/escenarios/testigo","art/escenarios/bailarin",""]
const ORIGEN = {"los_acolitos_divididos":6,"golpea":9,"llora":7,"portadora":1,"espigadora":2,"segador":2,"cosechador":2,"pesador":3,"jauria":4,"descosido":4,
	"sabueso_i":4,"sabueso_ii":4,"sabueso_iii":4,"palido":5,"capitan":6,"interprete":7,"testigo":8,"bailarin":9,"coro":9}
const ESCUELAS = ["Fe","Martirio","Herejía","Cordura","Híbrido"]
static var grupo := 0
static var rival := 0
static var sala := 0
static var escuela := 0

static func ruta(id: String) -> String:
	var base := "resources/umbral/" if ORIGEN.has(id) else "resources/enemies/"
	return "res://" + str(RUTAS.get(id,base+id)) + ".tres"

static func titulo(id: String) -> String:
	if TITULOS.has(id): return TITULOS[id]
	return load(ruta(id)).enemy_name

static func pintura(indice: int) -> Texture2D:
	return null if ARTE[indice].is_empty() else load("res://"+ARTE[indice]+".png")

static func iniciar(id: String, lugar: int, voto: int) -> bool:
	if RunState.practice or lugar < 0 or lugar >= SALAS.size() or voto < 0 or voto >= ESCUELAS.size(): return false
	if not INDICE.any(func(lista): return id in lista): return false
	var path := ruta(id)
	if not ResourceLoader.exists(path): return false
	RunState.begin_practice(RunState.practice_device)
	RunState.dev_duel = true
	RunState.bestiario = {"id":id,"sala":lugar,"escuela":voto}
	# Partir de la baraja inicial. Nunca importar el mazo ni el pacto de una ranura.
	RunState.run_metrics = {}
	RunState.iniciar_letania()
	if voto < Votos.NAMES.size(): Votos.start(voto)
	RunState.run_metrics.listener_roll = 6
	RunState.current_map = preload("res://scripts/map/verde.gd").generate(RunState.run_metrics.green_seed)
	RunState.current_enemy_path = path
	if id == "coro":
		RunState.run_metrics.coro_seed = RunState.run_metrics.green_seed
		RunState.last_visited_node_idx = RunState.current_map.nodes.size()-1
	return true

static func montar(batalla, sala_anterior:int=-1) -> void:
	var config := RunState.bestiario
	var sala_real: int = sala_anterior if sala_anterior>=0 else config.sala
	if sala_real == 0 or (sala_anterior<0 and sala_real == ORIGEN.get(config.id,10)): return
	# Los actores conservan sus materiales de combate. Solo se cambia el decorado.
	var fondo: Control = batalla.combat_ui.ritual_layout.backdrop
	for hijo in fondo.get_children():
		if hijo is TextureRect: hijo.hide()
	batalla.madness_eye.stage_socket = Vector3(.36,.239,.28) if sala_real == 2 else Vector3(.5,.32,.27)
	if sala_real == 10: return
	if not LUGARES[sala_real].is_empty():
		Stage.mount(batalla,LUGARES[sala_real],null,false)
		return
	var imagen := TextureRect.new()
	fondo.add_child(imagen)
	imagen.name = "SalaEnsayo"
	imagen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	imagen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	imagen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	imagen.texture = pintura(sala_real)
	var material := ShaderMaterial.new()
	match sala_real:
		1:
			material.shader = load("res://glass/invernadero.gdshader")
			material.set_shader_parameter("spirits",load("res://glass/luto.png"))
		2:
			material.shader = load("res://scripts/combat/trigo.gdshader")
			material.set_shader_parameter("night",load("res://art/trigo/abismo.png"))
		3: material.shader = load("res://peso/sala.gdshader")
	imagen.material = material
	if sala_real in [1,3]:
		var parametro := "seconds" if sala_real == 1 else "time"
		imagen.create_tween().tween_method(func(t: float): material.set_shader_parameter(parametro,t),0.,86400.,86400.)
