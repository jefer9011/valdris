extends Node
const V=preload("res://scripts/combat/vigilia.gd")
var fallos:=0
var cuenta:=0
func _ready():
	if not OS.get_user_data_dir().contains("ValdrisValidation"):
		get_tree().quit(2)
		return
	prueba.call_deferred()
func ver(ok:bool,texto:String):
	cuenta+=1
	if not ok:
		fallos+=1
		push_error("FALLO158 "+texto)
	else:print("OK158 ",texto)
func prueba():
	for i in 3:
		var v:=V.new(i==2)
		var guardia:=1. if i==1 else 0.
		var nombre:String=["Clea","Guardia","Caballero"][i]
		var a_mano:=Vector2(155,244) if v.palido else Vector2(192,294-12*guardia)
		var punta:=Vector2(37,411) if v.palido else Vector2(142,371)
		var pies:=[Vector2(169,401),Vector2(340,401)] if v.palido else [Vector2(180,395),Vector2(296,386)]
		var apoyo:=0.
		var perfil:=0.
		var muestras:=0
		var ancho_cara:=0.
		var nuca:=v.base.find(Vector2(240,192))
		var inicio:=v.base.find(Vector2(224,192))
		var fin:=v.base.find(Vector2(280,192))
		var max_tela:=0.
		var minimo:=1.
		var maximo:=1.
		var inferior:=Vector2.ZERO
		var superior:=Vector2.ZERO
		var error:=0.
		var recorrido:=Rect2(a_mano,Vector2.ZERO)
		var peor:=0.
		var max_punta:=0.
		var ultimo:=Vector2.ZERO
		var coste:=0
		for j in 240:
			if j in [70,147,163]:v.soltar(1.25)
			var t0:=Time.get_ticks_usec()
			v.avanzar(.8 if j==227 else 1./30.,guardia)
			v._geometria(2 if v.palido else int(j/5)%12,guardia>.5)
			coste+=Time.get_ticks_usec()-t0
			var m:Transform2D=v.huesos[V.ARMA]
			error=maxf(error,absf((m*a_mano).distance_to(m*punta)-a_mano.distance_to(punta)))
			recorrido=recorrido.expand(m*a_mano)
			max_punta=maxf(max_punta,(m*punta).y)
			if j>0 and j!=227:peor=maxf(peor,ultimo.distance_to(m*punta))
			ultimo=m*punta
			for d in v.tela:max_tela=maxf(max_tela,d.length())
			var area:float=(v.base[v.indices[1]]-v.base[0]).cross(v.base[v.indices[2]]-v.base[0])
			for k in range(0,v.indices.size(),3):
				var u:=v.indices[k]
				var p:=v.puntos[u]
				var a:float=(v.puntos[v.indices[k+1]]-p).cross(v.puntos[v.indices[k+2]]-p)/area
				if a<minimo:
					minimo=a
					inferior=v.base[u]
				if a>maximo:
					maximo=a
					superior=v.base[u]
			for k in v.base.size():
				var q:=v.base[k]
				if not v.palido and q.x>=208 and q.x<=288 and q.y<=216:
					# La distancia entre cualquier par de puntos del rostro debe conservarse.
					var traslacion:Vector2=v.puntos[k]-q
					perfil=maxf(perfil,traslacion.distance_to(v.puntos[nuca]-v.base[nuca]))
					muestras+=1
					if k==inicio:
						ancho_cara=maxf(ancho_cara,absf(v.puntos[k].distance_to(v.puntos[fin])-56.))
				for pie in pies:
					if v.base[k].distance_squared_to(pie)<64:apoyo=maxf(apoyo,v.base[k].distance_to(v.puntos[k]))
		print("MALLA158 ",nombre," min ",minimo," en ",inferior," max ",maximo," en ",superior," apoyo ",apoyo," tela ",max_tela," punta ",max_punta," salto ",peor," mano ",recorrido.size," us ",coste/240)
		if not v.palido:
			print("PERFIL158 ",nombre," muestras ",muestras," error ",perfil," cambio de ancho ",ancho_cara)
			ver(muestras>0 and perfil<.0001 and ancho_cara<.0001,nombre+" perfil rígido en la malla final")
		ver(apoyo<.15,nombre+" pies plantados")
		ver(minimo>.05 and maximo<2.5,nombre+" sin inversiones")
		ver(error<.001,nombre+" arma rígida")
		ver(max_tela>5. and max_tela<23.01,nombre+" tela acotada")
		ver(recorrido.size.length()>5.,nombre+" movimiento de la mano")
		ver(peor<18.,nombre+" continuidad del arma")
		ver(max_punta<=(415. if v.palido else 396.),nombre+" punta fuera del suelo")
		await get_tree().process_frame
	var clea:=preload("res://scripts/ui/clea_v162.gd").new()
	add_child(clea)
	var menor:=1.
	var mayor:=1.
	for f in range(15,20):
		var m:=clea._remate(f).surface_get_arrays(0)
		var ps:PackedVector2Array=m[Mesh.ARRAY_VERTEX]
		var ids:PackedInt32Array=m[Mesh.ARRAY_INDEX]
		for k in range(0,ids.size(),3):
			var p:=ps[ids[k]]
			var area:=(ps[ids[k+1]]-p).cross(ps[ids[k+2]]-p)/pow(16./1.5,2)
			menor=minf(menor,area)
			mayor=maxf(mayor,area)
	ver(menor>.5 and mayor<2.,"Remate sin inversiones ni pliegues en el rostro")
	ver(clea._dibujo(clea.PESADO,.5)==16 and clea._dibujo(clea.LIGERO,.5)==17,"Contacto de la maza al resolver la carta")
	var palido:=preload("res://scripts/combat/anillo.gd").new()
	var tajo:Array=palido.CLIPS["tajo0"]
	var pre:float=tajo[1]*.001
	var dur:float=pre+tajo[2]*.001
	var continuo:=true
	var anterior:=0.
	for j in 300:
		var instante:=j*dur/299.
		var f:=palido._tiempo_filo(instante,pre,dur,tajo[0]-1,true)
		continuo=continuo and f>=anterior and f-anterior<.25
		if instante>=pre and instante<=pre+.21:continuo=continuo and roundi(f) in [26,27,28,29]
		anterior=f
	ver(continuo and is_equal_approx(anterior,43.),"Tajo mantiene el contacto durante los dos cortes")
	for nombre in ["estocada0","estocada1"]:
		var golpe:float=palido.CLIPS[nombre][1]*.001
		ver(is_equal_approx(palido._instante(golpe-palido.VIAJE,golpe),30.),"Salida en punta "+nombre)
		ver(palido._frente(golpe-.01,golpe)<1. and palido._frente(golpe,golpe)==1.,"Contacto "+nombre)
	_continuidad(clea,palido)
	_pasos()
	_velo()
	clea.queue_free()
	palido.free()
	await get_tree().process_frame
	print("FIN158 ",cuenta," ",fallos)
	get_tree().quit(int(fallos>0))


