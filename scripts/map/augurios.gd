extends CanvasLayer
## Augurios del Anillo Verde. La sala conserva su capítulo al volver al mapa.
const Green=preload("res://scripts/map/verde.gd")
const Pliego=preload("res://scripts/ui/ritual/pliego.gd")
const Journal=preload("res://scripts/ui/ritual/journal.gd")
const Astro=preload("res://scripts/ui/ritual/astro41.gd")
const Shore=preload("res://scripts/map/orilla.gd")
var beat:=0.
var river:=false
var strikes:=0
var bell_at:=.64
const LEGACY_ROOMS={8:"barca",1:"pozo",3:"mercader",7:"oraculo",11:"teatro",5:"grajo",9:"campana"}
# Las partidas anteriores conservan sus capítulos y las decisiones que ya tomaron.
const APERTURAS := ["callador","grajo","luto"]
const TARDE := {5:"pozo",7:"mercader",8:"barca",9:"campana",11:"oraculo",13:"teatro"}

static func room(column:int) -> String:
	var metrics:=RunState.run_metrics
	if metrics.get("giramecia",0)!=1:
		return LEGACY_ROOMS.get(column,"")
	if column not in [1,3]:
		return TARDE.get(column,"")
	# Las seis parejas se deciden con la semilla al crear el mapa. Volver atrás no las cambia.
	var pair:=posmod(int(metrics.get("green_seed",0)),6)
	var first:=pair%3
	var next:=1 if pair<3 else 2
	return APERTURAS[first if column==1 else (first+next)%3]

const ART={
	"callador":preload("res://art/events/callador.png"),
	"luto":preload("res://art/events/luto.png"),
	"barca":preload("res://art/events/barca.png"),
	"velo":preload("res://art/events/velo.png"),
	"grajo":preload("res://art/events/grajo.png"),
	"campana":preload("res://art/events/campana.png"),
	"pozo":preload("res://art/events/el_pozo_de_voces.png"),
	"mercader":preload("res://art/events/mercader_susurros.png"),
	"oraculo":preload("res://art/events/el_oraculo_de_hueso.png"),
	"teatro":preload("res://art/events/teatro_hali.png")
}
const CARDS={
	"contricion":preload("res://resources/letania/contricion.tres"),
	"plegaria":preload("res://resources/letania/plegaria.tres"),
	"voz":preload("res://resources/letania/voz.tres"),
	"hilo":preload("res://resources/letania/hilo.tres"),
	"bronce":preload("res://resources/letania/bronce.tres"),
	"vigilia":preload("res://resources/letania/vigilia.tres")
}
signal chosen(option:Dictionary)
signal finished
var book:Dictionary
var stack:VBoxContainer
var actions:VBoxContainer
var picture:TextureRect
var motion:=true
var clock:=0.
var resolved:=false
var locked:=false
var accent:=Color("ebc17b")
var pen:Control
var response:RichTextLabel
var skip:Button
var receipt:=""

static func option(id:String,text:String,reply:String,hp:=0,mind:=0,gold:=0,card:="")->Dictionary:
	return {"id":id,"text":text,"reply":reply,"hp":hp,"mind":mind,"gold":gold,"card":card}

