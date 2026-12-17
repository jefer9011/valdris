extends CanvasLayer
## El nombre prestado. Las salas A conservan sus símbolos y conexiones al guardar.
const Green=preload("res://scripts/map/verde.gd")
const Journal=preload("res://scripts/ui/ritual/journal.gd")
const Astro=preload("res://scripts/ui/ritual/astro41.gd")
const Shore=preload("res://scripts/map/orilla.gd")
var beat:=0.
var river:=false
var strikes:=0
var bell_at:=.64
const ROOMS={8:"barca",1:"pozo",3:"mercader",7:"oraculo",11:"teatro",5:"grajo",9:"campana"}
const ART={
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
var response:Label
var skip:Button
var ink_tween:Tween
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
		"bronce","aula":
			var mark:String=Shore.prior().get("id","")
			title="El oído del bronce"
			line="La hija del campanero apoyaba la mejilla en el bronce. Cada niño tenía un toque para pedir la barca.\n\n—Mi hermano daba dos cortos y uno largo. Hasta dormida sabía que era él."
			whisper="Bajo el repique distingues una orden. «A la escuela. Cerrad por fuera»."
			options=[
				option("guardar","Amortiguar el badajo","La niña duerme por fin. En sueños sigue contando con los dedos.",-2,9),
				option("cortar","Cortar el hilo rojo","Cae una moneda del recaudador. En el canto se lee «Una plaza en la barca».",0,-7,12),
				option("llamar","Repetir los tres golpes","Del otro lado del río te contestan a la vez todas las campanas.",0,-5,0,"hilo")]
			if low:options.append(option("bordar","Anudar el hilo a tu muñeca","El pulso de un niño se adelanta al tuyo.",-3,4,0,"hilo"))
			if key=="aula":
				title="La última lista"
				var reply:String={"guardar":"El badajo envuelto golpea sin sonar.","llamar":"El aula repite tus tres golpes.","cortar":"El hilo cortado flota entre los pupitres.","bordar":"El hilo tira de tu muñeca."}.get(mark,"La campanilla se mueve.")
				line=reply+"\n\n—El recaudador encerró a los niños aquí para salvar el grano en las barcas. El río subió. Oí a mi hermano hasta que el agua cubrió el campanario."
				whisper="Una voz completa la lista. «Faltas tú, hermana»."
				options=[
					option("guardar","Pasar lista por ella","Al último nombre, La Escucha responde «Presente». Por primera vez se incluye entre los vivos.",-3,12),
					option("cortar","Vender la campanilla","El comprador la pesa en la misma balanza que usaron para el grano.",0,-10,18),
					option("llamar","Prometer volver por ellos","Una silla se aparta de la mesa. Desde ahora te guardan sitio.",0,-6,0,"hilo")]
				if low:options.append(option("bordar","Coser los nombres al velo","Una puntada por cada niño. Para su hermano deja un hilo largo.",-4,5,0,"hilo"))
		"barca","velo":
			var past:=Shore.prior()
			var mark:String=past.get("id","")
			title="La barca que faltaba"
			line="Alguien ha dejado un velo en el banco. La campanilla de la amarra suena una vez. Desde el agua, un niño pregunta…\n\n—¿Es mi hermana? Mamá dice que ya han vuelto todas las barcas."
			whisper="Oyes una respuesta en el fondo del río. «Ella cuenta las luces. Yo cuento a los que faltan»."
			if key=="velo":
				title="El revés del velo"
				match mark:
					"guardar":line="La Escucha lleva al cuello la campanilla que envolviste. Tu nudo sigue intacto.\n\n—Mi hermano pudo dormir aquella noche. ¿Me dejarás oírlo hoy?"
					"cortar":line="La Escucha te ofrece los dos extremos de la cuerda que cortaste. De cada uno gotea agua negra.\n\n—La barca volvió sola. Él todavía me espera en la otra orilla."
					"llamar":line="La Escucha alza el velo. Tu nombre está cosido junto al de su hermano.\n\n—Contestaste por mí. Desde entonces, cuando intenta llamarme, pronuncia tu nombre."
					_:line="En el velo de La Escucha descubres la puntada que aprendiste bajo el agua.\n\n—Hay sitio para un nombre más. ¿A quién quieres que recuerde?"
				whisper="Descifras el bordado. «Los nombres se leen por el lado que toca la piel»."
			options=[
				option("guardar","Envolver la campana en lino" if key=="barca" else "Cubrirle la garganta","El río queda en silencio. Al otro lado, alguien apaga la última lámpara.",-3,12),
				option("cortar","Cortar la amarra" if key=="barca" else "Cortar el cordón","El agua se lleva la cuerda. Entre las fibras encuentras un diente de oro con la marca del recaudador.",0,-9,16),
				option("llamar","Contestar con un toque","Un segundo toque nace bajo tus costillas. La próxima vez que la llames, bastará con respirar.",0,-8,0,"voz")]
			if low:options.append(option("bordar","Bordar el nombre del niño","La aguja te atraviesa la palma. Una voz de niño contesta desde la orilla. «Ya puedes dejar de contar».",-4,0,0,"hilo"))
		"grajo":
			title="La lengua del bronce"
			line="Un grajo tira de una cinta atada al badajo de la parroquia. A cada tirón, una espiga se inclina hacia la aldea.\n\n—Ayúdame a enterrarlo —dice con voz de sacristán—. Ya han vuelto dos casas."
			whisper="Entiendes lo que grazna entre palabras. «La tercera es la mía»."
			options=[
				option("llevar","Cargar con el badajo","El bronce pesa como una puerta. Al echarlo al hombro oyes tres golpes desde dentro.",-4,0,0,"contricion"),
				option("enterrar","Enterrarlo entre las raíces","El ave apisona el barro con las patas. A lo lejos se apaga una ventana.",0,12,-7),
				option("dejar","Seguir el surco","El grajo sigue tirando. Al volverte ves un camino de espigas dobladas que llega hasta la torre.")]
			if low:options.append(option("nudo","Aprender el nudo del sacristán","El grajo te guía el pulgar con el pico. El último lazo queda abierto para que pase el aire.",0,-8,0,"hilo"))
		"campana":
			title="La aldea suspendida"
			line="Abajo, las casas están vacías. Dentro de la campana arden las luces de esas mismas casas.\n\n—Toca a cena —pide una mujer desde una ventana—. Los niños no vuelven hasta que oyen el bronce."
			match history.get("grajo",""):
				"llevar":line="El badajo se agita en tu zurrón. Dentro de la campana, una aldea entera pone la mesa.\n\n—Un toque para que vuelvan —susurra una mujer—. Dos para que recuerden dónde murieron."
				"enterrar":line="Tierra húmeda cae de la campana. Entre las casas encendidas en su interior, una permanece oscura.\n\n—El sacristán ya duerme —dice una mujer—. ¿Y nosotros?"
				"nudo":line="Reconoces el nudo abierto. Por ese lazo pasan las voces de las familias atrapadas en el bronce.\n\n—Si tiras de la cinta, ¿cabremos todos?"
			whisper="Las ventanas se encienden al ritmo de una frase. «Aquí todavía es la víspera de la Obra»."
			options=[
				option("cinta","Cortar la cinta","Una hilera de luces baja por la escalera. Al pasar junto a ti, cada una te deja un poco de su calor.",10,-12),
				option("rezar","Rezar por las casas vacías","En la plaza, alguien retira un plato de cada mesa. Al fin se oye el ruido de los cubiertos.",0,0,-12,"plegaria"),
				option("bajar","Bajar en silencio","Durante el descenso cuentas catorce escalones. En el último, una mujer vuelve a pedirte que toques a cena.")]
			if history.get("grajo")=="llevar":
				options.append(option("doblar","Devolver el badajo y tocar dos veces","Al primer toque se abren las puertas. Al segundo, las familias salen juntas. El grajo cierra la iglesia.",6,12))
			elif low or history.get("grajo")=="nudo":
				options.append(option("lazo","Abrir el último lazo","El hilo se desliza entre tus dedos. Un centenar de voces cruza la torre y se pierde en el trigo.",-3,16,12))
		"pozo":
			title="El pozo de las voces"
			line="El cubo sube seco. En el fondo, alguien ensaya tu nombre hasta acertar con la voz de tu madre.\n\n—Clea, cuando llamen a los que faltan, ¿contesto por ti?"
			whisper="Bajo el agua entiendes otra voz. «Me llamo Inés. Aquí abajo se me olvida»."
			options=[
				option("prestar","Prestarle tu nombre","—Solo hasta el alba —dices.\nEl eco te da las gracias antes de que abras la boca.",0,-9,0,"voz"),
				option("tirar","Tirar de la cuerda","La soga te abre las palmas. Al otro extremo hay una campanilla de escuela. Por fin recuerdas la salida.",-4,14),
				option("callar","Tapar el brocal","Una piedra basta. Un rato después, tus propias pisadas empiezan a llamarte.")]
			if low:options.append(option("ines","Responder «Inés»","—¡Esa soy yo!\nEl cubo vuelve con una cinta de pelo. Te la anudas al pulso.",5,-6))
		"mercader":
			title="El mercader de susurros"
			line="El mercader acerca una caja a tu oído. Dentro se oye el roce de un vestido al sentarse.\n\n—Vendo el último minuto antes de que se alzara el telón."
			if history.get("pozo")=="prestar":line="—Ya viniste esta mañana, Clea.\n\nTe enseña un recibo con tu firma. La letra es de una niña. Dentro de la caja, alguien contiene la risa."
			whisper="Lees el precio cosido al forro. «Un recuerdo de casa»."
			options=[
				option("comprar","Comprar el minuto","Oyes al acomodador contar las butacas. Al llegar a la trece, vuelve a empezar.",0,0,-16,"vigilia"),
				option("vender","Vender el camino de vuelta","Te paga con monedas tibias. Sabes dónde naciste. Ya no sabes llegar.",0,-10,22),
				option("pasar","Dejar la caja cerrada","El mercader se aparta. Desde la caja te desean buen viaje.")]
			if low:options.append(option("coser","Descoser el forro","La hebra se desliza bajo tu piel. Ahora sabes por qué nunca se cierran las cortinas.",-4,0,0,"hilo"))
		"oraculo":
			title="El oráculo de hueso"
			line="Tres vasijas tiemblan sobre una columna de vértebras.\n\n—Uno de estos cuencos guarda el aplauso que despertó al rey. ¿Cuál romperás?"
			if history.get("mercader")=="comprar":line="Reconoces la voz del acomodador entre las vértebras.\n\n—Trece —susurra. La vasija del centro responde con un aplauso."
			whisper="La inscripción cambia bajo tu dedo. «El público sigue dentro»."
			options=[
				option("romper","Romper el cuenco del centro","De los fragmentos sale un millar de manos aplaudiendo. Una de ellas se queda entre las tuyas.",-5,0,0,"bronce"),
				option("agua","Beber del cuenco frío","Sabe a lluvia. Por un momento, el dolor pertenece a otra persona.",9,-11),
				option("enterrar","Enterrar los tres","La tierra amortigua el aplauso hasta que parece un corazón.")]
			if low:options.append(option("silencio","Pedir silencio en la lengua de la Obra","Por primera vez en años, el oráculo cierra la boca.",0,18,-8))
		"teatro":
			title="La última butaca de Hali"
			line="Una máscara de cera espera en la butaca trece. Al inclinarte, oyes una voz pequeña.\n\n—Si nadie dice mi nombre, me toca salir a escena otra vez."
			match history.get("pozo",""):
				"prestar":line="En el programa figura tu nombre. Una niña con tu voz se asoma entre las cortinas.\n\n—Dijiste que al alba vendrías por él."
				"ines":line="La cinta de tu muñeca se tensa hacia la butaca trece.\n\n—Inés —dices. Por primera vez, la niña se vuelve."
			if history.get("oraculo")=="romper":line+="\nEl aplauso vuelve a nacer entre tus manos."
			whisper="Al dorso del programa aparece la última indicación. «La suplente puede abandonar la sala»."
			options=[
				option("ocupar","Ocupar su lugar","La niña cruza el patio de butacas. Aguantas el peso de todas las miradas hasta que oyes cerrarse la puerta.",-6,20),
				option("fuego","Quemar el programa","Las letras se enroscan como pelo al fuego. La máscara cae vacía.",12,-14),
				option("irse","Salir antes del saludo","—Hasta mañana, Clea.\nLa función empieza de nuevo.")]
			if low or history.get("pozo")=="ines":
				options.append(option("libre","Llamar a Inés por su nombre","—Presente.\nLa puerta se abre. Esta vez oyes dos pares de pasos sobre la grava.",6,6))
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
	if book.key in ["bronce","aula"]:return "LA ESCUCHA   ·   LOS NIÑOS DE GIRAMECIA"
	if river:return "LA ESCUCHA   ·   LA OTRA ORILLA"
	return "LAS CASAS DEL BRONCE" if book.key in ["grajo","campana"] else "EL NOMBRE PRESTADO"

func show_chapter(key:String,animate:bool):
	layer=85
	motion=animate
	book=chapter(key)
	river=key in ["barca","velo","bronce","aula"]
	accent={"bronce":Color("ffce81"),"aula":Color("99dade"),"barca":Color("a4cde4"),"velo":Color("f1c485"),"grajo":Color("ecc288"),"campana":Color("faaf88"),"pozo":Color("98d5e6"),"mercader":Color("ffca79"),"oraculo":Color("e9d9b8"),"teatro":Color("d5abfb")}[key]
	var shade:=ColorRect.new()
	shade.color=Color("05040ae9")
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel:=PanelContainer.new()
	shade.add_child(panel)
	Journal.frame(panel,38)
	panel.custom_minimum_size=Vector2(1390,814)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal=Control.GROW_DIRECTION_BOTH
	panel.grow_vertical=Control.GROW_DIRECTION_BOTH
	var row:=HBoxContainer.new()
	panel.add_child(row)
	row.add_theme_constant_override("separation",48)
	picture=TextureRect.new()
	if key in ["bronce","aula"]:
		var page:=AtlasTexture.new()
		page.atlas=preload("res://art/events/giramecia49.png")
		var half:=page.atlas.get_width()/2
		page.region=Rect2(half if key=="aula" else 0,0,half,page.atlas.get_height())
		page.filter_clip=true
		picture.texture=page
	else:picture.texture=ART[key]
	if river:
		Shore.sound(self,"aliento" if key=="velo" else "niebla",-15.)
		if motion:
			var fog:=ShaderMaterial.new()
			fog.shader=preload("res://scripts/map/bruma_rio.gdshader")
			fog.set_shader_parameter("veil",key=="velo")
			picture.material=fog
		elif key in ["barca","velo"]:
			Shore.sound(self,"toque",-9.)
			bell_at=-1.
	picture.custom_minimum_size=Vector2(486,729)
	picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.clip_contents=true
	row.add_child(picture)
	pen=Control.new()
	pen.mouse_filter=Control.MOUSE_FILTER_IGNORE
	picture.add_child(pen)
	pen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pen.draw.connect(_paint)
	stack=VBoxContainer.new()
	stack.theme=RitualDesign.get_theme()
	stack.alignment=BoxContainer.ALIGNMENT_CENTER
	stack.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation",16)
	row.add_child(stack)
	stack.add_child(RitualDesign.label(_cycle()+"     ✦     %d VIDA    ·    %d CORDURA    ·    %d ORO"%[RunState.player_current_health,RunState.player_current_sanity,Green.gold()],18,accent))
	stack.add_child(RitualDesign.label(book.title,44,Color("ffdfac"),true))
	response=RitualDesign.label(book.line,24)
	response.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(response)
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
		Journal.choice(b,o.text,cost(o)+("   ·   Insuficiente" if b.disabled else ""))
		b.custom_minimum_size.y=78
		actions.add_child(b)
		b.pressed.connect(_choose.bind(o))
		if not b.disabled and first==null:first=b
	skip=Button.new()
	skip.text="Volver al mapa"
	Journal.link(skip)
	skip.custom_minimum_size.y=44
	stack.add_child(skip)
	skip.pressed.connect(_back)
	var buttons:Array=actions.get_children().filter(func(n):return n is Button and not n.disabled)
	buttons.append(skip)
	for i in buttons.size():
		var button:Button=buttons[i]
		button.focus_neighbor_top=button.get_path_to(buttons[i-1])
		button.focus_neighbor_bottom=button.get_path_to(buttons[(i+1)%buttons.size()])
		button.focus_previous=button.focus_neighbor_top
		button.focus_next=button.focus_neighbor_bottom
		button.focus_neighbor_left=NodePath(".")
		button.focus_neighbor_right=NodePath(".")
	first.grab_focus()
	if motion:
		panel.modulate.a=0
		panel.create_tween().tween_property(panel,"modulate:a",1.,.2)
		response.visible_ratio=0
		ink_tween=response.create_tween()
		ink_tween.tween_property(response,"visible_ratio",1.,.6)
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
	stack.get_child(0).text=_cycle()+"     ✦     %d VIDA    ·    %d CORDURA    ·    %d ORO"%[RunState.player_current_health,RunState.player_current_sanity,Green.gold()]
	if ink_tween:ink_tween.kill()
	response.text=o.reply
	response.visible_ratio=1.
	var result:=RitualDesign.label(o.text+"    ·    "+receipt,20,accent)
	result.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(result)
	stack.move_child(result,skip.get_index())
	skip.text="Continuar"
	skip.focus_neighbor_top=NodePath(".")
	skip.focus_neighbor_bottom=NodePath(".")
	skip.focus_next=NodePath(".")
	skip.focus_previous=NodePath(".")
	skip.grab_focus()
	if river:
		bell_at=-1.
		beat=clock
		Shore.sound(self,{"guardar":"aliento","cortar":"niebla","llamar":"eco","bordar":"toque"}[o.id],-9.)
	else:AudioManager.cue_162("papel")
	if motion:
		response.modulate.a=.15
		response.create_tween().tween_property(response,"modulate:a",1.,.32)
	await get_tree().process_frame
	locked=false
	await finished

func _process(dt):
	clock+=dt
	if river:
		if motion:picture.material.set_shader_parameter("clock",clock)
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
	var center:=size*Vector2(.5,.62)
	if book.key=="campana":
		for k in [Vector2(.427,.36),Vector2(.448,.399),Vector2(.461,.398),Vector2(.517,.414),Vector2(.382,.38)]:
			var pulse:=pow(.5+.5*sin(t*2.4+k.x*44),3.)
			for n in 5:
				pen.draw_circle(k*size,2.+n*2.,Color(accent,.12*pulse))
		return
	if book.key=="grajo":
		var glint:=pow(.5+.5*cos(t*1.7),6.)
		Astro.star(pen,size*Vector2(.485,.705),10.,Color(accent,glint*.72))
		for j in 17:
			var p:=Vector2(fposmod(j*.337+t*.028,1.),.18+.75*fposmod(j*.731,1.)+.04*sin(t+j))
			pen.draw_line(p*size,p*size+Vector2(5,2*sin(t+j)),Color(accent,.37),1.4,true)
		return
	if book.key=="pozo":
		for j in 3:
			var f:=fposmod(t*.32+j/3.,1.)
			pen.draw_set_transform(size*Vector2(.245,.663),-.08,Vector2(1,.62))
			pen.draw_arc(Vector2.ZERO,3+54*f,0,TAU,72,Color(accent,.35*sin(f*PI)),2,true)
		pen.draw_set_transform(Vector2.ZERO)
	for j in 40:
		var f:=fposmod(t*(.055+.006*(j%6))+j*.618,1.)
		var pos:=Vector2(size.x*(.5+.46*sin(j*7.34)+.035*sin(t+j)),size.y*(1.-f))
		match book.key:
			"mercader":pos.x+=38*sin(t+f*6+j)
			"oraculo":pos=center+Vector2.from_angle(j*2.4+t*.22)*Vector2(173,238)*(.7+.25*sin(t+j))
			"teatro":pos.y=size.y*f
		Astro.star(pen,pos,(4. if j%6==0 else 1.8),Color(accent,(.86 if resolved else .53)*sin(f*PI)))
