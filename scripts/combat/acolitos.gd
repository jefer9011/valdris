extends "res://scripts/combat/anillo.gd"
## Dos combatientes independientes comparten la puesta en escena.
var atlas:Texture2D=load("res://art/penitentes/gemelos.res")
var talla:=preload("res://scripts/combat/talla_peregrinos.gd").new()
var retrato:=false
var llora:=false
var muere:=false
var reverso:=false
var destino:=Vector2.ZERO
signal contacto(lado:int)
func penitente()->bool:return true
func preparar_turno():pass
var armados:=false
var metal:=ShaderMaterial.new()
var foco_lectura := -1
var luz_lectura := Vector2.ZERO
func intent(model:EnemyVisual)->Dictionary:
	var m:=model.active_intention().duplicate()
	if not living(1-members.find(model)) and m.name in ["Temple de la brasa","Sutura","Velo de incienso","Resonancia"]:
		return {"name":"Último voto","type":"ATTACK","value":5,"description":"Ataca a solas."}
	if m.name=="Resonancia" and (members[0].block<=0 or members[0].stun_turns>0) and not (clip=="replica" and armados):
		m.name="Silencio"
		m.description="Sin el Filo dispuesto, Brasa pierde la resonancia."
	if m.name=="Tres campanadas" and (model.block<=0 or not living(1) or members[1].stun_turns>0) and not (clip=="replica" and armados):
		m.name="Campana rota"
		m.type="ATTACK"
		m.hits=1
		m.value=5
		m.description="Solo el Filo puede golpear."
	return m

const ORO="""shader_type canvas_item;
uniform float reloj;
uniform float ceniza;
uniform vec2 hoja_caida;
uniform float rito;
uniform vec2 lectura;
float grano(vec2 p){
	vec3 a=fract(p.xyx*vec3(.1031,.1030,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
float nube(vec2 p){
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(grano(i),grano(i+vec2(1,0)),f.x),mix(grano(i+vec2(0,1)),grano(i+vec2(1,1)),f.x),f.y);
}
float turbulencia(vec2 p){
	float v=0.;
	mat2 giro=mat2(vec2(1.65,1.21),vec2(-1.21,1.65));
	float a=.53;
	for(int i=0;i<5;i++){
		v+=a*nube(p);
		p=giro*p+vec2(3.2,5.4);
		a*=.49;
	}
	return v;
}
vec4 abismo(vec2 uv){
	float tramo=floor(uv.x*.5);
	float u=uv.x-tramo*2.;
	float t=reloj;
	float y=uv.y;
	if(tramo>2.5){
		vec2 d=vec2(2.*u-1.,y);
		float r=length(d);
		float a=r*4.6-t*3.1;
		vec2 o=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*d;
		float m=turbulencia(o*3.6+vec2(.2*t,-t*.6));
		float f=turbulencia(o*7.4+m);
		float halo=pow(max(0.,1.-abs(f-.58)*6.),3.);
		vec3 polvo=vec3(.016,.008,.034)+vec3(.22,.083,.28)*m*m+vec3(.63,.34,.10)*halo*m;
		return vec4(polvo,1.-smoothstep(.25,.94,r+.21*(m-.5)));
	}
	vec2 p=vec2(u*(tramo==1.?7.5:5.3)-t*3.8,y*1.85+tramo*13.);
	vec2 deriva=vec2(nube(p*.89+vec2(t,0.)),nube(p*.77-vec2(.3,t*.7)))-.5;
	float niebla=turbulencia(p+deriva*2.6);
	float polvo=turbulencia(p*2.2+deriva*3.7+vec2(-t*2.,niebla));
	float v=abs(y+.19*deriva.y+.24*(niebla-.5));
	float espesor=1.-smoothstep(.13,.91,v+.44*(polvo-.48));
	espesor*=tramo==2.?smoothstep(0.,.13,u):1.-smoothstep(.84,1.,u);
	float luz=pow(max(0.,1.-abs(niebla-.54)*5.),3.)*polvo;
	float veta=pow(max(0.,1.-abs(polvo-.61)*9.),3.);
	vec3 tinta=mix(vec3(.008,.005,.024),vec3(.115,.061,.183),smoothstep(.39,.80,niebla));
	tinta+=vec3(.49,.26,.61)*luz+vec3(.66,.35,.12)*veta*pow(niebla,2.);
	tinta*=.64+.6*smoothstep(.09,.56,v);
	return vec4(tinta,espesor);
}
void fragment(){
	if(UV.x>3.5){
		COLOR=abismo(UV-vec2(4.,0.));
	} else if(TEXTURE_PIXEL_SIZE.x<.001 && COLOR.a>.001){
		// Las láminas articuladas usan UV continuas. El atlas de reacciones tiene 8 × 9 celdas.
		bool laminas=TEXTURE_PIXEL_SIZE.x>.0004;
		vec2 p=laminas ? UV : fract(UV*vec2(8.,9.));
		float lado=laminas ? step(.5,UV.x) : (UV.y>=2./3. ? step(.5,UV.x) : step(1./3.,UV.y));
		vec3 c=COLOR.rgb;
		float metal=smoothstep(.08,.17,c.g-c.b)*smoothstep(.32,.64,c.r)*smoothstep(.18,.32,c.g);
		float barrido=fract(reloj*.37+lado*.46)*1.9-.38;
		float luz=1.-smoothstep(.0,.055,abs(p.y+p.x*.26-barrido));
		COLOR.rgb+=metal*vec3(1.,.76,.34)*(laminas ? .026+.21*luz : .16+1.04*luz+.31*rito);
		// Luz reflejada solo en la mitad correspondiente de la lámina de reposo.
		float foco=mix(lectura.x,lectura.y,lado);
		float relieve=smoothstep(.10,.64,c.r)*(1.-smoothstep(.29,.93,p.y));
		COLOR.rgb+=vec3(.091,.066,.031)*relieve*foco;
		if(ceniza>0. && all(lessThan(abs(1./TEXTURE_PIXEL_SIZE-hoja_caida),vec2(.5)))){
			// La ceniza sólo consume el cuerpo tumbado. Los objetos se apagan aparte.
			p=(UV-vec2(.5,UV.y>.5 ? .67 : .18))*vec2(2.,3.4);
			float t=ceniza;
			float n=.17*nube(p*13.)+.11*nube(p*49.)+.08*grano(floor(p*vec2(205.,219.)));
			float borde=p.y+n-1.49*t;
			float brasa=1.-smoothstep(.0,.087,abs(borde));
			COLOR.rgb=mix(COLOR.rgb,vec3(1.,.49,.075)+brasa*vec3(.1,.41,.32),brasa);
			COLOR.a*=smoothstep(-.008,.012,borde);
		}
	}
}
"""