static func chapter(key:String)->Dictionary:
	var history:Dictionary=RunState.run_metrics.get("nombre_prestado",{})
	var low:=RunState.player_current_sanity<50
	var title:=""
	var line:=""
	var whisper:=""
	var options:Array=[]
	match key:
		"callador":
			title="El Callador"
			line="El horno de Giramecia reparte una hogaza por boca. Las familias llevan meses sin declarar a sus muertos.\n\nLa panadera cuenta los nueve dientes que cuelgan del cuello del Callador. Mete ocho panes en el carro de las viudas. El noveno se lo envuelve a él."
			match history.get("luto",""):
				"esperar":line+="\nLos barqueros ya hacen cola con las botas en la mano."
				"pagar":line+="\nUna plañidera paga el suyo con dos monedas."
				"cargar":line+="\nEn la puerta, los porteadores se reparten el jornal."
				"velo":line+="\nEl delantal de la panadera lleva el mismo bordado que el velo."
			whisper="A través del papel se marcan dos hileras de mordiscos."
			options=[
				option("carro","Ayudar a empujar el carro","En la cuesta se parte una rueda. Mientras la calzas con el hombro, las viudas reparten el pan. Una de ellas te guarda la corteza.",-3,12),
				option("padron","Denunciar el reparto al alguacil","El alguacil tacha nueve nombres. La panadera vuelve a poner el pan en el escaparate. Las viudas se llevan el carro vacío.",0,-8,16),
				option("pasar","Dejar pasar el carro","La siguiente en la fila deja una dentadura entera sobre la tabla. El aprendiz va a por otra cesta.")]
			if low:options.append(option("miga","Partir la hogaza del Callador","Dentro, una muela diminuta sigue moliendo harina. La envuelves en el mismo papel.",-4,0,0,"bronce"))
		"luto":
			title="El precio del luto"
			line="Las tres plañideras han dejado el ataúd en medio del puente. Faltan dos monedas para completar su jornal.\n\nLa viuda ofrece los zapatos del difunto. Una de las tres ya se está probando el izquierdo."
			if history.get("callador")=="padron":
				line="El alguacil ha mandado enterrar a nueve vecinos en una tarde. Las plañideras han doblado la tarifa. A la primera viuda le faltan cuatro monedas. En el puente se amontonan los carros."
			elif history.get("callador")=="carro":
				line="Las plañideras han cortado el puente por dos monedas de jornal. La viuda que repartía el pan parte su hogaza en tres. Ninguna acepta el trato."
			elif history.get("callador")=="pasar":
				line="La mujer de la dentadura reparte pan entre los cocheros. En el puente, tres plañideras retienen un ataúd por dos monedas. El primer cochero deja que la yegua se coma la corteza."
			elif history.get("callador")=="miga":
				line="El Callador ha puesto media hogaza sobre el ataúd. Las plañideras la sacuden junto al oído. Sin la muela dentro, le exigen dos monedas."
			whisper="Bajo la tapa, dos talones marcan los pasos que faltan hasta el cementerio."
			options=[
				option("pagar","Completar el jornal","Las tres alzan el ataúd. El cochero estira las riendas. Apenas avanza un palmo antes de que el siguiente féretro le cierre el paso.",0,5,-4 if history.get("callador")=="padron" else -2),
				option("cargar","Tomar un extremo del ataúd","En la otra orilla, el gremio te entrega la paga del cuarto porteador. El puesto queda libre todos los jueves.",-3,0,9),
				option("esperar","Esperar junto a los carros","Los barqueros llegan con la marea. Antes de que anochezca han pasado todos los ataúdes a la otra orilla por la mitad de la tarifa.")]
			if low:options.append(option("velo","Recoger el velo de la ausente","Todavía conserva el calor de un cuello. Le han cosido un dobladillo nuevo para cada entierro.",0,-6,0,"hilo"))
		"bronce","aula":
			var mark:String=Shore.prior().get("id","")
			if key=="bronce":
				title="El oído del bronce"
				line="En Giramecia cada familia tenía un toque para pedir la barca. La hija del campanero grabó los compases en la cara interior del bronce.\n\nDonde dice «escuela» hay dos rayas cortas y una larga. Las de su hermano."
				whisper="Sobre las rayas, el sello del recaudador. «Desde hoy, prioridad al grano»."
				options=[
					option("guardar","Amortiguar el badajo","Por primera vez desde la crecida, los vecinos duermen la noche entera. La campanera sigue contando con los dedos.",-2,9),
					option("cortar","Cortar el hilo rojo","Del dobladillo cae una moneda del recaudador. En el canto se lee «Una plaza en la barca».",0,-7,12),
					option("llamar","Repetir los tres golpes","Un barquero deja el plato a medias. Desata la única barca que aún lleva bancos.",0,-5,0,"hilo")]
				if low:options.append(option("bordar","Anudar el hilo a la cuerda","La cuerda se tensa. Bajo el barro de la orilla asoman los peldaños del embarcadero.",-3,4,0,"hilo"))
			else:
				title="La última lista"
				var trace:String={"guardar":"El lino del badajo se seca en el alféizar.","llamar":"El barquero ha llegado hasta la puerta del aula.","cortar":"El hilo cortado flota entre los pupitres.","bordar":"El hilo rojo llega desde el muelle hasta la escuela."}.get(mark,"La marea ha dejado los pupitres contra la puerta.")
				line=trace+"\n\nLa maestra pasó lista en el reverso de una orden de carga. Por cada niño tachado, un saco más en la barca. La Escucha intenta borrar la raya que cruza el nombre de su hermano."
				whisper="La última raya aún está húmeda. El recaudador sigue a sueldo."
				options=[
					option("guardar","Pasar lista con la maestra","La Escucha levanta la mano por su hermano. En el muelle, dos estibadores bajan un saco.",-3,12),
					option("cortar","Vender la campanilla","El comprador la pesa en la misma balanza que usaron para el grano.",0,-10,18),
					option("llamar","Colgar la lista en el muelle","Los barqueros se quitan los sombreros. Uno baja al almacén y abre las compuertas.",0,-6,0,"hilo")]
				if low:options.append(option("bordar","Coser los nombres al velo","Una puntada por cada niño. Para su hermano, la campanera deja un hilo largo.",-4,5,0,"hilo"))
		"barca","velo":
			var mark:String=Shore.prior().get("id","")
			title="La barca que faltaba"
			line="Las lavanderas llevan quince años pagando el amarre de una barca hundida. Hoy ha vuelto. Trae un velo en el banco y una campanilla atada a la proa.\n\nLa mayor pone a hervir agua para quitar la brea del encaje."
			whisper="A ras del agua se ven manos pequeñas empujando la quilla."
			if key=="velo":
				title="El revés del velo"
				match mark:
					"guardar":line="Las lavanderas han descosido el lino de la campanilla. La Escucha lo extiende sobre las rodillas. A contraluz se distingue el plano de la escuela."
					"cortar":line="La barca sin amarra encalló en el patio de la escuela. Las lavanderas tienden allí el velo. De la costura caen granos de trigo negro."
					"llamar":line="Desde aquel toque, los barqueros hacen un viaje de más al anochecer. La Escucha borda un nombre en el velo por cada asiento que vuelve mojado."
					"bordar":line="La Escucha ha repetido la puntada del nombre de su hermano hasta cubrir el velo. Las lavanderas reconocen la letra de la maestra."
					_:line="Dos lavanderas sujetan el velo al sol. La Escucha busca el nombre de su hermano entre las costuras."
				whisper="El bordado se lee por el lado que toca la piel. Es la lista de pasajeros."
			options=[
				option("guardar","Envolver la campana en lino" if key=="barca" else "Cubrirle la garganta","La mayor aviva la lumbre. Las demás le dejan a La Escucha el banco más cercano al fuego.",-3,12),
				option("cortar","Cortar la amarra" if key=="barca" else "Cortar el cordón","Entre las fibras aparece un diente de oro con la marca del recaudador. Una lavandera mira hacia el puesto de guardia.",0,-9,16),
				option("llamar","Dar un toque de partida","Los hombres del muelle sueltan las amarras por costumbre. A mitad del río descubren el peso de los asientos vacíos.",0,-8,0,"voz")]
			if low:options.append(option("bordar","Bordar el nombre del niño","La aguja atraviesa la palma. La Escucha sostiene el otro extremo del hilo hasta que la barca toca tierra.",-4,0,0,"hilo"))
		"grajo":
			title="La lengua del bronce"
			line="El badajo de la parroquia lleva tres días fuera de la torre. Un grajo intenta enterrarlo en el trigal.\n\nCada vez que el bronce toca el suelo, se enciende una ventana en la aldea vacía. Ya van dos."
			whisper="El grajo lleva en una pata el anillo del sacristán."
			options=[
				option("llevar","Cargar con el badajo","El bronce pesa como una puerta. Al echarlo al hombro oyes tres golpes desde dentro.",-4,0,0,"contricion"),
				option("enterrar","Enterrarlo entre las raíces","El ave apisona el barro con las patas. A lo lejos se apaga una ventana.",0,12,-7),
				option("dejar","Seguir el surco","El grajo sigue escarbando. Al volverte ves un camino de espigas dobladas que llega hasta la torre.")]
			if low:options.append(option("nudo","Aprender el nudo del sacristán","El grajo te guía el pulgar con el pico. El último lazo queda abierto para que pase el aire.",0,-8,0,"hilo"))
		"campana":
			title="La aldea suspendida"
			line="En la aldea vacía aún se sirve la cena. A las seis, la cocinera sube una olla a la torre. Dentro de la campana se encienden las ventanas. Una cinta baja hasta el asa de la olla."
			match history.get("grajo",""):
				"llevar":line="El badajo se agita en el zurrón. Dentro de la campana, una aldea entera pone la mesa. La cocinera anuda una cinta al yugo.\n\n—Un toque para que vuelvan. Dos para que recuerden dónde murieron."
				"enterrar":line="Cae tierra de la campana. Dentro del bronce solo queda una casa a oscuras. La cocinera tacha al sacristán de la lista de comensales y acorta la cinta un palmo."
				"nudo":line="Por el lazo abierto del sacristán pasan platos de estaño. La cocinera recoge la cinta y los llena de sopa. Al otro lado del bronce, una aldea entera aguarda la cena."
				"dejar":line="El surco termina en la torre. Por la cinta de la campana trepa una fila de hormigas, cada una con una miga. Dentro del bronce las esperan dos familias con la mesa puesta."
			whisper="Todas las cocinas tienen el mismo almanaque. Es la víspera de la Obra."
			options=[
				option("cinta","Cortar la cinta","Una hilera de luces baja la escalera. La cocinera deja la olla en el umbral. Por la mañana, las casas huelen a caldo.",10,-12),
				option("rezar","Pagar una misa por la aldea","El monaguillo retira un plato de cada mesa. El párroco guarda la colecta en la olla vacía.",0,0,-12,"plegaria"),
				option("bajar","Bajar en silencio","La cocinera friega la olla en la fuente. Antes de acostarse, pone las lentejas de mañana en remojo.")]
			if history.get("grajo")=="llevar":
				options.append(option("doblar","Devolver el badajo y tocar dos veces","Al primer toque se abren las puertas. Al segundo, las familias salen juntas. El grajo cierra la iglesia.",6,12))
			elif low or history.get("grajo")=="nudo":
				options.append(option("lazo","Abrir el último lazo","Cede la cinta. Caen las monedas de la colecta y un centenar de cucharas aún calientes.",-3,16,12))
		"pozo":
			title="El pozo de las voces"
			line="Las suplentes de Hali bajan sus fichas de jornal en un cubo. Desde el fondo, la compañía pasa lista.\n\nLa última ficha lleva trece temporadas subiendo en blanco. Una niña la seca en el delantal y vuelve a echarla."
			whisper="Al mojarse, la madera deja ver cuatro letras bajo la cera. Inés."
			options=[
				option("prestar","Prestarle un nombre del registro","La niña copia un nombre de la lista de difuntos. El pagador desliza una moneda por la ranura del brocal. Es su primer jornal.",0,-9,0,"voz"),
				option("tirar","Izar el segundo cubo","La soga abre las palmas. El cubo trae las fichas que el pagador daba por perdidas. Las suplentes se sientan a hacer cuentas.",-4,14),
				option("callar","Tapar el brocal","El pagador cierra la caja. Las muchachas se turnan para vigilar la losa hasta que amanezca.")]
			if low:options.append(option("ines","Raspar la cera de la ficha","Inés frota las letras con el pulgar. Antes de irse, corta una cinta del delantal para vendarte la mano.",5,-6))
		"mercader":
			title="El mercader de susurros"
			line="Los revendedores de Hali compran por adelantado los aplausos del estreno. Un mercader guarda en cajas de rapé el minuto de silencio que los precede.\n\nLe queda una caja. Lleva el número trece."
			match history.get("pozo",""):
				"prestar":line="Con su primer jornal, la suplente compró un minuto de silencio. El mercader ya lo ha vuelto a envasar. En la caja, bajo el número trece, quedan dos sellos de venta."
				"tirar":line="Las suplentes han venido a cobrar los atrasos. El mercader paga con minutos de silencio en cajas de rapé. Las más veteranas abren la caja antes de firmar."
				"callar":line="Sin jornales en el pozo, las suplentes venden hasta los silencios entre actos. El mercader los mide con un reloj de arena."
				"ines":line="El mercader retira una caja del escaparate. Inés ha reclamado los trece años de silencio que se vendieron a su costa."
			whisper="Entre el forro y la tapa sigue sentado el público de la primera función."
			options=[
				option("comprar","Comprar un minuto de silencio","Dentro de la caja, el acomodador cuenta las butacas. Al llegar a la trece, vuelve a empezar.",0,0,-16,"vigilia"),
				option("vender","Vender un aplauso por adelantado","El mercader estampa el recibo. Las manos se te juntan solas cuando el sello toca el papel.",0,-10,22),
				option("pasar","Dejar la caja cerrada","Se la lleva un hombre de luto. Su mujer lleva tres noches oyendo el estreno a través de la pared.")]
			if low:options.append(option("coser","Descoser el forro","El mercader saca hilo nuevo sin levantar la vista. Bajo la seda, el patio de butacas queda a la intemperie.",-4,0,0,"hilo"))
		"oraculo":
			title="El oráculo de hueso"
			line="Los empresarios calculan la duración de la temporada por lo que tarda en apagarse un aplauso dentro de tres vasijas de hueso.\n\nEl aplauso de la vasija central dura ya tres generaciones."
			match history.get("mercader",""):
				"comprar":line="El minuto de silencio se escapa de la caja. Dos vasijas de hueso enmudecen. En la del centro el acomodador sigue contando hasta trece. El empresario renueva los contratos."
				"vender":line="Alguien ha vaciado los aplausos comprados en tres vasijas de hueso. La del centro lleva la misma marca que el recibo. El empresario ya anuncia otra temporada."
				"pasar":line="El hombre de luto abre la caja de silencio sobre tres vasijas de hueso. El aplauso del centro se cuela por la rendija. El hombre cierra la tapa y pide que le devuelvan el dinero."
				"coser":line="Por la costura abierta se ha vaciado el patio de butacas. Los empresarios recogen a los espectadores con tres vasijas de hueso. Apenas llenan una."
			whisper="En el borde de cada vasija hay un surco de uñas por dentro."
			options=[
				option("romper","Romper el cuenco del centro","Pasan horas antes de que el último par de manos salga de los fragmentos. Los empresarios mandan cerrar las puertas.",-5,0,0,"bronce"),
				option("agua","Beber del cuenco frío","Sabe a lluvia. En el fondo, un acomodador abre el paraguas.",9,-11),
				option("enterrar","Enterrar los tres","Los empresarios clavan una estaca en la tierra para saber dónde levantar el próximo teatro.")]
			if low:options.append(option("silencio","Pagar por un minuto de silencio","Durante sesenta segundos, los operarios consiguen oírse. Salen por la puerta de carga y se llevan la llave.",0,18,-8))
		"teatro":
			title="La última butaca de Hali"
			line="La suplente de la butaca trece lleva el abrigo puesto bajo el traje. Su contrato termina en cuanto aparezca su nombre en el programa. El impresor ha vuelto a dejar un hueco."
			match history.get("pozo",""):
				"prestar":line="La suplente cobró con el nombre de un difunto. Ahora la compañía exige que él firme su baja. Ella espera en la butaca trece, con el abrigo puesto."
				"tirar":line="Las suplentes han clavado las fichas de jornal en la puerta del teatro. Solo queda una en su sitio. La muchacha de la butaca trece espera a que impriman su nombre."
				"callar":line="Las muchachas han traído la losa del pozo. Con ella bloquean la entrada de los abonados. Dentro, la suplente de la butaca trece se abrocha el abrigo."
				"ines":line="Inés ha cosido la ficha a su abrigo. El impresor deja un hueco en el programa. Mientras siga en blanco, le toca volver a escena."
			match history.get("oraculo",""):
				"romper":line+="\nLas manos sueltas aplauden bajo las butacas."
				"enterrar":line+="\nYa están midiendo el terreno para el próximo teatro."
				"agua":line+="\nGotea el techo. El acomodador abre su paraguas."
				"silencio":line+="\nLa puerta de carga sigue cerrada por fuera."
			whisper="En la caja de tipos, cuatro letras apartadas. I, N, É, S."
			options=[
				option("ocupar","Ocupar su lugar","La muchacha sale por el patio. El sastre te clava los alfileres sin esperar a que termine el saludo.",-6,20),
				option("fuego","Quemar el programa","El impresor se arremanga. Por cada copia que arde puede facturar dos más.",12,-14),
				option("irse","Salir antes del saludo","La suplente cuelga el abrigo en el respaldo. El apuntador vuelve la primera hoja.")]
			if low or history.get("pozo")=="ines":
				options.append(option("libre","Imprimir el nombre de Inés","El impresor seca la tinta con arena. Inés dobla el programa, recoge su paga y sale por la puerta del público.",6,6))
	return {"key":key,"title":title,"line":line,"whisper":whisper if low else "","options":options}

