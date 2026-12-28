extends RefCounted
## Coordenadas sobre la lámina original. Cada dedo tiene tres articulaciones
## y una tira de piel con bordes compartidos en la base de la falange.
const PALMAS=[
	[Rect2(0,0,320,340)],
	[Rect2(328,0,152,371),Rect2(480,0,147,284),Rect2(550,284,77,48),Rect2(509,284,41,14)],
	[Rect2(636,0,307,368)]
]
# Nudillo, articulación media, distal, ángulos de flexión, secciones (y, izq., der.).
const DEDOS=[
	[
		[Vector2(90,344),Vector2(55,412),Vector2(53,455),Vector3(-.21,-.54,-.40),[[340,0,113],[374,0,93],[414,0,75],[455,0,77],[506,0,77]]],
		[Vector2(119,351),Vector2(104,471),Vector2(123,544),Vector3(-.10,-.37,-.55),[[340,113,143],[374,93,139],[414,75,134],[455,77,143],[488,77,154],[528,55,166],[615,55,176]]],
		[Vector2(158,346),Vector2(174,460),Vector2(201,505),Vector3(-.08,-.23,-.34),[[340,143,197],[374,139,193],[414,134,193],[455,143,199],[488,154,226],[528,166,247],[560,176,247]]],
		[Vector2(218,343),Vector2(221,378),Vector2(224,411),Vector3(.18,.39,.27),[[340,197,320],[374,193,320],[414,193,320],[445,199,320]]]
	],
	[
		[Vector2(424,393),Vector2(404,500),Vector2(413,554),Vector3(-.16,-.56,-.66),[[371,328,430],[413,328,430],[449,328,434],[480,328,442],[513,328,443],[551,328,449],[618,328,449]]],
		[Vector2(462,389),Vector2(510,443),Vector2(553,438),Vector3(-.10,-.36,-.4),[[371,465,480],[414,469,536],[416,471,606],[465,490,606],[467,521,581]]],
		[Vector2(445,386),Vector2(466,520),Vector2(509,543),Vector3(-.08,-.27,-.32),[[371,430,445],[413,430,441],[449,434,441],[480,442,474],[509,442,486],[552,444,487,515],[565,518,510,527],[538,542,521,508],[508,558,531,508]]],
		[Vector2(451,386),Vector2(508,494),Vector2(557,493),Vector3(-.08,-.36,-.41),[[371,445,465],[413,441,469],[449,441,483],[470,458,502],[469,469,627],[509,482,627],[513,489,557]]],
		[Vector2(483,323),Vector2(530,342),Vector2(568,370),Vector3(.12,.36,.28),[[284,480,480,371],[298,503,505,371],[321,536,528,375],[343,563,553,393],[364,602,579,404],[382,625,616,408]]]
	],
	[
		[Vector2(726,370),Vector2(676,425),Vector2(673,452),Vector3(-.30,-.43,-.55),[[368,636,763],[405,636,755],[439,636,740],[470,636,706],[485,636,700]]],
		[Vector2(801,371),Vector2(788,475),Vector2(749,532),Vector3(-.19,-.56,-.58),[[368,763,822],[405,755,821],[439,740,817],[470,706,810],[505,696,790],[518,696,789],[544,709,793],[590,702,783]]],
		[Vector2(846,374),Vector2(851,465),Vector2(826,538),Vector3(-.08,-.46,-.56),[[368,822,884],[416,821,878],[460,817,873],[491,810,868],[532,799,868],[612,783,868]]],
		[Vector2(878,376),Vector2(897,455),Vector2(891,505),Vector3(.03,.24,.26),[[368,884,943],[416,878,943],[463,873,943],[491,868,943],[568,868,943]]]
	]
]