func _ready():
	metal.shader=Shader.new()
	metal.shader.code=ORO
	metal.set_shader_parameter("hoja_caida",talla.caida.get_size())
	material=metal
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func setup(combat,_restored:bool):
	battle=combat
	preparar_sonido()
	members[0]=combat.enemy
	# Guardados con el antiguo depósito común. Repartir sin añadir vida.
	if _restored and combat.enemy.enemy_data.max_health==72 and combat.active_minions.is_empty() and combat.enemy.current_health>0:
		var hp:int=combat.enemy.current_health
		combat.enemy.enemy_data=load("res://resources/enemies/los_acolitos_divididos.tres")
		combat.enemy.current_health=ceili(hp*40./72.)
		if hp>combat.enemy.current_health:
			combat._spawn_encounter_companions()
			var otra:EnemyVisual=combat.active_minions[0]
			otra.current_health=hp-combat.enemy.current_health
			otra.current_intention_index=combat.enemy.current_intention_index
	if not combat.active_minions.is_empty():
		members[1]=combat.active_minions[0]
		members[1].hide()
		members[1].detection_area.collision_layer=0
	proteccion=combat.enemy.block if combat.enemy.active_intention().name=="Tres campanadas" else 0
	combat.enemy.health_changed.connect(recibir)
	combat.enemy.hide()
	combat.enemy.detection_area.collision_layer=0
	combat.targeting_line.zones=pick
	combat.combat_ui.ritual_layout.reflow()
	detail=Label.new()
	add_child(detail)
	detail.hide()
	Stage.mount(battle,"capitan",null,false)

func feet(i:int=0)->Vector2:
	return super.feet()+Vector2(140 if i else -140,0)

func pick(at:Vector2)->Node:
	for i in 2:
		if living(i) and (Rect2(feet(i)-Vector2(140,451),Vector2(280,462)).has_point(at) or panel(i).has_point(at)):
			return members[i]
	return null

# Capturar la vida al apuntar distingue una absorción completa del daño real,
# incluso cuando el último punto de bloqueo se consume con el impacto.
var objetivo_previo:EnemyVisual
var vida_previa:=0
var absorbido:=false
func aim(actor,model,strong:bool)->void:
	objetivo_previo=model
	vida_previa=model.current_health
	super.aim(actor,model,strong)

func hurt(model:EnemyVisual,strong:bool)->void:
	absorbido=model==objetivo_previo and model.current_health==vida_previa
	objetivo_previo=null
	active=members.find(model)
	muere=model.current_health<=0
	heavy=strong
	age=0.
	duration=1.98 if muere else (.34 if strong else .25)
	clip="dolor"
	partitura_gesto()
	if muere:metal.set_shader_parameter("ceniza",0.)
	await get_tree().create_timer(duration,false).timeout
	if muere:
		metal.set_shader_parameter("ceniza",0.)
		if not living(0) and not living(1):hide()
		muere=false
	clip=""

func act(model:EnemyVisual,move:Dictionary,mult:float)->void:
	active=members.find(model)
	if active==0:proteccion=0
	if move.type=="CHANNEL":return
	if move.name in ["Temple de la brasa","Sutura","Velo de incienso"]:
		clip="vinculo"
		partitura_gesto()
		age=0.
		var aliado:EnemyVisual=members[1-active]
		await get_tree().create_timer(.62,false).timeout
		match move.type:
			"BUFF":aliado.apply_strength(move.value)
			"HEAL":aliado.heal(move.value)
			"BLOCK":aliado.set_block(move.value)
		battle.log_event(move.description,"ENEMY")
		await get_tree().create_timer(.46,false).timeout
		clip=""
		return
	var clea=battle.player_visual.clea
	destino=to_local(clea.to_global(clea.follow))+Vector2(45,-164)
	age=0.
	match move.type:
		"ATTACK_MULTI":clip="duo"
		"ATTACK":clip="diezmo" if active else "alba"
		"ATTACK_DRAIN":clip="diezmo"
		_:clip="salmo"
	if move.type=="BLOCK":clip="manto" if active else "custodia"
	if move.name in ["Tres campanadas","Campana rota"]:
		proteccion=0
		clip="replica"
		armados=move.hits==3
	partitura_gesto()
	duration=1.46 if clip=="duo" else 1.20
	if clip in ["alba","diezmo"]:duration=1.52
	if clip=="replica":duration=3.93 if armados else 1.28
	if clip in ["custodia","manto"]:
		duration=1.42
		await get_tree().create_timer(.69,false).timeout
	if clip=="salmo":await get_tree().create_timer(.46,false).timeout
	await battle._execute_enemy_action(model,move,mult)
	if clip=="custodia":proteccion=model.block
	await get_tree().create_timer(maxf(.01,duration-age),false).timeout
	clip=""

func golpe_gemelo(i:int):
	# El motor descuenta cada golpe justo al llegar la estela.
	if clip=="replica":
		await get_tree().create_timer(maxf(.01,CONTACTOS[i]-age),false).timeout
		contacto.emit(i) # 0 filo, 1 incensario, 2 remate conjunto
		return
	var lado:=1-i if reverso else i
	if clip!="duo":lado=int(clip=="diezmo")
	await get_tree().create_timer(maxf(.01,contacto_en(lado)-age),false).timeout
	contacto.emit(lado)

func contacto_en(lado:int)->float:
	if clip=="custodia":return .69
	if clip=="replica":
		return CONTACTOS[2] if armados and age>=1.25 else CONTACTOS[lado]
	if clip=="salmo":return .66
	if clip=="alba":return .79
	if clip=="diezmo":return .84
	return .52 if (lado==1)==reverso else .93

