extends Control
## Emblemas del relicario. Coordenadas locales de -16 a 16.
const TINTAS={"vida":Color("fd7065"),"cordura":Color("cb96ff"),"oro":Color("f5c269"),"escudo":Color("94dfff"),"energia":Color("ffe59c")}
var tipo:=""
var reloj:=0.
var intervalo:=0.
var anterior:=-1
var golpe:=0.
var ultimo_bloqueo:=0

static func montar(padre:Control,clave:String,lado:=0.0):
	var icono=new()
	icono.tipo=clave
	icono.mouse_filter=MOUSE_FILTER_IGNORE
	padre.add_child(icono)
	if lado>0:
		icono.custom_minimum_size=Vector2.ONE*lado
		icono.size_flags_vertical=SIZE_SHRINK_CENTER
	else:
		icono.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	return icono

static func fila(padre:Control,claves:Array):
	var fila_ui=HBoxContainer.new()
	fila_ui.mouse_filter=MOUSE_FILTER_IGNORE
	fila_ui.add_theme_constant_override("separation",2)
	padre.add_child(fila_ui)
	for clave in claves:
		var glifo=montar(fila_ui,clave,32.)
		var cifra=RitualDesign.label("",18,Color("fff0d3"))
		cifra.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		cifra.mouse_filter=MOUSE_FILTER_IGNORE
		fila_ui.add_child(cifra)
		glifo.lectura=cifra
		glifo.leer()
		if clave!=claves.back():
			fila_ui.add_child(RitualDesign.label("   ·   ",15,Color("997349")))
	return fila_ui

var lectura:Label
func leer():
	var valor:int
	var techo:=""
	match tipo:
		"vida":
			valor=RunState.player_current_health
			techo="/"+str(RunState.player_max_health)
		"cordura":
			valor=RunState.player_current_sanity
			techo="/"+str(RunState.player_max_sanity)
		"oro":valor=preload("res://scripts/map/verde.gd").gold()
	if anterior!=valor or lectura.text!=str(valor)+techo:
		if anterior>=0:golpe=1.
		anterior=valor
		lectura.text=str(valor)+techo
		lectura.accessibility_name=tipo.capitalize()+" "+lectura.text

func _process(dt:float):
	if not is_visible_in_tree():return
	reloj+=dt
	intervalo+=dt
	if intervalo<.032:return
	golpe=maxf(0.,golpe-intervalo*2.5)
	intervalo=0.
	if lectura:leer()
	queue_redraw()

func _draw():
	if tipo=="barra":
		var ui=get_parent().get_parent()
		var hp:int=ui.current_health
		var ratio:=float(hp)/maxi(1,ui.max_health)
		if anterior!=-1 and (anterior!=hp or ultimo_bloqueo!=ui.current_block):golpe=1.
		anterior=hp
		ultimo_bloqueo=ui.current_block
		var rect:=Rect2(Vector2.ZERO,size)
		rect.size.x*=ratio
		caudal(self,rect,reloj,Color("ff836c"),golpe)
		if ui.current_block>0:
			caudal(self,Rect2(Vector2.ZERO,ui.block_bar.size),reloj,Color("95e9ff"),golpe)
		return
	pintar(self,size*.5,minf(size.x,size.y),tipo,reloj,golpe)

static func caudal(n:CanvasItem,rect:Rect2,t:float,tinta:Color,impacto:=0.):
	var w:=rect.size.x
	var h:=rect.size.y
	if w<2. or h<2.:return
	if not MapRitualDesign.motion_enabled:t=0.
	var a:=rect.position
	for j in 4:
		n.draw_rect(Rect2(a+Vector2(0,h*j*.25),Vector2(w,h*.25)),Color(tinta,.19-.045*j+.25*impacto) if j<2 else Color("110812",.12*(j-1)))
	n.draw_line(a+Vector2(0,1),a+Vector2(w,1),Color(tinta,.55),1.)
	for i in 10:
		var u:=fposmod(t*.19+i*.618,1.)
		var p:=a+Vector2(w*u,h*(.48+.34*sin(t*2.8+i*3.3)))
		n.draw_line(p,p+Vector2(minf(w*(1.-u),2.+i%6),0),Color(tinta,.56*sin(PI*u)),1.,true)
	n.draw_line(a+Vector2(w-1,0),rect.end-Vector2(1,0),Color(tinta,.68+.24*sin(4.*t)),1.7,true)