static func allowed(o:Dictionary)->bool:
	return RunState.player_current_health+o.hp>0 and Green.gold()+o.gold>=0

static func cost(o:Dictionary)->String:
	var terms:=PackedStringArray()
	var hp:=mini(o.hp,RunState.player_max_health-RunState.player_current_health)
	var mind:=clampi(o.mind,-RunState.player_current_sanity,RunState.player_max_sanity-RunState.player_current_sanity)
	for pair in [[hp,"vida"],[mind,"cordura"],[o.gold,"oro"]]:
		if pair[0]!=0:terms.append("%+d %s"%pair)
	if o.card!="":terms.append("Añade "+CARDS[o.card].card_name)
	return "  ·  ".join(terms) if terms.size() else "Sin coste"

static func apply(key:String,o:Dictionary)->bool:
	if o.is_empty() or not allowed(o):return false
	var history:Dictionary=RunState.run_metrics.get("nombre_prestado",{})
	if history.has(key) or not chapter(key).options.has(o):return false
	if key in ["barca","velo","bronce","aula"] and not Shore.save(o.id):return false
	if not Green.apply([o.text,o.hp,o.mind,o.gold,key+"_"+o.id]):return false
	if o.card!="":RunState.current_deck.append(CARDS[o.card])
	history[key]=o.id
	RunState.run_metrics.nombre_prestado=history
	return true

