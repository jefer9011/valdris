extends RefCounted
## Registro de los dibujos en píxeles del atlas. Una sola silueta por instante.
## La parte alta acompaña al gesto, la rodilla absorbe el ajuste y la bota
## mantiene el apoyo pintado. La escena conserva el reloj y el alcance.
var superficie:=ArrayMesh.new()

static func centro(pista:Array,i:int)->Vector2:
	var a:Vector2=pista[maxi(0,i-1)]
	var b:Vector2=pista[i]
	var c:Vector2=pista[mini(pista.size()-1,i+1)]
	return (a+2.*b+c)*.25

static func ajuste(pista:Array,t:float,f:int)->Vector2:
	var i:=clampi(floori(t),0,pista.size()-1)
	var j:=mini(i+1,pista.size()-1)
	var u:=clampf(t-i,0.,1.)
	var destino:=centro(pista,i).lerp(centro(pista,j),lerpf(u,smoothstep(0.,1.,u),.24))
	return destino-pista[f]

static func peso(y:float,cintura:float,pie:float)->float:
	return 1.-smoothstep(cintura,pie,y)

# El antebrazo y la maza comparten pivote rígido. Las esquinas de corte
# caen en el fondo transparente del dibujo, lejos del peto y del rostro.
func pintar(n:Node2D,hoja:Texture2D,celda:Rect2,origen:Vector2,escala:float,
		delta:Vector2,cintura:float,pie:float,codo:=Vector2.ZERO,giro:=0.,remate:ArrayMesh=null,filo:float=0.):
	var datos:=[]
	var vertices:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var indices:=PackedInt32Array()
	var brazo:=codo!=Vector2.ZERO
	var izq:=codo.x<350.
	var corte:=codo.x
	var bajo:=314. if izq else 420.
	var tam:=celda.size
	var atlas:=hoja.get_size()
	if remate:
		datos=remate.surface_get_arrays(0)
		vertices=datos[Mesh.ARRAY_VERTEX]
		for i in vertices.size():
			var y:=vertices[i].y/escala
			vertices[i]+=delta*peso(y,cintura,pie)*escala
	else:
		var xs:=[0.,tam.x]
		var ys:=[0.,cintura]
		if filo>0.:
			# El límite sigue la diagonal entre la hoja y la bota adelantada.
			xs.insert(1,filo-30.)
			xs.insert(2,filo+48.)
		if brazo:
			xs.insert(1,corte)
			ys.insert(1,bajo)
		for k in range(1,7):ys.append(lerpf(cintura,pie,k/6.))
		ys.append(tam.y)
		var columnas:=xs.size()
		for y in ys.size():
			for x in columnas:
				var p:=Vector2(xs[x],ys[y])
				var influencia:=peso(p.y,cintura,pie)
				if filo>0. and x in [1,2]:
					p.x-=clampf(p.y-cintura,0.,pie-cintura)*.52
				if filo>0. and x<2:influencia=1.
				vertices.append((p+delta*influencia)*escala)
				uv.append((celda.position+p.clamp(Vector2.ONE,tam-Vector2.ONE))/atlas)
				if x==0 or y==0:continue
				if brazo and y==1 and x==(1 if izq else 2):continue
				var i:=vertices.size()-1
				indices.append_array(PackedInt32Array([i-columnas-1,i-columnas,i,i-columnas-1,i,i-1]))
		datos.resize(Mesh.ARRAY_MAX)
		datos[Mesh.ARRAY_TEX_UV]=uv
		datos[Mesh.ARRAY_INDEX]=indices
	datos[Mesh.ARRAY_VERTEX]=vertices
	superficie.clear_surfaces()
	superficie.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,datos)
	n.draw_mesh(superficie,hoja,Transform2D(0.,origen))
	if brazo:
		var parte:=Rect2(0,0,corte+5.,bajo) if izq else Rect2(corte-5.,0,tam.x-corte+5.,bajo)
		n.draw_set_transform(origen+(codo+delta)*escala,giro)
		n.draw_texture_rect_region(hoja,Rect2((parte.position-codo)*escala,parte.size*escala),Rect2(celda.position+parte.position,parte.size))
		n.draw_set_transform(Vector2.ZERO)