# Mismo recorrido y mismas claves, con y sin compensación de la parte alta.
# Se mide el mayor paso y el cambio acumulado de velocidad entre poses.
func _continuidad(a,b):
	for hz in [30,60,120]:
		for mov in 5:
			var dur:float=[.54,.7,2.371,1.755,2.38][mov]
			var maximo:=Vector2.ZERO
			var salto:=Vector2.ZERO
			var prev:=[Vector2.ZERO,Vector2.ZERO]
			var v:=[Vector2.ZERO,Vector2.ZERO]
			var maxj:=Vector2.ZERO
			for j in range(ceili(dur*hz)+1):
				var t:=minf(dur,float(j)/hz)
				var p:Vector2
				var d:Vector2
				if mov<=1:
					var u:=t/dur
					var claves:Array=a.LIGERO if mov==0 else a.PESADO
					var pista:Array=a.sien_ligero if mov==0 else a.sien_pesado
					var c:float=a._cursor(claves,u)
					var k:=roundi(c)
					p=pista[k]
					d=a._desvio(mov==1,u)
				else:
					var ultimo:=43 if mov==3 else 59
					var cursor:float=b._instante(t,1.184) if mov==2 else b._tiempo_filo(t,1.04,dur,ultimo,mov==3)
					if mov==4:cursor=maxf(0.,cursor-.5)
					var k:=roundi(cursor)
					p=b._gesto(k,mov==2,mov==4)
					d=b._compensar(cursor,k,ultimo,mov==2,mov==4)
				for i in 2:
					var q:=p+d*i
					var vv:Vector2=q-prev[i]
					if j>0:
						if vv.length()>maximo[i]:
							maximo[i]=vv.length()
							maxj[i]=j
						if j>1:salto[i]+=vv.distance_to(v[i])
					prev[i]=q
					v[i]=vv
			ver(maximo.y<maximo.x and salto.y<salto.x,"Continuidad %s a %d fps"%[["Ligero","Pesado","Estocada","Tajo","Sentencia"][mov],hz])
			print("PASO159 ",hz," ",mov," max ",maximo," j ",maxj," salto ",salto)