# El último balanceo puede terminar durante la pausa entre acciones.
var tiempo_retorno:=-1.
func _process(dt:float)->void:
	clock+=dt
	var defensa:bool=living(1) and (clip=="manto" or members[1].block>0 or (clip=="vinculo" and active==1))
	halo=move_toward(halo,1. if defensa else 0.,dt*2.8)
	age+=dt
	if clip=="replica" and armados:
		tiempo_retorno=age
	elif clip!="" or tiempo_retorno<3.70 or tiempo_retorno>=5.24:
		tiempo_retorno=-1.
	else:
		tiempo_retorno+=dt
	if not retrato:
		if clip=="replica" and armados and not canales.is_empty():
			var apertura:=smoothstep(1.32,1.87,age)*(1.-smoothstep(3.43,3.83,age))
			AudioManager.mix162.abrir_vacio(get_instance_id(),apertura)
			en_vacio=apertura>0.
		elif en_vacio:cerrar_vacio()
		if clip!="":sonar_gesto()
	metal.set_shader_parameter("reloj",clock)
	var objetivo := Vector2.ZERO
	if not retrato and clip == "" and foco_lectura >= 0 and living(foco_lectura):
		objetivo[foco_lectura] = 1.
	luz_lectura = luz_lectura.lerp(objetivo, 1. - exp(-dt * 17.)) if MapRitualDesign.motion_enabled else objetivo
	metal.set_shader_parameter("lectura", luz_lectura)
	metal.set_shader_parameter("rito",1. if clip=="custodia" else 0.)
	if muere:metal.set_shader_parameter("ceniza",smoothstep(1.01,1.89,age))
	queue_redraw()

# Las poses 1–35 son fotogramas del atlas. El resto son gestos articulados.
const MASCARA=36
const BOCA_ALTA=42
const BOCA_BAJA=43
const ESTOCADA_FILO=44
const INCENSARIO=52
const FILO=[[-.57,13],[-.50,14],[-.435,ESTOCADA_FILO],[.33,14],[.395,13],[.46,0]]
const BRASA=[[-.57,INCENSARIO],[.40,0]]
const AMPARO=60
const HERIDA=61
const CAIDA=62
const ROTURA=63
const HUMO=[[-96,-185],[-101,-208],[-117,-230],[-75,-238],[-158,-262],[-176,-322],[-158,-240],[-121,-197],[-99,-174],[-110,-266],[-142,-169],[-147,-73],[-100,-104],[-107,-155],[-123,-199],[-119,-226],[-123,-302],[-155,-341],[-149,-223],[-118,-91],[-103,-101],[-94,-149],[-107,-164],[-98,-122],[-101,-120],[-96,-124],[-10,-200],[-9,-186],[-133,-148],[-167,-226],[-185,-296],[-147,-123],[-105,-137],[-121,-137],[-109,-129],[-97,-124]]
const PUNTA=[[-215,-76],[-228,-106],[35,-134],[-52,-327],[-307,-162],[-333,-214],[-273,-67],[-220,-105],[-229,-91],[-235,-151],[-227,-90],[-240,0],[-224,-75],[-230,-60],[-254,-30],[-277,0],[-294,-43],[-298,-215],[-288,-278],[-281,-283],[-275,-258],[-244,-132],[-224,-79],[-191,-78],[-185,-72],[-181,-255],[-174,-303],[-184,-302],[-136,-349],[-301,-315],[-325,-222],[-270,-42],[-250,-12],[-314,-219],[-214,-117],[-212,-96]]
# Las pistas son absolutas dentro del gesto. El último contacto comparte reloj.
const RESPUESTA=[[0.,AMPARO],[.105,AMPARO],[.18,ESTOCADA_FILO],[.91,14],[.99,13],[1.10,0]]
const CAMPANA=[[0.,0],[.21,AMPARO],[.41,0],[.50,INCENSARIO],[1.25,0]]
const RETIRADA=[[0.,0],[.2,AMPARO],[.91,0]]
var proteccion:=0
var rotura:=-5.
var fisura:=-5.
func recibir(_hp:int,_maximo:int):
	var actual:int=members[0].block if members[0].active_intention().name=="Tres campanadas" else 0
	if proteccion>actual:
		fisura=clock
		if actual==0:rotura=clock
	proteccion=actual

func grietas(centro:Vector2):
	var fuerza:=1.-proteccion/9.
	var flash:=1.-smoothstep(0.,.23,clock-fisura)
	var radio:=Vector2(79,185)
	var foco:=centro+Vector2(-23,9)
	for j in 7:
		var ang:=j*TAU/7.+.29
		var fin:=centro+(Vector2.from_angle(ang)*radio).rotated(-.105)
		var p:=foco
		for k in 6:
			var u:=(k+1)/6.*minf(1.,fuerza*1.4)
			var q:=foco.lerp(fin,u)+Vector2(8.*sin(j*7.+k*5.),5.*cos(j+k))*(1.-u)
			draw_line(p,q,Color("351a16",.87),5.,true)
			draw_line(p,q,Color("ffdc83",.84),2.,true)
			if k==2:draw_line(q,q+Vector2.from_angle(ang+.55)*29.*fuerza,Color("ffe7ab"),1.6,true)
			p=q
	fulgor(foco,9.+flash*42.,Color("fff7cb"))

func quebrar(centro:Vector2,t:float):
	var u:=clampf(t/.78,0.,1.)
	var fade:=1.-smoothstep(.32,.78,t)
	var foco:=centro+Vector2(-23,9)
	fulgor(foco,69.*(1.-smoothstep(.0,.19,t)),Color("fff5ca",fade))
	for i in 24:
		var ang:=i*TAU/24.
		var borde:=(Vector2.from_angle(ang)*Vector2(79,184)).rotated(-.105)
		var vel:=Vector2(188.+195.*cos(ang),-178.+220.*sin(ang))
		var p:=centro+borde+vel*t+Vector2(0,573.*t*t)
		var giro:=ang+(3.+i%6)*t*(-1. if i%2==0 else 1.)
		var largo:=17.+(i*13)%35
		var a:=p+Vector2(0,-13).rotated(giro)
		var b:=p+Vector2(1,14).rotated(giro)
		var c:=p+Vector2(-largo,4).rotated(giro)
		draw_colored_polygon(PackedVector2Array([a,b,c]),Color("a85b1b",.58*fade))
		draw_line(a,b,Color("fff4aa",fade),3.5,true)
		draw_line(a,c,Color("ffc557",fade),1.7,true)
		fulgor(p,fade*(4.+4.*cos(i+u*14.)),Color("ffdf9c",fade))
	impacto(foco,t,true)

func tension(lado:int)->float:
	if clip=="dolor" and lado==active and absorbido:return 1.
	if clip=="vinculo":return smoothstep(.02,.42,age)*(1.-smoothstep(.64,1.06,age))
	if clip=="replica":
		if lado==0:return 1.-smoothstep(.015,.18,age)
		return smoothstep(.2,.49,age)*(1.-smoothstep(.56,.92,age))
	if clip=="manto" and lado==0:return 1. if proteccion>0 else 0.
	if clip in ["custodia","manto"]:
		var alzar:=smoothstep(.04,.57,age)
		if lado==1:alzar*=1.-smoothstep(.87,1.35,age)
		return alzar
	return 1. if lado==0 and proteccion>0 else 0.