func _cycle()->String:
	if book.key in ["callador","luto"]:return "LOS OFICIOS DE GIRAMECIA"
	if book.key in ["bronce","aula"]:return "LA ESCUCHA   ·   LOS NIÑOS DE GIRAMECIA"
	if river:return "LA ESCUCHA   ·   LA OTRA ORILLA"
	return "LAS CASAS DEL BRONCE" if book.key in ["grajo","campana"] else "EL NOMBRE PRESTADO"

static func illustration(key:String)->Texture2D:
	if key in ["bronce","aula"]:
		var page:=AtlasTexture.new()
		page.atlas=preload("res://art/events/giramecia49.png")
		var half:=page.atlas.get_width()/2
		page.region=Rect2(half if key=="aula" else 0,0,half,page.atlas.get_height())
		page.filter_clip=true
		return page
	elif key=="luto":
		var page:=AtlasTexture.new()
		page.atlas=ART[key]
		page.region=Rect2(0,0,page.atlas.get_width()/2,page.atlas.get_height())
		page.filter_clip=true
		return page
	return ART[key]

func show_chapter(key:String,animate:bool):
	layer=85
	motion=animate
	book=chapter(key)
	river=key in ["barca","velo","bronce","aula"]
	accent={"callador":Color("dbaf70"),"luto":Color("e19475"),"bronce":Color("ffce81"),"aula":Color("99dade"),"barca":Color("a4cde4"),"velo":Color("f1c485"),"grajo":Color("ecc288"),"campana":Color("faaf88"),"pozo":Color("98d5e6"),"mercader":Color("ffca79"),"oraculo":Color("e9d9b8"),"teatro":Color("d5abfb")}[key]
	_display(key)

