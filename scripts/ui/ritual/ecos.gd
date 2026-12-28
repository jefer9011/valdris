extends Node2D
## Segundo plano. Observa el estado del enemigo sin participar en el combate.
var battle
var place:String
var paint:ShaderMaterial
var seconds:=0.0
var tick:=-1
var intensity:=0.0
var accent:=0.0
var glimmer:GradientTexture2D

const Umbral = preload("res://scripts/ui/ritual/umbral.gd")
const Aparicion = preload("res://scripts/ui/ritual/entre_espigas.gdshader")
var espera := -1.
var visita:TextureRect
var edad := 0.
var duracion := 0.
var opacidad := 0.
var lugar := Vector2.ZERO
var alto := 0.

func _ready() -> void:
	name="Ecos"
	if place in ["segador","jauria","bailarin","capitan"] and not RunState.practice and DisplayServer.get_name()!="headless" and MapRitualDesign.motion_enabled:
		espera=Umbral.visitas_de_sesion().azar.randf_range(8.,21.)
	glimmer=GradientTexture2D.new()
	glimmer.width=96
	glimmer.height=96
	glimmer.fill=GradientTexture2D.FILL_RADIAL
	glimmer.fill_from=Vector2(.5,.5)
	glimmer.fill_to=Vector2(1,.5)
	glimmer.gradient=Gradient.new()
	glimmer.gradient.offsets=PackedFloat32Array([0,.2,.55,1])
	glimmer.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.6),Color(1,1,1,.12),Color.TRANSPARENT])

func _process(delta:float) -> void:
	seconds+=delta
	if espera>=0. or visita:_visitar(delta)
	var target:=0.0
	var strike:=false
	match place:
		"jauria":
			strike=battle.ring.clip=="bite"
		"capitan":
			target=float(battle.captain.mirror() or battle.captain.charged)
			strike=battle.captain.clip.begins_with("cross")
		"bailarin":
			target=float(battle.coro52.dark) if battle.coro52 else float(battle.dancer.coda)
			strike=battle.coro52.gesture>.6 if battle.coro52 else (battle.dancer.clip.begins_with("llanto") or battle.dancer.clip.begins_with("giro"))
		"interprete":
			target=float(battle.interpreter.known())
			strike=battle.interpreter.casting
		"testigo":
			target=float(battle.witness.cut or battle.witness.clip=="free")
			strike=battle.witness.clip.begins_with("chant")
		"segador":
			strike=battle.ring.clip in ["campo","cosechar","segar"]
	intensity=move_toward(intensity,target,delta*1.7)
	accent=move_toward(accent,float(strike),delta*(3.8 if strike else 1.3))
	if tick==int(seconds*30): return
	tick=int(seconds*30)
	if paint:
		paint.set_shader_parameter("pulse",Vector3(seconds,intensity,accent))
		if place=="testigo":
			paint.set_shader_parameter("verdict",battle.witness.COLORS[battle.witness.phase])
	queue_redraw()

func _draw() -> void:
	var view:=get_viewport_rect().size
	draw_set_transform(Vector2.ZERO,0,view/Vector2(1920,1080))
	match place:
		"jauria": orchard()
		"capitan": mirrors()
		"bailarin": theatre()
		"interprete": archive()
		"testigo": tribunal()
		"segador": harvest()

func light(at:Vector2,r:Vector2,tone:Color,alpha:float) -> void:
	draw_texture_rect(glimmer,Rect2(at-r,r*2),false,Color(tone,alpha))

func ripple(at:Vector2,radius:float,life:float,tone:Color) -> void:
	var a:=sin(life*PI)
	var r:=4+radius*life
	for dir in [-1,1]:
		var line:=PackedVector2Array()
		for j in range(-8,9):
			var u:=j*.11
			line.append(at+Vector2(u*r,dir*r*.13*sqrt(1.-u*u)+.7*sin(j*2.4+life*5.)))
		draw_polyline(line,Color(tone,.52*a),1.45,true)

func orchard() -> void:
	# La mancha bajo el portón se prolonga hacia cada miembro vivo.
	for i in 3:
		if not battle.ring.living(i): continue
		var end:Vector2=battle.ring.feet(i)*Vector2(1920,1080)/get_viewport_rect().size
		for j in 12:
			var p:=Vector2(969,499).lerp(end,j/12.)
			p.x+=sin(j*2.1+i*7)*16
			light(p,Vector2(56,9+4*sin(j+seconds)),Color("080913"),.66)
		if battle.ring.active==i and battle.ring.clip=="bite":
			ripple(end,153,clampf(battle.ring.age/.77,0.,1.),Color("cce8f0"))
	for i in 19:
		var x:=fposmod(779*i+seconds*24,2530.)-310
		light(Vector2(x,443+sin(i*16.+seconds*.6)*39),Vector2(302,43),Color("adb9c4"),.117)
	for i in 65:
		var u:=fposmod(i*.371+seconds*(.65+.045*(i%7)),1.)
		var at:=Vector2(fmod(i*393.7,1980.)-u*124,501+fmod(i*157.2,84.))
		if u<.8:
			at.y-=(.8-u)*680
			draw_line(at,at+Vector2(-5,22),Color(.75,.85,.96,.24*sin(u*PI)),1.25,true)
		else:
			ripple(at,21,(u-.8)*5,Color("97a7b1"))