func pose(lado:int,t:float)->int:
	var pista:Array
	if muere and lado==active:return CAIDA
	if lado==0 and clock-rotura<.51 and clip in ["","dolor"]:return ROTURA
	if clip=="dolor" and lado==active:
		if absorbido or (lado==0 and proteccion>0):return AMPARO
		return HERIDA
	if clip in ["custodia","manto","vinculo"] or (lado==0 and proteccion>0 and clip!="replica"):
		return AMPARO if tension(lado)>.035 else 0
	elif clip=="replica":
		t=age
		if armados and age>=1.25:pista=ERGUIDA if lado else DESVELAR
		elif lado:pista=CAMPANA if armados else RETIRADA
		else:pista=RESPUESTA if armados else FILO
		if not armados and lado==0:t=age-CONTACTOS[0]
	elif clip=="duo" or (clip=="alba" and lado==0) or (clip in ["salmo","diezmo"] and lado==1):
		pista=BRASA if lado else FILO
	else:return 0
	var actual:=0
	for paso in pista:
		if t<paso[0]:break
		actual=paso[1]
	return actual

func reaccion(lado:int,pie:Vector2,i:int)->Vector2:
	var escala:=1.14 if lado else 1.22
	var ancla:=pie+Vector2(146 if lado else -15,0)
	var pivote:=Vector2(231 if lado else 351,412)
	var src:=Rect2(Vector2(i%4+4*(i/12),(i%12)/4+lado*3)*Vector2(400,432),Vector2(400,432))
	if i>=24:src.position=Vector2(i%4+lado*4,6+(i-24)/4)*src.size
	viento(lado,i,ancla-pivote*escala,escala,false)
	draw_texture_rect_region(atlas,Rect2(ancla-pivote*escala,src.size*escala),src)
	viento(lado,i,ancla-pivote*escala,escala,true)
	var punto:Array=HUMO[i] if lado else PUNTA[i]
	var origen:=ancla+Vector2(punto[0],punto[1])*escala
	if lado and not (muere and active==1):talla.ascua(origen,0.)
	return origen

func cuerpo(lado:int,pie:Vector2):
	var t:=age-contacto_en(lado)
	var i:=pose(lado,t)
	var giro:=0. if i in [HERIDA,ROTURA,CAIDA] else balance(lado,t)
	var apoyo:=pie+Vector2(140 if lado else -140,0)
	draw_set_transform(apoyo-apoyo.rotated(giro),giro)
	talla.actor=self
	talla.reloj=clock
	var origen:Vector2
	match i:
		0:
			if lado==0 and tiempo_retorno>=3.56:origen=talla.retirar_filo(pie,tiempo_retorno-3.56)
			elif lado==1 and tiempo_retorno>=3.70:origen=talla.retirar_brasa(pie,tiempo_retorno-3.70)
			else:origen=talla.espera(lado,pie)
		AMPARO:
			var choque:=sin(PI*clampf((clock-fisura)/.19,0.,1.))
			if clip=="dolor" and lado==active and absorbido:
				choque=sin(PI*clampf(age/duration,0.,1.))
			origen=talla.amparo(lado,pie,tension(lado),choque)
		ROTURA:
			var u:=clampf((clock-rotura)/.51,0.,1.)
			origen=talla.herir(lado,pie,u,not absorbido)
		HERIDA:origen=talla.herir(lado,pie,clampf(age/duration,0.,1.),heavy)
		CAIDA:origen=talla.derrumbe(lado,pie,age)
		ESTOCADA_FILO:origen=talla.estocada(pie,t)
		INCENSARIO:origen=talla.incensario(pie,t)
		MASCARA,BOCA_ALTA,BOCA_BAJA:
			origen=talla.desvelar(lado,pie,age)
			bocas[lado]=apoyo+(talla.boca-apoyo).rotated(giro)
		_:origen=reaccion(lado,pie,i)
	draw_set_transform(Vector2.ZERO)
	if muere and lado==active:evaporar(pie,lado)
	origen=apoyo+(origen-apoyo).rotated(giro)
	var golpea:=clip=="duo" or (clip in ["salmo","diezmo"] and lado==1) or (clip=="alba" and lado==0) or (clip=="replica" and (armados or lado==0))
	if golpea and not (clip=="replica" and armados and age>=1.25):
		if t>=(-.32 if lado else -.20) and t<.20:estela(origen,t,lado==1)
		impacto(destino,t,lado==1)

# Impulso sobre el pie, sin estirar la ilustración.
func balance(lado:int,t:float)->float:
	var giro:=.006*sin(clock*(2.1 if lado else 2.45)+lado*2.4)
	if clip=="dolor" and active==lado:
		return 0. if muere else .043*sin(PI*clampf(age/duration,0.,1.))
	if clip in ["manto","custodia","vinculo"]:
		giro+=.028*sin(PI*clampf(age/(1.08 if clip=="vinculo" else 1.42),0.,1.))*(1. if lado else -.72)
	elif clip=="replica" and armados and age>=1.25:
		var fase:=age-(1.47 if lado else 1.25)
		giro+=(.034 if lado else -.042)*smoothstep(0.,.8,fase)*(1.-smoothstep(1.54,2.34,fase))
	elif clip in ["alba","diezmo","salmo","replica","duo"]:
		var fuerza:=1. if lado==active or clip=="duo" or (clip=="replica" and armados) else .19
		giro+=fuerza*(.035*smoothstep(-.53,-.28,t)-.092*smoothstep(-.27,.02,t)+.057*smoothstep(.03,.45,t))
	return giro

var lanzamiento:=[Vector2.ZERO,Vector2.ZERO]
var ultimo:=[-10.,-10.]
func curva(inicio:Vector2,u:float,arco:float)->Vector2:
	return inicio.lerp(destino,u)+Vector2(0.,sin(PI*u)*arco)