func _display(key:String,custom:Texture2D=null):
	var shade:=ColorRect.new()
	shade.color=Color("05040ae9")
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel:=PanelContainer.new()
	shade.add_child(panel)
	Pliego.frame(panel,accent)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal=Control.GROW_DIRECTION_BOTH
	panel.grow_vertical=Control.GROW_DIRECTION_BOTH
	var row:=HBoxContainer.new()
	panel.add_child(row)
	row.add_theme_constant_override("separation",48)
	picture=TextureRect.new()
	picture.texture=custom if custom else illustration(key)
	if river:
		Shore.sound(self,"aliento" if key=="velo" else "niebla",-15.)
		if not motion and key in ["barca","velo"]:
			Shore.sound(self,"toque",-9.)
			bell_at=-1.
	stack=Pliego.side(row,picture,key,motion)
	pen=Control.new()
	pen.mouse_filter=Control.MOUSE_FILTER_IGNORE
	picture.add_child(pen)
	pen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pen.draw.connect(_paint)
	response=Pliego.heading(stack,_cycle(),book.title,book.line,accent,motion)
	actions=VBoxContainer.new()
	actions.add_theme_constant_override("separation",8)
	stack.add_child(actions)
	if book.whisper!="":
		var voice:=RitualDesign.label(book.whisper,21,Color("d9baff"),true)
		voice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		actions.add_child(voice)
	var first:Button
	for o in book.options:
		var b:=Button.new()
		b.disabled=not allowed(o)
		Pliego.choice(b,o.text,o.get("note",cost(o))+("   ·   Insuficiente" if b.disabled else ""),accent,Pliego.emblem(o))
		b.custom_minimum_size.y=78
		actions.add_child(b)
		if CARDS.has(o.card):preload("res://scripts/ui/ritual/carta_citada.gd").asociar(b,CARDS[o.card])
		b.pressed.connect(_choose.bind(o))
		if not b.disabled and first==null:first=b
	skip=Button.new()
	skip.text="Volver al mapa"
	Journal.link(skip)
	skip.custom_minimum_size.y=44
	stack.add_child(skip)
	skip.pressed.connect(_back)
	var buttons:Array=actions.get_children().filter(func(n):return n is Button and not n.disabled)
	if custom:skip.hide()
	else:buttons.append(skip)
	for i in buttons.size():
		var button:Button=buttons[i]
		button.focus_neighbor_top=button.get_path_to(buttons[i-1])
		button.focus_neighbor_bottom=button.get_path_to(buttons[(i+1)%buttons.size()])
		button.focus_previous=button.focus_neighbor_top
		button.focus_next=button.focus_neighbor_bottom
		button.focus_neighbor_left=NodePath(".")
		button.focus_neighbor_right=NodePath(".")
	preload("res://scripts/ui/ritual/foco_eleccion.gd").preparar(first)
	if motion:
		panel.modulate.a=0
		panel.create_tween().tween_property(panel,"modulate:a",1.,.2)
	else:
		set_process(false)
		var sky=panel.get_node_or_null("Firmamento")
		if sky:sky.hide()

