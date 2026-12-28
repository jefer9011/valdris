extends RefCounted
## Los cuatro tiempos son respiración, gesto, contacto y residuo.
## No se consume la semilla de la partida al dibujar.
const ORO=Color("ffcd76")
const MARFIL=Color("fff5d6")
const TINTA=Color("0b0613")
const PAL=[Color("ffdf89"),Color("fc6942"),Color("c4adff"),Color("a7dcff"),Color("daa661"),Color("eacbff"),Color("fff2d8")]
var inicio:Vector2
var destino:Vector2
var cara:=-1
var tiempo:float
var halo=GradientTexture2D.new()

func _init():
	var g=Gradient.new()
	g.offsets=PackedFloat32Array([0.,.14,.48,1.])
	g.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.63),Color(1,1,1,.16),Color(1,1,1,0)])
	halo.gradient=g
	halo.width=128
	halo.height=128
	halo.fill=GradientTexture2D.FILL_RADIAL
	halo.fill_from=Vector2(.5,.5)
	halo.fill_to=Vector2(1.,.5)

var gas:ColorRect

func instalar(parent):
	gas=ColorRect.new()
	gas.size=Vector2(1920,768)
	gas.mouse_filter=Control.MOUSE_FILTER_IGNORE
	gas.visible=false
	gas.material=ShaderMaterial.new()
	gas.material.shader=preload("res://congregacion/ceniza.gdshader")
	parent.add_child(gas)

func avanzar(k):
	var t=k.t-tiempo
	gas.visible=cara in [1,2,5,6] and t>.31 and t<1.61
	if not gas.visible:return
	if t<.42:inicio=boca(k,cara)
	gas.material.set_shader_parameter("edad",t)
	gas.material.set_shader_parameter("origen",inicio)

func lanzar(k,cmd):
	cara=cmd.face
	ecos.assign(k.r.memorias[cara])
	inicio=boca(k,cara)
	destino=k.c.player_visual.clea.to_global(k.c.player_visual.clea.follow)-Vector2(0,231 if cara in [2,3,5] else 158)
	tiempo=k.t
	gas.material.set_shader_parameter("fin",destino)
	gas.material.set_shader_parameter("rostro",cara)
	var color=PAL[cara] if cara!=1 else Color("e7290c")
	gas.material.set_shader_parameter("tinte",Vector3(color.r,color.g,color.b))

func humo(f,p,r,col,a):
	if r>.1 and a>.001:
		f.draw_texture_rect(halo,Rect2(p-Vector2.ONE*r,Vector2.ONE*2.*r),false,Color(col,a))

func esquirla(f,p,v,w,col,a):
	if a<=.002 or w<.04 or v.length_squared()<.3:return
	var b=v.orthogonal().normalized()*w
	f.draw_colored_polygon([p+v,p+b,p-v*.58,p-b],Color(col,a))

func estrella(f,p,r,col,a):
	humo(f,p,r*2.,col,a*.63)
	esquirla(f,p,Vector2(0,r),r*.103,MARFIL,a)
	esquirla(f,p,Vector2(r*.82,0),r*.092,col,a)

func pintar(k):
	var t=k.t-tiempo
	if cara<0 or t>1.89:return
	var f=k.fx
	var c=PAL[cara]
	if t<.42:inicio=boca(k,cara)
	apariciones(f,t,k.BOCAS)
	var carga=sin(PI*clampf(t/.72,0.,1.))
	if carga>.001:
		aliento(f,smoothstep(.02,.45,t),c,carga)
		for i in 13:
			var u=fposmod(t*1.82+i*.618,1.)
			var v=Vector2.from_angle(2.4*i+u)
			var p=inicio+v*(4.+52.*(1.-u))
			esquirla(f,p,v.rotated(-.68)*(4+i%10),1.38,c,carga*sin(PI*u))
	if cara==0:
		relicario(f,k.center(k.c.enemy),t)
		return
	var impacto=1.04 if cara in [2,3,5] else .99
	for z in (2 if cara==6 else 1):
		var age=t-z*.15
		var u=clampf((age-.34)/(impacto-.34),0.,1.)
		var dt=age-impacto
		if u<=0. or dt>.71:continue
		if cara==3:lluvia(f,u,dt)
		elif cara==4:sepultura(f,u,dt)
		else:
			estela(f,u,dt,z)
			if cara==5:alarido(f,u,dt)
		if dt>=0.:fractura(f,dt,z)