static func trazo(n:CanvasItem,xy:Array,c:String,ancho:=0.):
	var puntos:=PackedVector2Array()
	for j in range(0,xy.size(),2):puntos.append(Vector2(xy[j],xy[j+1]))
	if ancho>0:n.draw_polyline(puntos,Color(c),ancho,true)
	else:n.draw_colored_polygon(puntos,Color(c))

static func chispa(n:CanvasItem,p:Vector2,k:float):
	if k<=.01:return
	n.draw_circle(p,5*k,Color("e6c8991a"))
	n.draw_line(p-Vector2(0,5*k),p+Vector2(0,5*k),Color("ead8ab"),1.1,true)
	n.draw_line(p-Vector2(3*k,0),p+Vector2(3*k,0),Color("f2dfc3"),1.,true)

static func pintar(n:CanvasItem,p:Vector2,lado:float,clave:String,t:float,impacto:=0.,ratio:=1.):
	if lado<1:return
	if not MapRitualDesign.motion_enabled:
		t=0.
		impacto=0.
	var k:=lado/32.
	var latido:=fposmod(t*(1.53 if ratio<=.25 else .87),1.)
	var pulso:=exp(-pow((latido-.14)/.055,2.))+.58*exp(-pow((latido-.32)/.079,2.))
	var escala:=1.+impacto*.13
	if clave=="vida":escala+=pulso*.13 if ratio>0 else 0.
	n.draw_set_transform(p,0.,Vector2.ONE*k*escala)
	var tinta:Color=TINTAS[clave]
	for i in 3:n.draw_circle(Vector2.ZERO,17-i*3,Color(tinta,.012+.032*impacto))
	match clave:
		"vida":
			# Esmalte, engaste de oro viejo y fisura central.
			var contorno=[0,-7,4,-11,9,-11,13,-8,14,-3,12,3,8,8,0,14,-9,7,-13,1,-14,-5,-12,-9,-8,-11,-4,-10,0,-7]
			trazo(n,contorno,"1c090f",4.)
			trazo(n,contorno,"782033")
			trazo(n,[-12,-4,-8,-9,-4,-9,1,-5,7,-10,11,-7,9,0,1,10,-7,4],"b33440")
			trazo(n,[-12,-4,-8,-9,-4,-9,-1,-6,-6,-5,-10,1],"d56857")
			trazo(n,[0,13,6,4,12,-4,11,3,6,8],"610e22")
			trazo(n,contorno,"c39867",1.15)
			trazo(n,[-6,-6,-9,-3],"f2cb9b",1.9)
			trazo(n,[5,-8,8,-9,10,-7],"e39775",1.25)
			trazo(n,[0,-6,2,-1,-1,2,1,8],"6e1428",1.8)
			trazo(n,[0,-7,3,-1,0,2,1,5],"c89464",.95)
			trazo(n,[-4,-12,-2,-14,0,-11,3,-15,4,-12,0,-7],"be965d")
			chispa(n,Vector2(-8,-6),pulso*.7)
		"cordura":
			# Tres mechas independientes con la base fija.
			for capa in 4:
				var puntos:=PackedVector2Array()
				var altura:float=[28.,21.,18.,12.][capa]
				for j in 34:
					var u:=float(j if j<=16 else 33-j)/16.
					var x:=sin(t*5.-u*6.+capa)*u*(4.+capa*.3)+sin(t*2.3+u*8.)*u*2.
					x+=[0.,-4.,3.,0.][capa]*(.8+u*.4)
					var radio:float=sqrt(u)*(1.-u)*[22.,14.,16.,11.][capa]
					puntos.append(Vector2(x+radio*(-1 if j<=16 else 1),13.-u*(altura+1.6*sin(t*6.+capa))))
				puntos.remove_at(17)
				puntos.remove_at(32)
				n.draw_colored_polygon(puntos,Color(["633997","915abf","b981da","e2bddf"][capa]))
			for j in 3:
				var u:=fposmod(.67*t+j*.33,1.)
				n.draw_circle(Vector2(8*cos(j*3.+u),4-18*u),1.3*sin(PI*u),Color("c1a2d9"))
		"oro":
			for j in 3:
				var q:Vector2=[Vector2(-6,-3),Vector2(6,-5),Vector2(1,5)][j]
				n.draw_circle(q,9.4,Color("26140c"),true,-1,true)
				n.draw_circle(q,8.2,Color("885323"),true,-1,true)
				n.draw_arc(q,7.9,0,TAU,24,Color("d0a05d"),1.4,true)
				n.draw_arc(q,5.9,-2.8,1.6,20,Color("573212"),1.1,true)
				n.draw_arc(q,6.5,2.9,4.9,16,Color("e8c58a"),1.3,true)
				for s in [-1,1]:
					n.draw_line(q+Vector2(-3,0),q+Vector2(0,4*s),Color("d5a055"),1.4,true)
					n.draw_line(q+Vector2(0,4*s),q+Vector2(3,0),Color("dbaf68"),1.4,true)
				var v:=fposmod(t-.26*j,3.8)
				if v<.54:chispa(n,q+Vector2.from_angle(-2.9+v*4.8)*7.,.81*sin(PI*v/.54))
		"energia":
			var filo=[2,-14,12,-14,3,-3,10,-3,-7,15,-3,2,-10,2,2,-14]
			trazo(n,filo,"372114",3.)
			trazo(n,filo,"c58536")
			trazo(n,[3,-13,9,-13,-1,-1,6,-1,-5,11,-1,0,-7,0],"e7cf93")
			trazo(n,filo,"caaa63",1.)
			chispa(n,Vector2(2,-4),pow(maxf(0.,sin(t*3.)),10.))
		"escudo":
			var borde=[0,-14,6,-11,13,-10,12,1,9,7,0,15,-9,7,-12,1,-13,-10,-6,-11,0,-14]
			trazo(n,borde,"0a1325",4.)
			trazo(n,borde,"1c4669")
			trazo(n,[0,-12,10,-8,8,3,0,12],"346683")
			trazo(n,borde,"98becf",1.8)
			trazo(n,[-9,-6,0,-10,9,-6,7,3,0,10,-7,3,-9,-6],"6799ac",1.)
			trazo(n,[0,-11,2,-3,8,-2,2,0,0,11,-2,0,-8,-2,-2,-3],"bedbe1")
			chispa(n,Vector2(-7,-9),maxf(impacto,pow(maxf(0.,cos(t*2.2)),16.)))
	n.draw_set_transform(Vector2.ZERO)