func mirrors() -> void:
	# Una sola lámina de polvo de oro atraviesa el espejo descubierto.
	for i in 70:
		var u:=fposmod(i*.7236+seconds*(.066+.009*(i%3)),1.)
		var x:=1120-560*u+sin(seconds+i*17.4)*22+sin(i*7.4)*138
		var p:=Vector2(x,113+u*471)
		var a:=sin(u*PI)*(.51+.46*sin(seconds*2.7+i))
		draw_circle(p,1.1+i%3*.45,Color(1,.85,.56,a),true,-1,true)
		if i%4==1:light(p,Vector2(10,10),Color("ffe3ae"),a*.53)
	var life:=fposmod(seconds*.259,1.)
	var drop:=Vector2(1064,411+life*life*150)
	light(drop,Vector2(8,15),Color("ffd384"),sin(life*PI)*.85)
	draw_circle(drop,2.3,Color(1,.84,.57,sin(life*PI)))
	if life<.33: ripple(Vector2(1064,561),59,life*3.,Color("d3ac6a"))

func theatre() -> void:
	# Candilejas dispuestas a lo largo del escenario, en el plano de la pintura.
	for i in 5:
		var at:=Vector2(389+283*i,486)
		var flicker:=.5+.18*sin(seconds*6.+i)+.12*cos(seconds*9.+i*3)
		light(at,Vector2(39,27),Color("ff922f"),flicker*(.6+intensity*.4))
		light(at+Vector2(0,38),Vector2(8,40),Color("ffad55"),flicker*.43)
	# El llanto del Bailarín desafía la gravedad. Los pétalos siguen el mismo compás.
	for i in 46:
		var u:=fposmod(i*.75488+seconds*(.086+.009*(i%6)),1.)
		var x:=fposmod(i*833.7+u*208+sin(6*u+i)*69,1920.)
		var p:=Vector2(x,594-u*519)
		var angle:=seconds*2.7+i
		var d:=Vector2.from_angle(angle)*(4.+i%5)
		var w:=d.orthogonal()*(.43+.28*sin(angle*1.64))
		var shade:=Color("7a1423").lerp(Color("ff7054"),.33+.24*cos(i+seconds)+.35*intensity)
		draw_colored_polygon([p-d,p+w,p+d,p+d*.42-w,p-w*.7],Color(shade,.96*sin(PI*u)))
	for i in 13:
		var u:=fposmod(i*.634+seconds*.29,1.)
		var p:=Vector2(970+480*sin(4.5*i+u*.91),600-u*258)
		light(p,Vector2(6,21),Color("f2341f"),(.12+accent*.58+intensity*.26)*sin(PI*u))

func archive() -> void:
	# Los tres signos afloran juntos cuando Clea puede leer la lengua.
	if intensity>.001:
		for i in 3:
			var y:=171+82*i+sin(seconds*1.5+i)*6
			var center:=Vector2(752,y)
			light(center,Vector2(43,43),Color("b175ef"),intensity*.28)
			draw_texture_rect(battle.interpreter.RUNES[i],Rect2(center-Vector2(25,25),Vector2(50,50)),false,Color(1,.89,1,intensity*.81))
	for i in 32:
		var u:=fposmod(i*.73+seconds*(.091+.008*(i%3)),1.)
		var p:=Vector2(fmod(i*191.7,1900.)+sin(i*16+u*5)*65,531-413*u)
		var d:=Vector2.from_angle(i+sin(u*6)*1.6)*(4+i%6)
		var w:=d.orthogonal()*(.12+.18*absf(cos(u*11+i)))
		draw_colored_polygon([p-d,p+w,p+d,p-w],Color(.91,.81,.69,sin(u*PI)*.7))

func tribunal() -> void:
	var tone:Color=battle.witness.COLORS[battle.witness.phase]
	for i in 9:
		var u:=fposmod(seconds*(.27+i%3*.035)+i*.62,1.)
		ripple(Vector2(220+fmod(i*641.7,1500.),510+fmod(i*71.15,69.)),47+i*5,u,tone.darkened(.22))
	for i in 30:
		var u:=fposmod(seconds*.173+i*.618,1.)
		var y:=549-435*u
		var p:=Vector2(937+232*cos(i*15.7+u*3.4)+sin(17.*i)*119,y)
		var a:float=sin(u*PI)*(1.-intensity)*(.51+accent*.44)
		light(p,Vector2(10,16),tone,.58*a)
		draw_circle(p,1.95,Color(tone,a),true,-1,true)