func _choose(o:Dictionary):
	if locked or not allowed(o):return
	locked=true
	receipt=cost(o)
	chosen.emit(o)

func _back():
	if locked:return
	locked=true
	if resolved:finished.emit()
	else:chosen.emit({})

func _unhandled_input(event):
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()

func conclude(o:Dictionary):
	resolved=true
	actions.hide()
	stack.add_theme_constant_override("separation",32)
	response.add_theme_constant_override("line_separation",10)
	response.write(o.reply,30,motion)
	response.custom_minimum_size.y=180
	var result=Pliego.Pulso.detalle(stack,o.text+" · "+receipt,21,accent)
	stack.move_child(result,skip.get_index())
	skip.text="Continuar"
	skip.focus_neighbor_top=NodePath(".")
	skip.focus_neighbor_bottom=NodePath(".")
	skip.focus_next=NodePath(".")
	skip.focus_previous=NodePath(".")
	preload("res://scripts/ui/ritual/foco_eleccion.gd").preparar(skip)
	if river:
		bell_at=-1.
		beat=clock
		Shore.sound(self,{"guardar":"aliento","cortar":"niebla","llamar":"eco","bordar":"toque"}[o.id],-9.)
	else:AudioManager.cue_162("papel")
	await get_tree().process_frame
	locked=false
	await finished

