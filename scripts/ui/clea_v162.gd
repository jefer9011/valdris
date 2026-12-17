extends Node2D
## Secuencias RGBA del compositor V162. Pivote común en el apoyo de los pies.
const TILE := 448
const FOOT := Vector2(224,397)
const TEMPO := {"light":0.54,"heavy":0.70,"brace":0.48,"hurt":0.344,"hurt_h":0.594,
	"block":0.49,"break":0.344,"crush":0.594,"death":1.801}
const FALL := [0.154,0.326,0.482,0.730,0.925,1.058,1.206,1.801]
var sheets := {}
var action := ""
var elapsed := 0.0
var breath := 0.0
var guard := 0.0
var protected := false
var reach := 0.0
var height := 0.0
var follow:=Vector2.ZERO
var fx := ""
var fx_time := 0.0
var fx_at := Vector2.ZERO
var impact_at := Vector2.ZERO
var start_guard := 0.0
var active_frame := 0
var halo_time:=0.0

func _ready() -> void:
	for key in TEMPO.keys()+["idle","guard","lift","fx0","fx1","fx2","fx3","fx4","fx5","fx6"]:
		sheets[key] = load("res://art/clea/"+key+".png")
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

func start(key: String) -> void:
	if action == "death": return
	action = key
	elapsed = 0.0
	if key == "death": fx = ""
	queue_redraw()

func effect(key: String, point := Vector2.ZERO) -> void:
	if action == "death": return
	if key=="fx5": halo_time=0.88
	fx = key
	fx_at = point
	fx_time = 0.0

func ritual(data: CardData) -> void:
	if data.damage > 0: return
	match data.id:
		"bv_cenizas","cenizas_de_ur","bv_rito": effect("fx4")
		"bv_plegaria","plegaria_menor","bv_voto": effect("fx3")
		_: effect("fx1" if data.block > 0 else "fx5")
	if data.block > 0 and action.is_empty() and guard >= 0.95: start("brace")

func strike(target: EnemyVisual, heavy: bool) -> void:
	if action == "death": return
	var rect := target.sprite_container.get_global_rect()
	var center := to_local(rect.get_center())
	reach = maxf(0.0,center.x-121)
	height = clampf(center.y+(42 if heavy else 149),-30,112)
	impact_at = Vector2(reach+121,height-(42 if heavy else 149))
	start_guard = guard
	AudioManager.cue_162("pesado" if heavy else "ataque")
	start("heavy" if heavy else "light")
	guard = 1.0

func reaction(blocked: int, lost: int) -> void:
	if blocked > 0:
		start("block" if protected else ("crush" if lost >= 10 else "break"))
	elif lost > 0:
		start("hurt_h" if lost >= 10 else "hurt")

func _process(delta: float) -> void:
	halo_time=maxf(0.0,halo_time-delta)
	breath = fmod(breath+delta,1.85)
	if not fx.is_empty():
		fx_time += delta
		if fx_time >= 0.48: fx = ""
	if not action.is_empty():
		elapsed += delta
		if elapsed >= TEMPO[action]:
			if action == "death":
				set_process(false)
			else:
				guard = 1.0 if action in ["light","heavy","brace","block"] else 0.0
				action = ""
	else:
		guard = move_toward(guard,1.0 if protected else 0.0,delta/0.20)
	queue_redraw()

func tile(key: String, frame: int, pos: Vector2) -> void:
	var shade:=Color.WHITE
	if key.begins_with("fx"):
		shade=Color(1,.87,.74,.82*smoothstep(0,.062,fx_time)*(1-smoothstep(.35,.48,fx_time)))
	var cell:int=sheets[key].get_width()/4
	var origin := Vector2(frame%4,frame/4)*cell
	draw_texture_rect_region(sheets[key],Rect2(pos,Vector2(TILE,TILE)),Rect2(origin,Vector2(cell,cell)),shade)

func _draw() -> void:
	var pose := action
	var shift := Vector2.ZERO
	var lift := 0.0
	if pose.is_empty():
		if guard > 0 and guard < 1:
			pose = "lift"
			active_frame = roundi(11*guard)
		else:
			pose = "guard" if guard >= 1 else "idle"
			active_frame = int(breath/1.85*12)%12
	else:
		var u := minf(1.0,elapsed/float(TEMPO[pose]))
		var count: int = sheets[pose].get_height()/(sheets[pose].get_width()/4)*4
		active_frame = roundi(u*(count-1))
		if pose == "death":
			active_frame = 0
			while active_frame < 7 and elapsed >= FALL[active_frame]: active_frame += 1
		elif pose in ["light","heavy"]:
			var t := u*2.0
			var heavy := pose == "heavy"
			var travel := smoothstep(0.16,0.77,t) - smoothstep(1.20,1.75,t)
			if not heavy: travel = smoothstep(0.18,0.99,t)-smoothstep(1.15,1.74,t)
			var arc := (41 if t<=1 else 67) if heavy else (22 if t<=1 else 43)
			lift = sin(PI*travel)*arc*0.64
			shift = Vector2(reach,clampf(height,-18,9))*travel
			if u < 0.085 and start_guard < 1:
				pose = "lift"
				active_frame = roundi(11*lerpf(start_guard,1.0,smoothstep(0.0,0.085,u)))
			# Espacio para el arma bajo la cabecera en el arco de vuelta.
			if heavy and t > 1.0: lift *= 0.62
	follow=shift-Vector2(0,lift)
	draw_set_transform(shift,0,Vector2(1,0.12))
	for i in 8:
		draw_circle(Vector2.ZERO,108.0-i*8,Color(0.02,0.01,0.008,0.13-lift/460.0))
	draw_set_transform(Vector2.ZERO)
	tile(pose,active_frame,shift-FOOT-Vector2(0,lift))
	if halo_time>0 and pose in ["guard","idle","lift"]:
		var strength:=sin(PI*halo_time/0.88)
		var halo:=Vector2(30 if pose=="idle" else 11,-247-8*(1-halo_time))
		draw_set_transform(halo,0,Vector2(1,0.24))
		for n in 4:
			draw_arc(Vector2.ZERO,37+n,0,TAU,56,Color(1,.78,.36,strength*(.88 if n==0 else .13)),1.1,true)
		draw_set_transform(Vector2.ZERO)
		for i in range(-2,3):
			var base:=halo+Vector2(i*14,4-abs(i)*2)
			var tip:=base+Vector2(2*i,-strength*(21-4*abs(i)))
			draw_line(base,tip,Color(1,.77,.32,.84*strength),1.25,true)
			draw_circle(tip,1.65,Color(1,.9,.6,strength))
	if not fx.is_empty():
		var anchor := Vector2(224,304)
		if fx == "fx0": anchor.y = 224
		if fx == "fx2": anchor.y = 304
		tile(fx,mini(15,int(fx_time/0.48*16)),fx_at-anchor)