func relicario(f,centro,t):
	var a=smoothstep(.15,.8,t)*(1.-smoothstep(.93,1.72,t))
	if a<.01:return
	for i in 62:
		var b=i*2.4+t*(.28+i%3*.11)
		var e=Vector2.from_angle(b)
		var p=centro+e*(238.+(1.-a)*91.*sin(i*17.)+7.*sin(6.*b))
		var d=e.orthogonal()
		esquirla(f,p,d*(10+i%18),2.+i%9,TINTA,a)
		esquirla(f,p-e*3.,d*(10+i%16),1.+i%6,MARFIL if i%3 else ORO,a)
		if i%5==0:estrella(f,p,17.,ORO,a)

func trayectoria(u,j,z):
	var p=inicio.lerp(destino,u)
	var curva=sin(PI*u)
	match cara:
		1:p.y+=curva*(-173.+14.+j*26.*sin(10.*u)+23.*sin(5.*u))
		2:p.y+=curva*(sin(u*10.+j*1.8)*76.-57.+14.*sin(23.*u+j))
		5:p.y+=curva*(-61.+j*5.)
		6:p.y+=curva*((-132. if z==0 else 128.)+j*4.)
	return p

func estela(f,u,dt,z):
	var c=PAL[cara]
	var a=smoothstep(0.,.105,u)*(1.-smoothstep(.0,.19,dt))
	if a<.01:return
	var n=[0,2,4,0,0,1,1][cara]
	var tam=[0.,13.,4.,0.,0.,6.,8.][cara]
	for j in n:
		var desde=maxf(0.,u-(.84 if cara==2 else .54)*a)
		var camino=PackedVector2Array()
		for h in 39:
			var x=h/38.
			var p=trayectoria(lerpf(desde,u,x),j,z)
			camino.append(p)
			if h%3==0:
				humo(f,p,(tam*2.+21.)*x,TINTA,.67*a)
				humo(f,p,(tam+14.)*x,c,.32*x*a)
		for h in range(1,39):
			var x=h/38.
			var v=camino[h]-camino[h-1]
			var w=a*x*tam*(1.+.35*sin(h*.62+j))*(1. if j==0 else .47)
			if w<.075:continue
			f.draw_line(camino[h-1],camino[h],Color(TINTA,a),w*1.6,true)
			f.draw_line(camino[h-1],camino[h],Color(c,a),w*.74,true)
			if h%2==0:
				var fleco=Vector2(sin(7.*h+j),cos(31.*h+j))*x*(20.+28.*sin(j+3.*h))
				esquirla(f,camino[h]+fleco,v*.8,1.9*x,ORO if h%4 else c,a*x)
		if cara!=5:
			f.draw_polyline(camino,Color(MARFIL,.58*a),1.4,true)
	for i in 91:
		var h=fposmod(.618*i+u*.37,1.)
		var x=u-.58*h
		if x<0.:continue
		var centro=trayectoria(x,0,z)
		var v=(trayectoria(x+.015,0,z)-centro).normalized()
		var q=centro+v.orthogonal()*(16.+84.*h)*sin(i*17.+u*5.)+Vector2(0,-48.*h*h)
		var alfa=sin(h*PI)*a
		if i%9==0:estrella(f,q,8.+i%11,ORO,alfa)
		else:esquirla(f,q,v*(2+i%12),1.7,ORO if i%2 else c,alfa)
	estrella(f,trayectoria(u,0,z),38.*a,c,a)

func lluvia(f,u,dt):
	# El llanto asciende hasta la bóveda y cae sobre Clea.
	var c=PAL[cara]
	var a=1.-smoothstep(.01,.36,dt)
	for i in 32:
		var h=i/32.
		var t=clampf((u+dt*.38-.28*h)/(.99-.15*h),0.,1.)
		if t<=0.:continue
		var gota:float=a*smoothstep(0.,.082,t)
		var p=inicio.lerp(destino,minf(1.,t*1.6))
		p.y=lerpf(lerpf(inicio.y,103.,smoothstep(.0,.42,t)),destino.y,smoothstep(.57,1.,t))
		p.x+=sin(11.*i)*95.*t
		p.y+=37.*sin(7.*i)*t
		var v=Vector2.DOWN.rotated(1.4*(1.-smoothstep(.44,.72,t)))
		humo(f,p,27.,c,gota*.46)
		esquirla(f,p,v*(16.+i%25),2.5,c,gota)
		f.draw_circle(p+v*5.,2.4,Color(MARFIL,gota))