func estela(origen:Vector2,t:float,brasa:bool):
	var lado:=int(brasa)
	if clock-ultimo[lado]>.43:lanzamiento[lado]=origen
	ultimo[lado]=clock
	var inicio:Vector2=lanzamiento[lado]
	var viaje:=.32 if brasa else .20
	for k in [1,2,0]:
		var arco:float=(-126. if brasa else -42.)+[0.,-62.,57.][k]*1.
		var u:float=(t+viaje-k*.035)/(viaje-k*.035)
		if u<=0. or u>=1.65:continue
		var radio:=10. if k==0 else 5.5
		var op:=1.-smoothstep(1.,1.58,u)
		for j in range(30,-1,-1):
			var v:=u-j*.017
			if v<0. or v>1.:continue
			var p:=curva(inicio,v,arco)
			var q:=1.-j/31.
			var calor:=Color("ae2812").lerp(Color("ffc247"),q*q)
			var r:=radio*q
			var previo:=curva(inicio,maxf(0.,v-.018),arco)
			draw_line(previo,p,Color("e6470b",.55*op*q),r*2.1,true)
			draw_line(previo,p,Color("ffb83c",.92*op*q),r*1.4,true)
			draw_line(previo,p,Color("ffedaa",op*q*q),r*.66,true)
			draw_circle(p,2.8*r,Color("ff4a0d",.085*q*op))
			draw_circle(p,r,Color(calor,q*op))
			draw_circle(p,r*.48,Color("fff2ba",op*q*q))
			var chispa:=p+Vector2(sin(j*73.+k),cos(j*31.+k))*j*2.15
			draw_circle(chispa,5.*q,Color("ff5b0a",.46*q*op))
			draw_line(chispa,chispa+Vector2(8.,-3.),Color(calor,q*op),3.2,true)
		if u<=1.:fulgor(curva(inicio,u,arco),radio*1.85,Color("fff6cb",op))

const SIGNOS=[
	[Vector2(-6,-5),Vector2(0,-10),Vector2(6,-5),Vector2(0,1),Vector2(0,10)],
	[Vector2(-7,-7),Vector2(0,0),Vector2(7,-7),Vector2(0,0),Vector2(0,10)],
	[Vector2(0,10),Vector2(0,-10),Vector2(7,-3),Vector2(-6,4)],
	[Vector2(-6,8),Vector2(6,-8),Vector2(6,8),Vector2(-6,-8)]]
var halo:=0.
func runas(centro:Vector2,frente:bool):
	if halo<.01:return
	var radio:=Vector2(153,202)*(.74+.26*halo)
	if not frente:
		for r in [.88,1.12]:
			draw_set_transform(centro,0.,radio/200.)
			draw_arc(Vector2.ZERO,200.*r,0.,TAU,112,Color("ffb846",halo*.61),2.,true)
		draw_set_transform(Vector2.ZERO)
	for j in 24:
		var a:=TAU*j/24.+clock*.39
		if (sin(a)>.0)!=frente:continue
		var p:=centro+Vector2.from_angle(a)*radio
		var luz:=halo*(.71+.29*sin(clock*4.-j*.8))
		draw_set_transform(p,a+PI*.5)
		var signo:=PackedVector2Array(SIGNOS[(j*3+j/5)%4])
		draw_polyline(signo,Color("ff6211",.21*luz),9.,true)
		draw_polyline(signo,Color("ffda88",luz),2.6,true)
		draw_set_transform(Vector2.ZERO)
		var u:=fposmod(clock*.85+j*.61,1.)
		fulgor(p+Vector2(6.*sin(j),-53.*u),5.,Color("ffd371",luz*(1.-u)))

func _draw()->void:
	var pie:=Vector2.ZERO if retrato else super.feet()
	for lado in [1,0]:
		if not retrato and not living(lado) and not (muere and lado==active):continue
		Stage.shadow(self,pie+Vector2(-140+lado*280,0),115.,1.-smoothstep(1.13,1.85,age) if muere and lado==active else 1.)
		if lado:runas(pie+Vector2(140,-206),false)
		cuerpo(lado,pie)
		if lado:runas(pie+Vector2(140,-206),true)
	if clip=="vinculo":
		for j in 24:
			var u:=clampf((age-j*.016)/.67,0.,1.)
			var p:=feet(active).lerp(feet(1-active),u)-Vector2(0,210+sin(PI*u)*(90+14*sin(j)))
			if u>0 and u<1:fulgor(p,3.+j%5,Color(1.,.74,.33,sin(PI*u)))
	if clip=="replica" and armados:nebulosa()
	if not retrato and not muere:custodia(pie)

# Los destellos siguen las zonas de oro del propio dibujo en el shader.
# Las chispas usan tiempos de emisión deterministas para que el ensayo sea repetible.
func fulgor(p:Vector2,r:float,color:Color):
	if r<.2:return
	draw_circle(p,r*1.5,Color(color,.09*color.a))
	draw_circle(p,r*.73,Color(color,.21*color.a))
	draw_circle(p,r*.28,color)
	draw_line(p-Vector2(r,0),p+Vector2(r,0),color,1.3,true)
	draw_line(p-Vector2(0,r*1.45),p+Vector2(0,r*1.45),color,1.5,true)

func evaporar(pie:Vector2,lado:int):
	var reloj:=age-1.01
	if reloj<0.:return
	var base:=pie+Vector2(135 if lado else -127,0)
	for j in 128:
		var alto:=fposmod(j*.618034,1.)
		var u:=(reloj-.07-(1.-alto)*.51)/(.38+.18*sin(j*4.2))
		if u<=0. or u>=1.:continue
		var ancho:=166.-alto*56.
		var p:=base+Vector2(sin(j*71.)*ancho-21.*alto,-alto*(136. if lado else 99.))
		p+=Vector2(51.*sin(j*8.+u*3.)*u+u*u*52.,-u*(117.+58.*cos(j)))
		var brillo:=sin(PI*u)
		if j%6==0:
			draw_circle(p,5.+u*16.,Color(.8,.57,.34,.14*brillo))
			fulgor(p,6.*brillo,Color("fff2ae",brillo))
		else:
			draw_line(p,p+Vector2(2.*sin(j),4.+j%6),Color("ffbf54" if j%3 else "e0682d",brillo),2.4,true)