static func mano(lienzo:Control,atlas:Texture2D,id:int,pivote:Vector2,tinte:Color,tiron:float,libre:float):
	for rect in PALMAS[id]:
		lienzo.draw_texture_rect_region(atlas,Rect2(rect.position-pivote,rect.size),rect,tinte)
	var puntos:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var colores:=PackedColorArray()
	var indices:=PackedInt32Array()
	for i in DEDOS[id].size():
		var dedo:Array=DEDOS[id][i]
		var raiz:Vector2=dedo[0]
		var medio:Vector2=dedo[1]
		var punta:Vector2=dedo[2]
		var ang:Vector3=dedo[3]
		var t:float=tiron-.014*i
		var soltar:=1.-.93*smoothstep(.0,.20,libre)
		var fuerza:=soltar*(1.-.21*smoothstep(.17,.34,t)+.09*smoothstep(.37,.49,t))
		var a:=ang.x*fuerza*smoothstep(0.,.092,t)
		var b:=ang.y*fuerza*smoothstep(.025,.135,t)
		var c:=ang.z*fuerza*smoothstep(.051,.163,t)
		var filas:Array=dedo[4]
		var eje:=(medio-raiz).normalized()
		for j in filas.size():
			var borde:Array=filas[j]
			for k in [1,2]:
				var original:=Vector2(borde[k],borde[3] if k==2 and borde.size()>3 else borde[0])
				var p:=original
				var s:float=original.x-480. if id==1 and i==4 else original.y-filas[0][0]
				var distal:=smoothstep(-21.,18.,(p-punta).dot((punta-medio).normalized()))
				var flexion:=smoothstep(-22.,19.,(p-medio).dot(eje))
				p=punta+(p-punta).rotated(c*distal)
				p=medio+(p-medio).rotated(b*flexion)
				p=raiz+(p-raiz).rotated(a)
				p=original.lerp(p,smoothstep(.0,37.,s))
				puntos.append(p-pivote)
				uv.append(original/atlas.get_size())
				var sombra:=1.-.21*absf(b)*flexion-.24*absf(c)*distal
				colores.append(Color(tinte.r*sombra,tinte.g*sombra,tinte.b*sombra,tinte.a))
			if j>0:
				var n:=puntos.size()-4
				indices.append_array(PackedInt32Array([n,n+1,n+2,n+2,n+1,n+3]))
	RenderingServer.canvas_item_add_triangle_array(lienzo.get_canvas_item(),indices,puntos,colores,uv,PackedInt32Array(),PackedFloat32Array(),atlas.get_rid())

# Cascarón curvo con puente nasal y órbitas hundidas. El giro pasa por la
# anilla superior, que permanece fija mientras se acerca el lado oculto.
static func cara(lienzo:Control,atlas:Texture2D,tinte:Color,tiempo:float,libre:float):
	const NX=30
	const NY=36
	var ver:=smoothstep(1.185,1.49,tiempo)
	var giro:=-1.02*(1.-ver)+.064*sin((tiempo-1.49)*23.)*ver*exp(-maxf(0.,tiempo-1.49)*12.)+libre*2.24
	var puntos:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var colores:=PackedColorArray()
	var indices:=PackedInt32Array()
	for j in NY+1:
		for i in NX+1:
			var u:=float(i)/NX
			var v:=float(j)/NY
			var x:=u*290.-134.
			var y:=v*626.-19.
			var arco:=smoothstep(.03,.27,v)*(1.-smoothstep(.65,.94,v))
			var nariz:=exp(-pow(absf(x-14.)/28.,2.)-pow(absf(y-300.)/72.,2.))
			var orbita:=exp(-pow(absf(absf(x-14.)-63.)/40.,2.)-pow(absf(y-222.)/42.,2.))
			var z:=arco*(67.*sin(PI*u)+36.*nariz-17.*orbita)
			var lateral:=x*cos(giro)+z*sin(giro)
			var profundidad:=z*cos(giro)-x*sin(giro)
			puntos.append(Vector2(lateral,y)*(1.+profundidad/1720.))
			uv.append(Vector2(471.+x,647.+y)/atlas.get_size())
			var luz:=clampf(.68+.47*ver+.57*sin(giro)*(u-.5)-.16*orbita,.26,1.24)
			colores.append(Color(tinte.r*luz,tinte.g*luz,tinte.b*luz,tinte.a))
			if j and i:
				var n:=puntos.size()-1
				indices.append_array(PackedInt32Array([n-NX-2,n-NX-1,n-1,n-1,n-NX-1,n]))
	RenderingServer.canvas_item_add_triangle_array(lienzo.get_canvas_item(),indices,puntos,colores,uv,PackedInt32Array(),PackedFloat32Array(),atlas.get_rid())