func sepultura(f,u,dt):
	var a=1.-smoothstep(.03,.43,dt)
	var pie=destino+Vector2(0,147)
	for i in 54:
		var x=i/53.
		var b=smoothstep(x-.1,x+.24,u)
		var p=inicio.lerp(pie,x)
		p.y=lerpf(inicio.y,pie.y,1.-pow(1.-x,4))+sin(i*2.4)*11.
		humo(f,p,72.*b,TINTA,a*.82)
		esquirla(f,p,Vector2.UP.rotated(.4*sin(i))*(7+i%29)*b,1.7,ORO,a*b)
	var alza=smoothstep(.56,1.,u)*a
	if alza<.01:return
	for signo in [-1.,1.]:
		for i in 22:
			var h=i/21.
			var p=pie+Vector2(signo*(134.-117.*pow(h,3))*alza,-312.*h*alza)
			humo(f,p,83.,TINTA,a)
			esquirla(f,p,Vector2(-signo*h*h,-1.)*(18+i%6),5.,TINTA,alza)
			estrella(f,p,4.+i%7,ORO,alza)

func alarido(f,u,dt):
	for j in 4:
		var x=u-j*.119+dt*1.4
		if x<0. or x>1.:continue
		var p=trayectoria(x,0,0)
		for i in 37:
			var b=(i-18)/18.
			var q=p+Vector2(b*b*94.,b*151.)*(.55+.55*x)
			humo(f,q,25.,PAL[5],.23*sin(x*PI))
			esquirla(f,q,Vector2(-1.,b)*12.,1.6,MARFIL,(1.-b*b)*sin(x*PI))

func fractura(f,dt,z):
	var c=PAL[cara]
	var u=clampf(dt/.68,0.,1.)
	var a=1.-u
	var mental=cara in [2,3,5]
	var centro=destino
	humo(f,centro,138.,c,.68*a*a)
	if cara==6 or cara==1:
		var v=Vector2(-.77 if z==0 else .77,.87)
		esquirla(f,centro,v*192.*a,13.*a,TINTA,a)
		esquirla(f,centro,v*196.*a,7.*a,c,a)
		esquirla(f,centro,v*159.*a,2.*a,MARFIL,a)
	for i in 62:
		var e=Vector2.from_angle(i*2.4)
		var p=centro+e*(16.+(34.+abs(sin(i*11.))*121.)*(1.-pow(a,3.)))
		var g=-124. if mental else 121.
		p.y+=g*u*u
		var s=c if i%4 else ORO
		if i%7==0:estrella(f,p,14.*a,s,a)
		else:esquirla(f,p,(e*(15.+i%18)*a+Vector2(0,g*u*.1))*a,1.+i%4,s if i%3 else TINTA,a)

# Curvas en el plano de la ilustración. Ambos extremos permanecen anclados.
func acento(i:int,u:float)->Vector2:
	if u<=0. or u>=1.:return Vector2.ZERO
	var arco:=sin(PI*u)
	match i:
		0:return Vector2(0.,-45.*absf(sin(TAU*u)))*arco
		1:return Vector2(-77.,24.)*arco*(1.-smoothstep(.23,.66,u))
		2:return Vector2(25.*sin(5.*PI*u),18.*cos(4.*PI*u))*arco
		3:return Vector2(8.,86.)*arco
		4:return Vector2.from_angle(TAU*u)*arco*16.
		5:return Vector2(10.*sin(27.*u),-74.)*arco
		6:return Vector2(62.*cos(PI*u),-33.)*arco
	return Vector2.ZERO

func boca(k,i:int)->Vector2:
	return k.masks.to_global(k.masks.rostros[i]*Vector2(0.,(k.BOCAS[i]-100)*2.2175))