func _pasos():
	var v:=V.new(true)
	var p:=preload("res://scripts/combat/pulso.gd").new()
	v.marcha=p
	var minimo:=1.
	var maximo:=1.
	var peor:=Vector2.ZERO
	var error:=0.
	var max_y:=0.
	for regreso in [false,true]:
		for j in 101:
			var t:=j*.01
			p.preparar(37.+t*22. if regreso else 24.*t)
			v.avanzar(.012)
			v._geometria(2,false)
			for pie in [Vector2(169,401),Vector2(340,401)]:
				error=maxf(error,p.desplazar(pie).length())
			for k in range(0,v.indices.size(),3):
				var u:=v.indices[k]
				var a:=v.puntos[u]
				var area:=(v.puntos[v.indices[k+1]]-a).cross(v.puntos[v.indices[k+2]]-a)/pow(448./41.,2)
				if area<minimo:
					minimo=area
					peor=v.base[u]
				maximo=maxf(maximo,area)
			max_y=maxf(max_y,(p.espada*Vector2(37,411)).y)
	print("PASOS160 ",minimo," ",maximo," en ",peor," error ",error," punta ",max_y)
	ver(minimo>.01 and maximo<4.,"Marcha sin pliegues invertidos")
	ver(error<.001,"Botas fijas durante la descarga")
	ver(max_y<=411.1,"Espada en marcha por encima del suelo")
	ver(p.cuerpo.length()<.001,"Regreso a la postura de partida")
	var cara:=preload("res://scripts/ui/facciones.gd").new()
	cara.reaccion("crush")
	cara.avanzar(.22,true)
	ver(cara.tension()>.99 and cara.parpado(1.36)>.99,"Tensión y cierre de párpado")
	cara.avanzar(1.,true)
	ver(cara.tension()==0. and cara.parpado(1.5)==0.,"Relajar ceja y abrir el ojo")

	for accion in ["hurt_h","hurt","block","heavy"]:
		cara.reaccion(accion)
		cara.avanzar(.1,true)
		var previsto:float={"hurt_h":1.,"hurt":.85,"block":.45,"heavy":.034}[accion]
		ver(absf(cara.reflejo()-previsto)<.03,"Reflejo "+accion)
	p.preparar(8.)
	ver(p.espada.get_rotation()<.07 and p.cuerpo.y>22.,"Anticipación con espada baja")
	p.preparar(37.+.68*22.)
	ver(p.rezago<p.arrastre and p.arrastre<0.,"El manto sigue al cuerpo en retirada")

func _velo():
	var vals:=preload("res://scripts/combat/vals.gd").new()
	for coda in [false,true]:
		var dur:=5.9 if coda else 8.85
		var minimo:=1.
		var maximo:=1.
		var pie:=0.
		var zona:=Vector2.ZERO
		for j in 180:
			vals.posar(j*dur/180.,coda)
			if coda:
				for fila in range(4,14):
					for x in range(8,26):
						var k:=fila*34+x
						pie=maxf(pie,absf(vals.xy[k].distance_to(vals.xy[k+1])-24.))
						pie=maxf(pie,absf(vals.xy[k].distance_to(vals.xy[k-34])-24.))
			for k in range(0,vals.indices.size(),3):
				var u:=vals.indices[k]
				var a:=vals.xy[u]
				var area:=(vals.xy[vals.indices[k+1]]-a).cross(vals.xy[vals.indices[k+2]]-a)/576.
				if area<minimo:
					minimo=area
					zona=Vector2(u%34,u/34)*24.
				maximo=maxf(maximo,area)
			for x in [17,18,19]:
				var i:int=22*34+x
				pie=maxf(pie,vals.xy[i].distance_to(Vector2(x,22)*24.))
		vals.posar(0.,coda)
		var inicio:=vals.xy.duplicate()
		vals.posar(dur,coda)
		print("VALS160 ",int(coda)," ",minimo," ",maximo," zona ",zona," pie ",pie)
		ver(minimo>.05 and maximo<2.5,"Velo sin pliegues invertidos "+str(coda))
		ver(pie<.01 and inicio==vals.xy,"Apoyo en punta y cierre "+str(coda))
