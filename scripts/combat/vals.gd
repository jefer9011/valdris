extends RefCounted
## Bailarín del Velo. El gesto parte de la punta que sostiene el peso.
## El arco de las armas conserva la lámina original de cada fase.
const Rastro=preload("res://scripts/combat/rastros.gd")
const CELDA:=Vector2(792,576)
const NX:=33
const NY:=24
var malla:=ArrayMesh.new()
var indices:=PackedInt32Array()
var xy:=PackedVector2Array()
var uv:=PackedVector2Array()

func _init():
	xy.resize((NX+1)*(NY+1))
	uv.resize(xy.size())
	for y in range(1,NY+1):
		for x in range(1,NX+1):
			var i:=y*(NX+1)+x
			indices.append_array(PackedInt32Array([i-NX-2,i-NX-1,i,i-NX-2,i,i-1]))

static func _frase(t:float,a:float,b:float,c:float)->float:
	return smoothstep(a,b,t)*(1.-smoothstep(b,c,t))

func posar(t:float,coda:bool):
	# Reverencia, invitación del brazo libre y media vuelta del busto.
	# Al entrar en Coda se acorta el compás y las dos hojas suben juntas.
	var ciclo:=5.9 if coda else 8.85
	var u:=fposmod(t,ciclo)/ciclo
	var pulso:=u*TAU*(3. if coda else 4.)
	var saludo:=_frase(u,0.,.094,.235)
	var abrir:=_frase(u,.19,.324,.482)
	var vuelta:=_frase(u,.52,.716,.948)
	var vaiven:=sin(pulso)*.026-.126*saludo+.087*vuelta
	var giro:=vaiven*(-.82 if coda else 1.)
	var eje:=Vector2(428 if coda else 441,317)
	var alzar:=Vector2(9.*sin(pulso),18.*saludo-12.*abrir-6.*(1.-cos(pulso)))
	var brazo:=.16*abrir-.107*vuelta
	var torso:=Transform2D(giro,eje+alzar-eje.rotated(giro))
	var mano:=Vector2(388,263)
	var muneca:=Transform2D(brazo,mano-mano.rotated(brazo))
	for i in xy.size():
		var p:=Vector2(i%(NX+1),i/(NX+1))*24.
		var l:=p.x-eje.x
		var q:=torso*p
		var alto:=1.-smoothstep(299.,511.,p.y)
		var filo:=1.-smoothstep(-90.,-23.,l)
		if not coda:
			q=q.lerp(torso*(muneca*p),filo)
			alto=maxf(alto,filo*(1.-smoothstep(357.,509.,p.y))*(1.-smoothstep(96.,251.,absf(l))))
		else:
			q.y-=abrir*14.*(1.-smoothstep(237.,322.,p.y))
		var d:=(q-p)*alto
		# La seda cambia de dirección después del hombro. Evitar arrastrar
		# el círculo rojo de la Coda y la punta clavada en el pavimento.
		var borde:=absf(l) if coda else maxf(l,0.)
		var tela:=smoothstep(46.,178.,borde)*_frase(p.y,136.,251. if not coda else 314.,389.)
		var onda:=sin(pulso*2.-borde*.026+p.y*.009)
		d.y+=tela*(16.*onda-13.*saludo+10.*vuelta)
		d.x+=tela*signf(l)*(11.*sin(pulso-1.2)+8.*abrir)
		if coda:
			# Ambas hojas, las empuñaduras y la máscara viajan en bloque.
			var seda:=smoothstep(312.,373.,p.y)
			var rigido:=torso*p-p
			d=rigido.lerp(d,seda)
		xy[i]=p+d

func pintar(n:Node2D,atlas:Texture2D,f:int,pos:Vector2,escala:float,t:float,coda:bool):
	posar(t,coda)
	var origen:=Vector2(f%4,f%20/4)*CELDA
	for i in uv.size():
		var local:=Vector2(i%(NX+1),i/(NX+1))*24.
		uv[i]=(origen+local.clamp(Vector2.ONE,CELDA-Vector2.ONE))/atlas.get_size()
	var datos:=[]
	datos.resize(Mesh.ARRAY_MAX)
	datos[Mesh.ARRAY_VERTEX]=xy
	datos[Mesh.ARRAY_TEX_UV]=uv
	datos[Mesh.ARRAY_INDEX]=indices
	malla.clear_surfaces()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,datos)
	n.draw_mesh(malla,atlas,Transform2D(0.,Vector2.ONE*escala,0.,pos))

# Interpolar sólo los desplazamientos. La descarga de Llanto y el cruce
# de las hojas conservan la posición exacta del dibujo en el impacto.
static func paso(hojas:Array,f:int)->float:
	return Rastro.center(hojas[f/20],f)

static func ataque(hojas:Array,clip:String,datos:Array,t:float,ancho:float)->Vector2:
	var n:int=datos[0]
	var cursor:=clampf(t*n,0.,n-1.)
	var f:=floori(cursor)
	var golpe:float=datos[4]/float(datos[1])
	var trazo:=1.-smoothstep(0.,.12,absf(t-golpe))
	var a:=paso(hojas,maxi(f-1,0))
	var b:=paso(hojas,f)
	var c:=paso(hojas,mini(f+1,n-1))
	var d:=paso(hojas,mini(f+2,n-1))
	var x:=lerpf((a+2.*b+c)*.25,(b+2.*c+d)*.25,cursor-f)-b
	var inicio:=_frase(t,0.,.18,golpe)
	var fin:=_frase(t,golpe,.853,1.)
	var y:=0.
	if clip.begins_with("giro"):
		y=-21.*inicio-28.*fin
	elif clip.begins_with("filo"):
		y=-9.*inicio-16.*fin
	else:
		# El rayo se dibuja lejos del rostro. Su centro no indica traslación.
		x=0.
		y=-28.*_frase(t,.09,.39,golpe)-8.*fin
	var correccion:=clampf(x*ancho,-44.,44.)*(1.-trazo)*smoothstep(0.,.12,t)*(1.-smoothstep(.86,1.,t))
	return Vector2(correccion,y)