func harvest() -> void:
	# Sobre la vía de entrada al reino, los pájaros se dispersan al segar.
	for i in 11:
		var u:=fposmod(seconds*.041+i*.017,1.)
		var p:=Vector2(-35+1990*u,365-218*sin(u*PI)+49*cos(i*13.9)-accent*52)
		var wing:=sin(seconds*(7.+i%3)+i)*6.5
		var ink:=Color(.07,.045,.059,.82*(1.-battle.ring.dark))
		draw_polyline([p+Vector2(-10,wing),p+Vector2(-4,wing*.48-2),p,p+Vector2(3,wing*.59-3),p+Vector2(9,wing)],ink,2.,true)
	for i in 34:
		var u:=fposmod(i*.77+seconds*(.23+.018*(i%5)),1.)
		var p:=Vector2(1804-1740*u,514-175*sin(u*PI)+98*sin(i*7.3+u*2.4))
		var d:=Vector2.from_angle(sin(i+u*14))* (2.+i%4)
		draw_line(p-d,p+d,Color(.99,.76,.38,sin(PI*u)*(.34+accent*.54)),2,true)

func _visitar(delta:float):
	if not MapRitualDesign.motion_enabled:
		espera=-1.
		_retirar()
		return
	if not is_visible_in_tree() or not battle.is_node_ready() or get_tree().paused or Umbral.busy():return
	if battle.results_ui.visible or battle.player_current_health<=0:
		_retirar()
		return
	if not visita:
		if not battle._help_available():return
		espera=maxf(0.,espera-delta)
		if espera>0. or not battle.is_player_turn or battle._action_in_progress:return
		espera=-1.
		var calendario:=Umbral.visitas_de_sesion()
		if not calendario.fondo(place,Time.get_ticks_msec()):return
		_mostrar(calendario.azar)
	edad+=delta
	if edad>=duracion:
		_retirar()
		return
	var t:=edad/duracion
	var pulso:=smoothstep(0.,.36,t)*(1.-smoothstep(.56,1.,t))
	var viento:=0.
	var noche:=0.
	var vista:Vector2=get_parent().size
	var punto:=lugar*vista/Vector2(1920.,1080.)
	var altura:=alto*vista.y/1080.
	if place=="segador":
		# Las dos capas de mies usan coordenadas locales, incluso en formato ancho.
		punto=lugar
		altura=alto
		var reloj:float=battle.ring.clock
		viento=sin(reloj*2.1-lugar.x*.006)+.42*sin(reloj*3.4-lugar.x*.012)
		noche=battle.ring.dark
	elif place=="capitan":
		pulso*=1.-.72*intensity
	visita.size=Vector2(altura*.453,altura)
	visita.position=punto-Vector2(visita.size.x*.5,0.)
	visita.material.set_shader_parameter("aire",Vector4(seconds,pulso*opacidad,viento,noche))

func _mostrar(azar:RandomNumberGenerator):
	var corte:=Vector2(.93,.22)
	var ocre:=Vector3(.84,.68,.246)
	match place:
		"segador":
			# Huecos entre los haces 14, 192 y 38. El trigo se dibuja por delante.
			lugar=[Vector2(693,403),Vector2(754,409),Vector2(1018,395)][azar.randi_range(0,2)]
			alto=144.
			opacidad=.38
			duracion=3.15
			corte=Vector2(.705,.295)
			ocre=Vector3(1.,.796,.247)
		"jauria":
			lugar=Vector2(974,352)
			alto=141.
			opacidad=.43
			duracion=2.42
		"bailarin":
			lugar=Vector2(1727,130)
			alto=138.
			opacidad=.33
			duracion=2.8
			corte=Vector2(.67,.065)
		"capitan":
			lugar=Vector2(961,174)
			alto=218.
			opacidad=.36
			duracion=2.33
	visita=TextureRect.new()
	visita.name="EntreLaBruma"
	visita.texture=Umbral.MANTO
	visita.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	visita.mouse_filter=Control.MOUSE_FILTER_IGNORE
	visita.show_behind_parent=true
	var mat:=ShaderMaterial.new()
	mat.shader=Aparicion
	mat.set_shader_parameter("bruma",Umbral.MIST)
	mat.set_shader_parameter("mies",float(place=="segador"))
	mat.set_shader_parameter("corte",corte)
	mat.set_shader_parameter("ocre",ocre)
	visita.material=mat
	add_child(visita)

func _retirar():
	if visita:
		visita.queue_free()
		visita=null
