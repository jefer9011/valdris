extends RefCounted
const NAMES=["Fe","Martirio","Herejía","Cordura","Neutral"]
const INK=[Color("e1be73"),Color("df7567"),Color("b1be79"),Color("bf9dde"),Color("c4b59c")]
## Afinidad visual. Votos.family sigue gobernando las ofertas de la partida.
const NEUTRAL=4
const GRUPOS=[
	["bv_absolucion", "bv_cera", "bv_golpe", "bv_juicio", "bv_plegaria", "bv_voto", "doctrina_de_las_sombras", "doctrina_palida", "dogma_de_carcosa", "evangelio_del_rey", "tablilla_de_la_verdad_blanca"], # Fe
	["bv_avanzar", "bv_bronce", "bv_cilicio", "bv_diezmo", "cenizas_de_giramecia", "cera_de_los_palidos", "cosecha_de_giramecia", "cuneiforme_ardiente", "cuneiforme_de_sangre", "ecos_de_giramecia", "martirio_de_bronce", "muro_de_negacion_maldito", "ofrenda_al_sol_palido", "ofrenda_sangre_dorada", "reliquia_sangrante", "tablilla_viva"], # Martirio
	["bv_cenizas", "bv_egida", "bv_ofrenda", "bv_pira", "bv_rito", "signo_amarillo", "unguento_del_olvido"], # Herejía
	["bv_contricion", "bv_hilo", "bv_voz", "caliz_de_los_palidos", "cancion_de_carcosa", "ceniza_viva", "cenizas_de_ur", "cenizas_tibias", "cosecha_del_atardecer", "cosecha_roja", "egida_del_rey", "extasis_del_luciente", "fragmento_de_carcosa", "hoz_de_la_sacerdotisa", "la_ciudad_que_arde", "letania_de_cassilda", "mantra_del_sol", "mascara_fracturada", "mirada_del_rey", "murmullos_del_trono", "ofrenda_del_luciente", "plegaria_menor", "presencia_del_rey", "ritual_de_la_mascara", "susurros_de_casilda", "tablilla_del_destino_ciego", "tablilla_del_olvido", "trascendencia_amarilla", "vaticinio_de_hali", "vision_de_los_dos_soles", "voz_de_la_cripta"], # Cordura
	["aliento_de_hali", "asalto_al_trono", "avanzar", "azote_de_cadenas", "bv_ceder", "bv_escudo", "bv_mandamiento", "bv_medida", "bv_quiebre", "bv_replica", "bv_represalia", "bv_retorno", "bv_segunda", "bv_vigilia", "cadenas_de_giramecia", "carga_de_rabia", "despertar_de_la_cosecha", "deuda_del_destino", "deuda_reclamada", "eclipse_de_valdris", "el_signo_te_lee", "escamas_del_olvido", "escudo_de_la_fe", "golpe_abismal", "golpe_ciego", "golpe_consagrado", "golpe_fracturado", "guardia_de_zigurats", "inquisicion_de_oro", "interes_del_destino", "marca_de_carcosa", "marca_profunda", "mazo_de_karuun", "memoria_ajena", "muro_de_negacion", "ojo_del_zigurat", "pasos_perdidos", "paz_del_abismo", "perdon_del_rey", "piel_del_olvido", "piel_recuerda", "pilar_de_los_caidos", "pilares_de_la_cordura", "relicario_de_ur", "sello_de_karuun", "sello_de_pertenencia", "sentencia_de_bronce", "sigila_de_barro", "signo_aceptado", "signos_borrados", "signos_leidos", "signos_que_llaman", "silencio_de_los_palidos", "susurros_de_la_mascara", "ultima_plegaria", "velo_de_duda", "velo_del_desierto", "viento_sagrado", "voces_del_ziggurat"], # Neutral
]
static func grupo(id:String)->int:
	for i in NEUTRAL:
		if id in GRUPOS[i]:return i
	return NEUTRAL

const CENTRO=Vector2(19,49)
const RADIO=11.6
static func trazo(n,puntos,tinta,g=1.5):
	n.draw_polyline(PackedVector2Array(puntos),tinta,g,true)