func aliento(f,u:float,c:Color,a:float):
	# Las hebras se abren como un abanico, un tajo, lágrimas o un alarido.
	var rumbo:=(destino-inicio).normalized()
	var lateral:=rumbo.orthogonal()
	var largo:float=[64.,109.,78.,62.,52.,98.,95.][cara]
	var ancho:float=[52.,13.,28.,15.,9.,46.,26.][cara]
	humo(f,inicio,39.,TINTA,.86*a)
	for j in range(-2,3):
		var previo:=inicio
		for n in range(1,15):
			var s:=n/14.
			var v:=s*u
			var giro:=sin(v*5.+j+u*4.)*sin(PI*v)
			var p:=inicio+rumbo*largo*v+lateral*ancho*(.5*j*v+.32*giro)
			p+=acento(cara,v)*.54
			if cara==3:p.y+=68.*v*v
			if cara==4:p=p.lerp(inicio,.68*v)
			var op:=a*(1.-s*.77)
			f.draw_line(previo,p,Color(TINTA,op),5.-3.*s,true)
			f.draw_line(previo,p,Color(c if j else MARFIL,op),1.45,true)
			if n==12:esquirla(f,p,(p-previo)*1.6,1.7,c,a)
			previo=p

const PORCELANA=preload("res://congregacion/caras.png")
var ecos:Array[int]=[]

func entrada(n:int)->float:
	return .125+.122*n

func apariciones(f,edad:float,bocas:Array):
	var eje:=(destino-inicio).normalized()
	var lado:=eje.orthogonal()
	for n in ecos.size():
		var u:float=(edad-entrada(n))/.98
		if u<=0. or u>=1.:continue
		var i:=ecos[n]
		var signo:=1. if n%2==0 else -1.
		var velo:=smoothstep(.0,.16,u)*(1.-smoothstep(.56,1.,u))
		var avance:=.76*u+.24*smoothstep(.0,1.,u)
		var p:=inicio.lerp(destino,avance)
		p+=lado*signo*(84.+16.*(n%3))*sin(PI*pow(u,.77))+acento(i,u)*.45
		p.y=clampf(p.y,167.,891.)
		var tono:=Color("86bcd4").lerp(PAL[i],.20)
		var giro:=signo*(.25-.46*u)+.065*sin(9.*u+i)
		var tam:=.198-.048*u
		var celda:=Vector2((i%4)*443.5,floori(i/4.)*443.5)
		humo(f,p,81.,TINTA,.83*velo)
		humo(f,p,62.,tono,.26*velo)
		for hebra in 3:
			var previo:=p-eje*18.+lado*(hebra-1.)*13.
			for paso in range(1,15):
				var v:=paso/14.
				var ondula:=sin(7.*v+u*9.+i+hebra)*v
				var q:=p-eje*(18.+v*(91.+hebra*13.))+lado*((hebra-1.)*13.*(1.-v)+ondula*15.)
				var alfa:=velo*(1.-v)
				f.draw_line(previo,q,Color(tono,.28*alfa),6.*(1.-v)+.5,true)
				f.draw_line(previo,q,Color(MARFIL,.48*alfa),1.2,true)
				previo=q
		# Tiras de niebla que se desprenden del borde de la porcelana.
		for j in 9:
			var fase:=fposmod(1.7*u+.618*j,1.)
			var q:=p-eje*(24.+71.*fase)+lado*(j-4.)*(4.+fase*4.)
			q.y+=sin(7.*fase+j)*7.
			var brillo:=velo*sin(PI*fase)
			humo(f,q,17.,tono,.26*brillo)
			if j%3==0:esquirla(f,q,eje*5.,1.1,ORO,brillo)
		f.draw_set_transform(p,giro,Vector2.ONE*tam)
		var tinta:=Color(tono*1.62,.72*velo)
		f.draw_texture_rect_region(PORCELANA,Rect2(-221,-220,442,440),Rect2(celda,Vector2(442,440)),tinta)
		f.draw_set_transform(Vector2.ZERO)
		var boca_fantasma:=p+Vector2(0.,(bocas[i]-100)*2.2175*tam).rotated(giro)
		estrella(f,boca_fantasma,7.*velo,ORO,.86*velo)