func custodia(pie:Vector2):
	var centro:=pie+Vector2(-265,-207)
	if clock-rotura<.78:
		quebrar(centro,clock-rotura)
		return
	var energia:=0.
	if clip=="custodia":energia=smoothstep(.11,.69,age)
	elif clip=="replica" and armados:energia=1.-smoothstep(.04,.46,age)
	elif living(0) and proteccion>0:energia=.63+.10*sin(clock*4.)
	if energia<=.01:return
	var arco:=energia if clip=="custodia" else 1.
	draw_set_transform(centro,-.105,Vector2(.42,1.))
	var oro:=Color("f6c46b",energia*.82)
	for radio in [173.,190.]:
		draw_arc(Vector2.ZERO,radio,PI-PI*arco,PI+PI*arco,96,oro,3.5,true)
	for j in 12:
		var a:=TAU*j/12.+clock*.18
		var v:=Vector2.from_angle(a)
		draw_line(v*166.,v*(196.+13.*(j%3)),oro,3.,true)
		draw_circle(v*181.,5.,Color("fff1b3",energia))
	draw_set_transform(Vector2.ZERO)
	if proteccion>0 and proteccion<9:grietas(centro)
	for j in 47:
		var u:=fposmod(clock*.52+j*.618,1.)
		var a:=TAU*u
		var p:=centro+Vector2(cos(a)*78.,sin(a)*183.).rotated(-.105)
		var q:=p+Vector2(sin(j*8.),cos(j*13.))*102.*(1.-energia)
		fulgor(q,energia*(3.+4.*sin(a*6.+clock)),Color("ffdc87",energia))

func impacto(p:Vector2,t:float,brasa:bool):
	if t<0. or t>.38:return
	var u:=t/.38
	for j in 26:
		var a:=j*2.4
		var v:=Vector2.from_angle(a)*(58.+(j*37)%123)
		var q:=p+v*u+Vector2(0,54.*u*u)
		var c:=Color("ff9a43" if brasa else "fff1ae",1.-u)
		draw_line(q,q-v*.085,c,2.4,true)
		if j%4==0:fulgor(q,6.*(1.-u),c)

# La apertura sigue la misma cadencia que el remate de Tres campanadas.
const DESVELAR=[[1.25,MASCARA],[2.17,BOCA_BAJA],[2.98,MASCARA],[3.56,0]]
const ERGUIDA=[[1.25,0],[1.47,MASCARA],[2.23,BOCA_ALTA],[3.02,MASCARA],[3.70,0]]
const CONTACTOS=[.57,1.03,2.59]
var bocas:=[Vector2.ZERO,Vector2.ZERO]

func rio(tramo:int,u:float)->Vector2:
	var union:=destino.lerp(bocas[0],.58)+Vector2(0,-53)
	if tramo==2:
		return union.lerp(destino,u)+Vector2(0,sin(PI*u)*(-37.+10.*sin(10.*u-age*15.)))
	var inicio:Vector2=bocas[tramo]
	return inicio.lerp(union,u)+Vector2(0,sin(PI*u)*((-134. if tramo else -32.)+9.*cos(age*14.+7.*u)))

func ancho_rio(tramo:int,u:float)->float:
	var r:=lerpf(99.,75.,u) if tramo==2 else lerpf(20.,91.,smoothstep(-.06,1.,u))
	return r*(1.+.075*sin(16.*u-age*19.+tramo)+.042*cos(27.*u-age*13.))

func corriente(tramo:int,inicio:float,fin:float):
	var puntos:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var caras:=PackedInt32Array()
	for j in 65:
		var u:=lerpf(inicio,fin,j/64.)
		var p:=rio(tramo,u)
		var vector:=Vector2(0,ancho_rio(tramo,u))
		if tramo==1:vector*=1.30-.3*u
		if inicio>0.:vector*=smoothstep(inicio,inicio+.13,u)
		if fin<1.:vector*=smoothstep(0.,.11,fin-u)
		for signo in [-1.,1.]:
			puntos.append(p+vector*signo)
			uv.append(Vector2(4.+2.*tramo+u,signo))
		if j>0:
			var k:=j*2
			caras.append_array(PackedInt32Array([k-2,k-1,k,k,k-1,k+1]))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),caras,puntos,PackedColorArray([Color.WHITE]),uv)

func estrellas(tramo:int,inicio:float,fin:float,t:float):
	for capa in 3:
		for k in (103-capa*36):
			var u:=fposmod(k*.618034+t*(.49+capa*.61)+tramo*.27,1.)
			if u<inicio or u>fin:continue
			var vida:=smoothstep(0.,.065,minf(fin-u,u-inicio))
			var h:=sin(k*34.+t*4.+u*5.)*(.26+.49*fposmod(k*.347,1.))
			var p:=rio(tramo,u)+Vector2(0,h*ancho_rio(tramo,u))
			var brillo:=vida*(.65+.32*sin(k*5.+clock*11.))
			var tono:=Color("c9b8ee" if capa==0 else "ffdc8a",brillo)
			if capa==2:
				var cola:=rio(tramo,maxf(0.,u-.018))+Vector2(0,h*ancho_rio(tramo,u))
				draw_line(cola,p,Color("ffbc53",brillo*.63),1.6,true)
				draw_circle(p,4.,Color("ffa437",.19*brillo))
			draw_circle(p,.82+.56*capa,tono)
	# Las figuras viajan juntas. Al salir una estrella se corta su segmento.
	var previo:=Vector2.ZERO
	for k in 12:
		var u:=fposmod(.039+k*.082+t*.42+.024*sin(k*2.8+t*5.),1.)
		if u<inicio or u>fin:
			previo=Vector2.ZERO
			continue
		var brillo:=smoothstep(0.,.045,minf(fin-u,u-inicio))
		var p:=rio(tramo,u)+Vector2(0,ancho_rio(tramo,u)*.40*sin(2.37*k+t*4.+tramo))
		if previo!=Vector2.ZERO and k%6!=0 and previo.distance_to(p)<130.:
			draw_line(previo,p,Color("db9952",brillo*.24),3.6,true)
			draw_line(previo,p,Color("ffdb90",brillo*.86),1.35,true)
		var r:=brillo*(5.+6.*pow(.5+.5*sin(clock*13.+k),3.))
		fulgor(p,r,Color("ffdb78",brillo))
		draw_circle(p,1.9*brillo,Color("fffad3",brillo))
		previo=p