## Conserva los importes ya calculados por la sala, incluidos topes e insuficiencia.
static func detalle(padre:Control,texto:String,px:int,color:Color,emblema:=""):
	var linea:=HFlowContainer.new()
	linea.mouse_filter=MOUSE_FILTER_IGNORE
	linea.add_theme_constant_override("h_separation",9)
	padre.add_child(linea)
	var primero:=true
	for trozo in texto.split("·",false):
		var parte:=trozo.strip_edges()
		if parte.is_empty():continue
		var grupo:=HBoxContainer.new()
		grupo.mouse_filter=MOUSE_FILTER_IGNORE
		linea.add_child(grupo)
		if not primero:grupo.add_child(RitualDesign.label("·  ",px,color))
		primero=false
		for recurso in ["vida","cordura","oro","energía","escudo"]:
			if recurso!=emblema and recurso in parte.to_lower().split(" ") and not parte.begins_with("Añade"):
				montar(grupo,"energia" if recurso=="energía" else recurso,px+4)
				break
		grupo.add_child(RitualDesign.label(parte,px,color))
	return linea

static func prefijo(etiqueta:Label,clave:String,lado:int):
	var fondo:=StyleBoxEmpty.new()
	fondo.content_margin_left=lado+5
	etiqueta.add_theme_stylebox_override("normal",fondo)
	etiqueta.custom_minimum_size.y=maxf(etiqueta.custom_minimum_size.y,lado)
	var icono=montar(etiqueta,clave,lado)
	icono.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	icono.offset_top=-lado*.5
	icono.offset_bottom=lado*.5
	return icono