func _process(dt):
	clock+=dt
	if river:
		if motion:
			picture.material.set_shader_parameter("clock",clock)
			picture.material.set_shader_parameter("echo",exp(-3.*(clock-beat)) if beat>0 else 0.)
		if bell_at>0. and clock>=bell_at:
			beat=clock
			if book.key in ["bronce","aula"]:
				strikes+=1
				Shore.sound(self,"eco" if strikes==3 else "toque",-12.,.78 if strikes==3 else 1.33)
				bell_at=clock+.32 if strikes<3 else -1.
			else:
				Shore.sound(self,"eco" if book.key=="velo" else "toque",-10.)
				bell_at=-1.
	if is_instance_valid(pen):pen.queue_redraw()

func _paint():
	if not motion:return
	var size:=pen.size
	var t:=clock
	if river:
		if book.key in ["bronce","aula"]:
			var deep:bool=book.key=="aula"
			var source:=size*(Vector2(.575,.64) if deep else Vector2(.81,.627))
			var power:=exp(-3.*(clock-beat)) if beat>0 else 0.
			for i in 14:
				pen.draw_circle(source,5.+i*4.,Color(Color("ffbf54"),power*.046))
			for i in 44:
				var f:=fposmod(t*(.055+.012*(i%6))+i*.618,1.)
				var pt:=Vector2(.5+.46*sin(i*4.72)+.025*sin(i+t*1.4),1.-f)*size
				var tint:=Color(accent,.58*sin(f*PI))
				if deep:pen.draw_arc(pt,1.+i%4,2.9,5.3,9,tint,1.,true)
				else:pen.draw_circle(pt,1.+i%2,tint)
			return
		Shore.draw(pen,book.key=="velo",clock,clock-beat if beat>0 else 12.)
		return
	match book.key:
		"callador":
			# El brillo pasa de cascabel en cascabel y se pierde en la manga.
			var chain:=[Vector2(.234,.63),Vector2(.274,.663),Vector2(.356,.682),Vector2(.434,.67),Vector2(.522,.651),Vector2(.61,.628),Vector2(.688,.59),Vector2(.752,.555),Vector2(.826,.512)]
			var step:=fposmod(t*2.9,13.)-1.
			for i in chain.size():
				var flash:=exp(-3.*pow(float(i)-step,2.))
				if flash>.01:Astro.star(pen,size*chain[i],10.,Color(accent,flash*.94))
		"luto":
			# Tres lágrimas de cera, a destiempo. Coordenadas del medio atlas.
			var masks:=[Vector2(.119,.285),Vector2(.504,.111),Vector2(.837,.17)]
			for i in 3:
				var age:=fposmod(t*.205+i*.397,1.)
				var start:Vector2=masks[i]
				start.x=(start.x-.05556)*1.125
				var tip:Vector2=size*(start+Vector2(.009*sin(age*5.),.24*age*age))
				var wax:=Color("fbd396",sin(PI*age)*.85)
				pen.draw_line(tip,tip-Vector2(0,2.+12.*age),wax,1.6,true)
				pen.draw_circle(tip,2.5,wax)
		"campana":
			for k in [Vector2(.427,.36),Vector2(.448,.399),Vector2(.461,.398),Vector2(.517,.414),Vector2(.382,.38)]:
				var pulse:=pow(.5+.5*sin(t*2.4+k.x*44),3.)
				for n in 5:pen.draw_circle(k*size,2.+n*2.,Color(accent,.12*pulse))
		"grajo":
			Astro.star(pen,size*Vector2(.485,.705),10.,Color(accent,pow(.5+.5*cos(t*1.7),6.)*.72))
			for j in 17:
				var p:=Vector2(fposmod(j*.337+t*.052,1.),.18+.75*fposmod(j*.731,1.)+.04*sin(t+j))
				pen.draw_line(p*size,p*size+Vector2(6,3*sin(t+j)),Color(accent,.47),1.6,true)
		"pozo":
			for j in 3:
				var f:=fposmod(t*.32+j/3.,1.)
				pen.draw_set_transform(size*Vector2(.245,.663),-.08,Vector2(1,.62))
				pen.draw_arc(Vector2.ZERO,3+54*f,0,TAU,72,Color(accent,.35*sin(f*PI)),2,true)
			pen.draw_set_transform(Vector2.ZERO)
			for j in 18:
				var age:=fposmod(t*.19+j*.618,1.)
				var pos:=Vector2(.242+(.049+.10*age)*sin(j+age*6.),.666-.49*age)
				pen.draw_arc(pos*size,3.+j%5,age*6.,age*6.+2.3,12,Color(accent,.71*sin(age*PI)),1.4,true)
		"mercader":
			for j in 32:
				var age:=fposmod(t*(.083+.012*(j%4))+j*.618,1.)
				var pos:=Vector2(.308+.17*age*sin(j+age*4.),.342-.32*age)
				Astro.star(pen,pos*size,3.8 if j%5==0 else 2.,Color(accent,.78*sin(PI*age)))
		"oraculo":
			var eye:=Vector2(.812,.807)*size
			var open:=smoothstep(.2,.62,sin(1.52*t))
			pen.draw_line(eye-Vector2(10,-4)*open,eye+Vector2(10,-4)*open,Color("231919",open),5.*open+.1,true)
			pen.draw_circle(eye+Vector2(3.*sin(3.*t),0),3.*open,Color(accent,open))
		"teatro":
			# La mirada aparece en la cuenca sólo durante el paso de la luz.
			var glance:=pow(.5+.5*sin(t*.87),5.)
			var eye:=size*Vector2(.898+.032*sin(t*2.1),.598)
			for j in 8:pen.draw_circle(eye,3.+2.*j,Color(accent,.043*glance))
			Astro.star(pen,eye,7.,Color(accent,glance))
			for j in 19:
				var age:=fposmod(t*.095+j*.618,1.)
				var x:=.68+.23*sin(t*.87)-age*.46+.102*sin(j*13.)
				pen.draw_circle(size*Vector2(x,age),1.+j%2,Color(accent,.54*sin(age*PI)))