func nebulosa():
	var t:=age-CONTACTOS[2]
	if t<-.33 or t>.55:return
	var tramos:=[]
	for tramo in [1,0,2]:
		var fin:=clampf((t+.15)/.15 if tramo==2 else (t+.33)/.18,0.,1.)
		var inicio:=clampf((t-.34)/.18 if tramo==2 else (t-.16)/.18,0.,1.)
		if fin-inicio<.001:continue
		corriente(tramo,inicio,fin)
		tramos.append([tramo,inicio,fin])
	var escala_union:=smoothstep(-.19,-.11,t)*(1.-smoothstep(.30,.39,t))
	if escala_union>.01:
		var centro:=rio(2,0.)
		var puntos:=PackedVector2Array()
		var coords:=PackedVector2Array()
		for v in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
			puntos.append(centro+v*Vector2(123,106)*escala_union)
			coords.append(Vector2(10.5+.5*v.x,v.y))
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),PackedInt32Array([0,1,2,0,2,3]),puntos,PackedColorArray([Color.WHITE]),coords)
		for j in 52:
			var ang:=j*2.4-t*(4.+j%4)
			var r:float=(9.+j*1.29)*escala_union
			var q:=centro+Vector2.from_angle(ang)*Vector2(1.,.68)*r
			draw_circle(q,1.+.65*sin(j),Color("ffd694",escala_union*.84))
		fulgor(centro,escala_union*(12.+5.*cos(t*24.)),Color("ffe19a",escala_union))
	for parte in tramos:estrellas(parte[0],parte[1],parte[2],t)
	if t>=0.:
		impacto(destino,t,false)
		var resto:=1.-smoothstep(0.,.42,t)
		fulgor(destino,73.*resto,Color("fff6b7",resto))
		draw_arc(destino,16.+186.*t,0,TAU,64,Color("f6bd51",resto),2.4,true)

# Nuca y hebilla en la miniatura de 100 × 108 de cada sprite.
const GUIA_FILO=[
[54,30,65,57],[54,28,64,55],[44,36,60,61],[44,33,58,58],[40,40,57,64],[40,42,56,66],[50,48,68,69],[52,31,64,57],[50,32,65,57],[60,25,65,54],[47,46,63,67],
[49,62,68,80],[54,28,65,55],[50,32,65,59],[44,39,66,65],[36,51,59,74],[46,52,61,73],[49,39,63,63],[56,32,67,61],[58,31,64,59],[56,31,65,57],[51,31,65,57],
[49,33,65,59],[60,29,68,58],[56,28,66,57],[61,31,68,58],[59,34,68,62],[55,38,64,66],[58,34,65,60],[56,37,64,61],[54,39,64,65],[48,48,68,68],[50,48,65,72],
[56,40,68,68],[71,25,68,56],[55,32,64,58],[54,29,65,55],[54,29,65,55],[56,29,65,55],[56,29,65,55],[57,29,65,55],[62,22,69,55],[43,35,62,62],[40,52,64,72]]
const GUIA_BRASA=[
[63,17,60,40],[63,17,60,40],[64,17,60,40],[64,17,60,40],[63,18,60,41],[63,16,60,42],[63,17,60,41],[63,17,60,40],[63,17,60,40],[69,16,54,40],[51,31,61,52],
[40,57,61,73],[62,17,60,40],[62,17,60,40],[61,17,60,40],[60,17,60,40],[62,17,60,40],[64,17,61,41],[54,23,62,48],[47,33,63,54],[52,27,64,48],[64,17,60,40],
[59,17,60,40],[62,17,60,40],[61,17,60,40],[62,17,60,40],[61,17,60,40],[51,27,62,47],[56,22,61,45],[57,17,61,43],[57,18,61,43],[56,21,61,45],[67,16,60,41],
[70,15,61,42],[58,17,59,40],[61,17,60,40],[62,16,60,40],[62,16,60,40],[62,16,60,40],[62,16,60,40],[62,17,60,40],[71,13,62,40],[49,27,61,48],[41,45,60,63]]

func hebra(inicio:Vector2,extension:Vector2,fase:float,aire:float,tono:Color,ancho:float):
	var p:=PackedVector2Array()
	for j in 13:
		var u:=j/12.
		var onda:=sin(fase-5.*u)+.35*sin(1.81*fase-u*9.)
		p.append(inicio+extension*u+Vector2(aire*15.*u*u+onda*7.*u,17.*sin(PI*u)-aire*14.*u*u+onda*12.*u))
	var cinta:=PackedVector2Array()
	var luces:=PackedVector2Array()
	for j in 13:
		var borde:=Vector2(0,ancho*(1.-j/13.)*(.7+.26*cos(j*.95-fase)))
		cinta.append(p[j]+borde)
		luces.append(p[j]-borde)
	for j in range(12,-1,-1):cinta.append(luces[j])
	draw_colored_polygon(cinta,tono)
	draw_polyline(luces,Color("cc9356",tono.a*.36),.92,true)

func viento(lado:int,i:int,base:Vector2,escala:float,delante:bool):
	var guia:Array=(GUIA_BRASA if lado else GUIA_FILO)[i]
	var nuca:=base+Vector2(guia[0],guia[1])*4.*escala
	var cinto:=base+Vector2(guia[2],guia[3])*4.*escala
	var fase:=clock*3.1+lado*2.3
	var rafaga:=0.
	if clip=="replica" and armados:rafaga=smoothstep(1.8,2.43,age)*(1.-smoothstep(2.81,3.64,age))
	var aire:=.58+.32*sin(fase*.67)+.14*sin(fase*1.39)+rafaga*1.3
	var op:=1.-smoothstep(.35,.82,age) if muere and lado==active else 1.
	if op<=0.:return
	if not delante:
		# Cabellos y cabos se ocultan bajo el velo al nacer.
		for j in 9:
			var raiz:=nuca+Vector2(2.*j,j*2.)
			var largo:=Vector2(76.+(j*23)%42,42.+(j*21)%52)
			hebra(raiz,largo,fase+.34*j,aire,Color("2c1915" if j%3 else "573727",op*.94),4.1+j%3)
		for j in 6:
			var raiz:=cinto+Vector2(16,j*7)
			var largo:=Vector2(90.+(j*37)%43,73.+j*10.)
			hebra(raiz,largo,fase*.87+j*.39,aire,Color("583422" if j%2 else "251718",op*.92),14.-1.6*j)
		return
	# Pendientes y cuentas, con retraso progresivo desde el enganche.
	# Dos tiras nacen en la hebilla y oscilan sobre la falda.
	for j in 2:
		var p:=cinto+Vector2(6.+6.*j,6)
		for h in 16:
			var u:float=h/16.
			var a:=.13+.12*j+u*(.16+.18*aire)*sin(fase*.76-3.1*u+j*.38)
			var q:=p+Vector2(sin(a),cos(a))*(7.1-j*.9)
			var color:=Color("301e18" if j==0 else "663d23",op*.88)
			draw_line(p,q,color,7.-u*4.,true)
			draw_line(p+Vector2(2,0),q+Vector2(2,0),Color("dda65c",op*(.36 if h%4 else .7)),1.1,true)
			p=q
	for grupo in 2:
		var p:=nuca+Vector2(-5,3) if grupo==0 else cinto+Vector2(1,4)
		var largo:=6. if grupo==0 else 9.
		for j in (5 if grupo==0 else 7):
			var ang:=.23*sin(fase*1.32+grupo*2.-j*.16)+.12*sin(fase*.83-j*.29)+aire*.18
			var b:=p+Vector2(sin(ang),cos(ang))*largo
			draw_line(p,b,Color("865123",op),1.75,true)
			if j%2==0:
				draw_circle(b,3.6,Color("573114",op))
				draw_circle(b-Vector2(.5,.6),2.55,Color("d69847",op))
				var brillo:=pow(maxf(0.,sin(fase*1.48+grupo*3.-j*.53)),9.)
				fulgor(b,brillo*7.,Color("fff2af",op))
			p=b
	for j in 22:
		var u:=fposmod(clock*(.47+.056*(j%5))+j*.618+lado*.42,1.)
		var punto:=cinto if j%3==0 else (nuca if j%3==1 else cinto+Vector2(54,65))
		punto+=Vector2(u*(39.+aire*42.+j*2.)+6.*sin(j+fase),-u*(24.+j*2.)+9.*cos(j+fase-u*4.))
		var luz:=sin(PI*u)*op
		if j%6==0:fulgor(punto,luz*4.,Color("ffde87",luz))
		else:draw_circle(punto,1.+.5*sin(j),Color("eaba67",luz*.83))

