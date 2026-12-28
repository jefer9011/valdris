extends RefCounted
## Mampostería proyectada. Se hornea una sola malla al cambiar las rutas.
var v:=PackedVector2Array()
var c:=PackedColorArray()
var indices:=PackedInt32Array()
var apagada:=false
var rng:=RandomNumberGenerator.new()
const ABAJO:=Vector2.DOWN

func cara(a:Vector2,b:Vector2,d:Vector2,e:Vector2,color:Color,pie:Variant=null):
	var k:=v.size()
	v.append_array([a,b,d,e])
	var sombra:Color=color if pie==null else pie
	if apagada:
		var ceniza:=Color(.32,.40,.46,1.)
		color*=ceniza
		sombra*=ceniza
	c.append_array([color,color,sombra,sombra])
	indices.append_array([k,k+1,k+2,k,k+2,k+3])

func banda(a:Vector2,b:Vector2,w:float,color:Color):
	var n:=(b-a).normalized().orthogonal()*w*.5
	cara(a-n,a+n,b+n,b-n,color)

func construir(rutas:Array) -> ArrayMesh:
	rng.seed=317
	for ruta in rutas:
		apagada=ruta.get("cerrada",false)
		var puntos:PackedVector2Array=ruta.points
		for i in range(0,32,4):
			var a:=puntos[i]
			var b:=puntos[i+4]
			# El intradós y las dovelas quedan por debajo de la calzada.
			if absf(a.x-b.x)>24.:
				var paso:=(b-a)/8.
				var lado:=1. if b.x>a.x else -1.
				var ancho:=minf(11.,absf(b.x-a.x)*.11)
				var arranque:=a+Vector2(0,10)
				for j in 8:
					var p:=arranque+paso*j
					var q:=p+paso
					var l:=ABAJO*(16.+38.*pow(absf((j-4.)*.25),3.))
					var r:=ABAJO*(16.+38.*pow(absf((j-3.)*.25),3.))
					cara(p,q,q+r,p+l,Color("473b31"),Color("201e1c"))
					cara(p+l,q+r,q+r+Vector2(-6*lado,4),p+l+Vector2(-6*lado,4),Color("0b0c0c"))
					banda(p+l,q+r,3.,Color("78654f")*rng.randf_range(.65,1.))
					banda(p+l,p+l-ABAJO*5,1.,Color("10100f"))
				for k in [a,b]:
					var p:Vector2=k+Vector2(0,25)
					var w:=Vector2(ancho,0)
					cara(p-w,p+w,p+w+ABAJO*139,p-w+ABAJO*139,Color("211f1b"),Color(.032,.046,.049,0.))
					cara(p-w,p-w*.57,p-w*.57+ABAJO*123,p-w+ABAJO*123,Color("675844"),Color(.05,.06,.06,0.))
					for altura in [19,24,34]:
						var o:Vector2=p+ABAJO*altura
						cara(o-1.25*w,o+1.25*w,o+1.25*w+ABAJO*3,o-1.25*w+ABAJO*3,Color("4c4032"),Color("1b1816"))
	# Todas las superficies se pintan sobre los pilares.
	for ruta in rutas:
		apagada=ruta.get("cerrada",false)
		var puntos:PackedVector2Array=ruta.points
		var ultimo:Vector2
		for i in 32:
			var a:=puntos[i]
			var b:=puntos[i+1]
			var normal:=(b-a).normalized().orthogonal()*Vector2(14,8)
			var previo:=normal if i==0 else ultimo
			ultimo=normal
			var paso:=maxi(1,roundi(a.distance_to(b)/12.))
			for h in paso:
				var p:=a.lerp(b,float(h)/paso)
				var q:=a.lerp(b,float(h+1)/paso)
				var u:=previo.lerp(normal,float(h)/paso)
				var w:=previo.lerp(normal,float(h+1)/paso)
				cara(p-u,q-w,q+w,p+u,Color("201c18"))
				var j:=-1.
				var escalon:=absf(normal.x)>14.0
				while j<.999:
					var fin:=minf(1.,j+rng.randf_range(.42,.97))
					var tono:=Color("988673")*rng.randf_range(.73,1.11)
					tono.a=1.
					cara(p+u*j,p+u*fin,p.lerp(q,.89)+w*(fin-.04),p.lerp(q,.89)+w*j,tono,tono.darkened(.25))
					j=fin
				if escalon:
					banda(p-u,p+u,2.4,Color("372e24"))
					banda(p-u-ABAJO*1.4,p+u-ABAJO*1.4,1.2,Color("cbaf83"))
				for extremo in [-1,1]:
					var lado:Vector2=p+u*extremo
					var otro:Vector2=q+w*extremo
					banda(lado,otro,5,Color("342c24"))
					banda(lado-ABAJO*1.6,otro-ABAJO*1.6,3.,Color("ae9570"))
					banda(lado-ABAJO*3,otro-ABAJO*3,1.,Color("dec29b"))
					banda(lado-ABAJO*3,lado+ABAJO,1.,Color("2b241e"))
			if i==15 and absf(normal.x)<10. and rng.randf()<.65:
				var p:=a+Vector2(0,9)
				cara(p+Vector2(-11,0),p+Vector2(11,0),p+Vector2(9,54),p+Vector2(-8,69),Color("71362c"),Color("261517"))
				banda(p+Vector2(-8,0),p+Vector2(-6,59),1,Color("ae8452"))
				for k in 4:
					banda(p+Vector2(6,0).rotated(k*PI/2.)+Vector2(0,22),p+Vector2(6,0).rotated((k+1)*PI/2.)+Vector2(0,22),1.1,Color("ac7f50"))
	var plazas:={}
	for ruta in rutas:
		apagada=ruta.get("cerrada",false)
		for pos in [ruta.points[0],ruta.points[-1]]:
			if not plazas.has(pos):
				plazas[pos]=true
				terraza(pos)
	var res:=ArrayMesh.new()
	if not v.is_empty():
		var arr:=[]
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX]=v
		arr[Mesh.ARRAY_COLOR]=c
		arr[Mesh.ARRAY_INDEX]=indices
		res.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	return res

func terraza(pos:Vector2):
	var radio:=Vector2(62,25)
	for i in 32:
		var u:=Vector2.from_angle(i*TAU/32.)*radio
		var w:=Vector2.from_angle((i+1)*TAU/32.)*radio
		var a:=pos+u
		var b:=pos+w
		if i<16:
			cara(a,b,b+ABAJO*116,a+ABAJO*116,Color("181715"),Color(.04,.05,.05,0))
			if i%3==0:
				cara(a,b,b+ABAJO*89,a+ABAJO*89,Color("43382e"),Color(.04,.05,.05,0))
			for j in 3:
				var h:=ABAJO*j*9
				var tinta:=Color("544736").darkened(rng.randf_range(.0,.41))
				cara(a+h,b+h,b+h+ABAJO*8,a+h+ABAJO*8,tinta,tinta.darkened(.42))
				banda(a+h,a+h+ABAJO*8,1.5,Color("171513"))
		cara(pos,a,b,pos,Color("574938"))
		for j in 3:
			var r:=1.-j*.235
			var cota:=Color("97836b").darkened(rng.randf_range(.02,.29))
			cara(pos+u*r,pos+w*r,pos+w*(r-.212),pos+u*(r-.212),cota,cota.darkened(.28))
			banda(pos+u*r,pos+u*(r-.23),2,Color("302a24"))
		banda(a,b,2.4,Color("c1a77e"))