static func estrella(n,p,r):
	var a=PackedVector2Array()
	for i in 8:a.append(p+Vector2.from_angle(i*PI/4.)*r*(.29 if i%2 else 1.))
	n.draw_colored_polygon(a,Color("fff0bb"))
static func pintar(n,p,r,k,sagrada=false,mini=false):
	var c=INK[k].darkened(.10 if mini else 0.)
	n.draw_set_transform(p,0,Vector2.ONE*r/16.)
	n.draw_circle(Vector2(0,1.5),18.,Color("08050ada"),true,-1,true)
	n.draw_circle(Vector2.ZERO,16.8,Color("211910"),true,-1,true)
	n.draw_circle(Vector2.ZERO,14.6,Color("100c10").lerp(c,.088),true,-1,true)
	n.draw_arc(Vector2.ZERO,16.2,3.42,5.82,28,Color("f2d59f"),1.6,true)
	n.draw_arc(Vector2.ZERO,15.5,.35,2.48,26,Color("997446"),1.,true)
	if not mini:
		for j in 32:
			var v=Vector2.from_angle(j*TAU/32.)
			n.draw_line(v*13.9,v*15.,Color(c,.55),.58,true)
		for signo in [-1,1]:
			n.draw_circle(Vector2(15.8*signo,0),1.18,Color("e8c487"),true,-1,true)
	n.draw_arc(Vector2.ZERO,16,0,TAU,48,Color(c,.7),.85,true)
	match k:
		0:
			for i in 16:
				var a=Vector2.from_angle(i*PI/8.)
				var largo=13.5 if i%4==0 else (11.4 if i%2==0 else 9.3)
				var lateral=Vector2(-a.y,a.x)*1.24
				n.draw_colored_polygon([a*5.7-lateral,a*largo,a*5.7+lateral],c)
			n.draw_arc(Vector2.ZERO,5,0,TAU,24,c,1.6,true)
			estrella(n,Vector2.ZERO,4.2)
		1:
			var corazon=PackedVector2Array()
			for i in 41:
				var t=i*TAU/40.
				corazon.append(Vector2(16*pow(sin(t),3),-13*cos(t)+5*cos(2*t)+2*cos(3*t)+cos(4*t))*.61)
			n.draw_colored_polygon(corazon,Color("8e302f"))
			trazo(n,corazon,c)
			trazo(n,[Vector2(-7,-3),Vector2(-5,-5),Vector2(-3,-4)],Color("ffb39a"),1.1)
			trazo(n,[Vector2(-9,10),Vector2(5,-8),Vector2(7,-6),Vector2(-9,10)],Color("f3cc9b"),.9)
			n.draw_line(Vector2(-9,10),Vector2(9,-11),Color("f3cc9b"),1.65,true)
			n.draw_line(Vector2(2,-10),Vector2(10,-4),c,1.6,true)
		2:
			trazo(n,[Vector2(-1,-12),Vector2(-1,-2),Vector2(-5,2),Vector2(1,1)],c,2.6)
			trazo(n,[Vector2(6,-1),Vector2(1,5),Vector2(1,12)],c,2.6)
			n.draw_line(Vector2(-10,-6),Vector2(8,-6),c,2.4,true)
			n.draw_arc(Vector2.ZERO,11,.1,2.9,26,c,1.,true)
			for x in [-9,8]:
				n.draw_line(Vector2(x,-8),Vector2(x,-4),c,1.6,true)
			n.draw_line(Vector2(-3,11),Vector2(3,11),c,1.6,true)
		3:
			for i in [-1,1]:
				trazo(n,[Vector2(-12,2),Vector2(-6,2+i*4),Vector2(0,2+i*6),Vector2(6,2+i*4),Vector2(12,2)],c)
			n.draw_circle(Vector2(0,2),3.7,c)
			n.draw_line(Vector2(0,-1),Vector2(0,5),Color.BLACK,1.7,true)
			n.draw_circle(Vector2(1.5,.5),1.2,Color("fff7dc"))
			trazo(n,[Vector2(-2,10),Vector2(0,13),Vector2(2,10)],c,1.2)
			trazo(n,[Vector2(-7,-4),Vector2(-4,-10),Vector2(-2,-6),Vector2(2,-13),Vector2(3,-7),Vector2(7,-9),Vector2(6,-4)],c,1.3)
		4:estrella(n,Vector2.ZERO,7)
	if sagrada and k!=4:
		n.draw_circle(Vector2(15,4),6.5,Color("100d10"))
		estrella(n,Vector2(15,4),6)
	n.draw_set_transform(Vector2.ZERO)