# Foley del encuentro. El reloj de la pose dispara cada marca una sola vez,
# incluso cuando el mismo fotograma atraviesa varias marcas.
const SONIDOS=["daga","cuenco","cadena","eslabones","brasas","lino","manto","peso","hondo","velo","abismo","sello_filo","sello_brasa"]
var muestras:={}
var canales:Array[AudioStreamPlayer]=[]
var marcas:Array=[]
var siguiente:=0
var variacion:=RandomNumberGenerator.new()

var en_vacio:=false

func cerrar_vacio():
	if not en_vacio:return
	en_vacio=false
	AudioManager.mix162.abrir_vacio(get_instance_id(),0.)
	for canal in canales:
		if canal.playing and canal.stream in [muestras.hondo,muestras.velo,muestras.abismo]:
			canal.stop()

func preparar_sonido():
	tree_exiting.connect(cerrar_vacio)
	for nombre in SONIDOS:
		muestras[nombre]=load("res://audio/peregrinos/"+nombre+".wav")
	for j in 9:
		var canal:=AudioStreamPlayer.new()
		add_child(canal)
		canales.append(canal)

func marcar(t:float,nombre:String,db:float,tono:=1.):
	marcas.append([maxf(0.,t),nombre,db,tono])

func partitura_gesto():
	marcas.clear()
	siguiente=0
	if retrato or canales.is_empty():return
	var filo:=living(0)
	var brasa:=living(1)
	match clip:
		"dolor":
			marcar(0.,"manto" if active else "lino",-12. if active else -10.,.90 if active else 1.17)
			if muere:
				if active==0:
					marcar(.24,"daga",-11.,1.22)
					marcar(.36,"peso",-9.,1.17)
					marcar(.46,"lino",-11.,.83)
					marcar(.725,"daga",-4.,.88)
					marcar(.76,"peso",-7.,.84)
					marcar(.845,"daga",-16.,1.13)
				else:
					marcar(.03,"eslabones",-12.,.92)
					marcar(.30,"peso",-9.,.82)
					marcar(.31,"cadena",-8.,.96)
					marcar(.39,"manto",-10.,.82)
					marcar(.515,"brasas",-4.,1.08)
					marcar(.60,"cuenco",-6.,.78)
					marcar(.77,"peso",-7.,.72)
			elif absorbido:
				marcar(.01,"eslabones" if active else "daga",-9.,1.14)
			else:
				marcar(.04,"eslabones" if active else "peso",-11. if heavy else -15.,1.06)
				if heavy:marcar(.16,"lino",-13.,1.12)
		"custodia","manto","vinculo":
			if filo and clip!="manto":
				marcar(.01,"lino",-12.,1.09)
				marcar(.29,"daga",-15.,1.26)
				marcar(.34,"peso",-15.,1.14)
			if brasa:
				marcar(.055,"manto",-12.,.95)
				marcar(.14,"cadena" if clip=="manto" else "eslabones",-12.,.92)
				marcar(.8,"eslabones",-15.,.82)
				marcar(.82,"lino",-14.,.87)
		"alba","duo","diezmo","salmo","replica":
			if filo and clip in ["alba","duo","replica"]:
				var corte:=contacto_en(0)
				marcar(corte-.49,"lino",-10.,1.2)
				marcar(corte-.23,"daga",-14.,1.27)
				marcar(corte+.15,"lino",-14.,1.05)
			if brasa and (clip in ["duo","diezmo","salmo"] or (clip=="replica" and armados)):
				var golpe:=contacto_en(1)
				marcar(golpe-.58,"manto",-12.,.97)
				marcar(golpe-.53,"cadena",-10.,1.16)
				marcar(golpe-.32,"brasas",-9.,1.32)
				marcar(golpe+.16,"eslabones",-13.,.93)
			if clip=="replica" and armados:
				marcar(1.27,"lino",-13.,.84)
				marcar(1.48,"manto",-14.,.87)
				# Primer tirón de cada máscara, antes de que se abra la capucha.
				marcar(1.34,"sello_filo",-13.,.78)
				marcar(1.56,"sello_brasa",-13.5,.98)
				# Cada voz termina cuando su máscara toca la capucha.
				marcar(1.40,"hondo",-6.,.79)
				marcar(1.61,"velo",-9.,1.14)
				marcar(2.255,"abismo",-9.,1.034)
				marcar(3.50,"eslabones",-18.,.74)
				marcar(3.04,"lino",-13.)
				marcar(3.30,"eslabones",-15.)
	marcas.sort_custom(func(a,b):return a[0]<b[0])

func sonar_gesto():
	while siguiente<marcas.size() and marcas[siguiente][0]<=age:
		var evento:Array=marcas[siguiente]
		siguiente+=1
		for canal in canales:
			if canal.playing:continue
			canal.stream=muestras[evento[1]]
			canal.bus=AudioManager.mix162.route("peregrinos")
			canal.volume_db=evento[2]
			canal.pitch_scale=evento[3]
			if evento[1] not in ["hondo","velo","abismo"]:
				canal.pitch_scale*=variacion.randf_range(.968,1.032)
			canal.play()
			break