## Trayectorias deterministas, sin consumir el azar del combate.
static func polvo(n,p:Vector2,r:float,k:int,t:float,cantidad:int):
	var c:Color=INK[k]
	for i in cantidad:
		var ciclo:=fposmod(t*(.27+.045*(i%4))+i*.618,1.)
		var a:=i*2.4+ciclo*(.8 if i%2 else -.8)
		var eje:=Vector2.from_angle(a)
		var q:=p+eje*r*(1.04+.46*ciclo)+Vector2.UP*r*ciclo*ciclo*.64
		var intensidad:=sin(PI*ciclo)
		var lado:=clampf(r*.042,.85,1.7)*intensidad
		n.draw_circle(q,lado*3.,Color(c,.14*intensidad),true,-1,true)
		n.draw_circle(q,lado,Color(c.lightened(.32),intensidad),true,-1,true)
		if i%4==0 and intensidad>.7:
			n.draw_line(q-Vector2.UP*lado*2.5,q+Vector2.UP*lado*2.5,Color(c,(intensidad-.7)*2.),.8,true)
	var angulo:=t*.92
	n.draw_arc(p,r,angulo,angulo+.4,9,Color(c.lightened(.4),.65),1.25,true)

## Pistas para el visor. Las cifras de combate proceden de la carta activa.
const PISTAS={
	"bv_hilo":"Con 25 a 40 de Cordura puedes cruzar el umbral del Impulso. Por debajo de 25, la misma carta te ayuda a salir.",
	"bv_voz":"Entre 1 y 24 de Cordura puedes aprovechar el daño máximo y proteger tu siguiente turno del Impulso.",
	"bv_contricion":"Juega primero la carta del extremo derecho si quieres conservar su efecto. El descarte no cuenta como agotamiento.",
	"bv_bronce":"Si ya tienes Bloqueo, aprovechas la defensa adicional y preparas Martirio para el siguiente ataque compatible.",
	"bv_avanzar":"Consume Martirio para infligir 5 de daño adicional. Al agotarse también alimenta los efectos de Herejía.",
	"bv_cilicio":"La vida que pagas deja Heridas. Con solo 1 de vida aún puedes robar, pero no obtienes Bloqueo.",
	"bv_diezmo":"Jugarla después de pagar vida aumenta el daño. Las Heridas se consumen al atacar.",
	"bv_pira":"Cuenta las cartas agotadas durante este combate. Las descartadas no aumentan el daño.",
	"bv_rito":"Comprueba el extremo derecho de la mano. Si no queda otra carta, no se activa Herejía.",
	"bv_cenizas":"Además de defenderte, prepara Herejía. Puedes convertir ese Bloqueo en daño.",
	"bv_ofrenda":"Prepara Herejía incluso cuando tu Cordura ya ha llegado a cero.",
	"bv_egida":"Antes de atacar, revisa la intención enemiga. Consumir el Bloqueo puede dejarte sin defensa.",
	"bv_vigilia":"El Bloqueo que te sobre puede protegerte al comenzar el próximo turno.",
	"bv_represalia":"El daño depende de lo que absorbiste el turno anterior. Ganar Bloqueo ahora no lo aumenta.",
	"bv_mandamiento":"Reserva el ataque para cuando veas Atar o Tajo en la intención enemiga.",
	"bv_medida":"Busca la cantidad exacta que falta para igualar el impacto y conseguir un Bloqueo perfecto.",
	"bv_replica":"Aprovecha el turno inmediatamente posterior a un Bloqueo perfecto.",
	"bv_quiebre":"Si ya tienes la marca, juega esta carta antes de otros ataques para aprovechar Vulnerable.",
	"bv_retorno":"Prepara la respuesta antes de recibir el golpe. Una segunda copia no duplica la devolución.",
	"bv_ceder":"Retira solo el exceso de defensa. Si quitas demasiado, el golpe te costará vida.",
	"bv_segunda":"En una ráfaga importa el primer impacto. Absórbelo entero para reforzar la defensa de los siguientes."
}
