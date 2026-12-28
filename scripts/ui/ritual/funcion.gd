extends Control
## Bastidores del último acto. Las alturas se miden desde el aro de cada pieza.
const Marionetas=preload("res://scripts/ui/ritual/marionetas.gd")
const ATLAS=preload("res://art/mapa/carcosa/funcion.res")
const GOLPE=preload("res://audio/carcosa/teatro_golpe.res")
const POLEA=preload("res://audio/carcosa/teatro_polea.res")
const PANO=preload("res://audio/carcosa/teatro_pano.res")
const PALMA=preload("res://audio/carcosa/teatro_palma.res")
const AIRE=preload("res://audio/carcosa/teatro_aire.res")
const CORTES=[Rect2(0,0,320,622),Rect2(328,0,299,622),Rect2(636,0,307,622),Rect2(970,0,275,622),
	Rect2(0,628,333,626),Rect2(337,628,290,626),Rect2(628,628,337,626),Rect2(970,628,284,626)]
const AROS=[177,146,161,133,176,134,165,123]
# pieza, posición, altura del hilo, escala, liberación, sesgo
const REPARTO=[
	[3,.278,.02,.42,.72,-.08],[5,.663,.47,.346,1.12,.11],[1,.826,.54,.41,.69,-.31],
	[6,.093,.26,.37,.89,.22],[2,.91,.07,.51,1.04,-.18],[0,.352,.43,.51,.94,.15],
	[4,.535,.086,.43,.77,-.17],[3,.467,.72,.45,1.23,.23],[1,.164,-.02,.35,1.27,.13],
	[0,.736,-.07,.42,1.39,.21]]
const TIRANTE=preload("res://audio/carcosa/teatro_tensa.res")
const FIBRA=preload("res://audio/carcosa/teatro_hebra.res")
const ROTURA=preload("res://audio/carcosa/teatro_rotura.res")
const LATIGO=preload("res://audio/carcosa/teatro_latigo.res")
const HERRAJES=[2,2,0,1,1,0,1,2,0,2]
var poleas:Array[Sprite2D]=[]
var segundo:=0.
var rey:=false

const FILO=preload("res://audio/carcosa/teatro_tajo1.res")
const SEDA=preload("res://audio/carcosa/teatro_tajo4.res")
const CORTE=preload("res://audio/v162/corte0.wav")

func iniciar():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_IGNORE
	rey=RandomNumberGenerator.new().randf()<.035
	var voz=get_parent()
	voz.ink.set_shader_parameter("terciopelo",preload("res://art/mapa/carcosa/terciopelo.res"))
	var golpes=create_tween().set_parallel()
	for i in REPARTO.size():
		var tipo:int=HERRAJES[i]
		var rueda:=Sprite2D.new()
		rueda.texture=preload("res://art/mapa/carcosa/poleas.res")
		rueda.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		rueda.region_enabled=true
		rueda.region_rect=Rect2(512*tipo+5,0,502,1024)
		rueda.offset=Vector2(0,-232 if tipo==2 else -240)
		var metal:=ShaderMaterial.new()
		metal.shader=preload("res://shaders/ui/poleas.gdshader")
		metal.set_shader_parameter("variante",tipo)
		rueda.material=metal
		rueda.hide()
		add_child(rueda)
		poleas.append(rueda)
	# Enfatizar los pesos de tres alturas y las roturas que cruzan la escena.
	for i in [0,2,5]:
		var tiempo:=_inicio(i)+_recorrido(i)
		var volumen:float=-4. if i==0 else -9.
		golpes.tween_callback(voz._sound.bind(TIRANTE,volumen,.87+.064*i)).set_delay(tiempo-.095)
	golpes.tween_callback(voz._sound.bind(FIBRA,-6.,.94)).set_delay(_inicio(1)+_recorrido(1)-.09)
	for i in [0,2,1,7]:
		var golpe:=ROTURA if i in [0,7] else LATIGO
		var nivel:float=-6. if i==0 else (-9. if i==7 else -10.)
		golpes.tween_callback(voz._sound.bind(golpe,nivel,.82+.056*i)).set_delay(_rotura(i)-.035)
	for dato in [[.07,GOLPE,-5.,.84],[.36,GOLPE,-6.,.78],[.74,GOLPE,-2.,.68],
			[.82,POLEA,-4.,.79],[1.18,AIRE,-6.,.54],
			[2.04,GOLPE,-9.,.56],[2.22,GOLPE,-12.,.77],[2.21,PANO,7.,1.61]]:
		golpes.tween_callback(voz._sound.bind(dato[1],dato[2],dato[3])).set_delay(dato[0])

var rasgando:=false
func abrir():
	for rueda in poleas:rueda.hide()
	rasgando=true
	segundo=0.
	get_parent().move_child(self,-1)
	var voz=get_parent()
	voz._sound(FILO,2.,.94)
	var palmas=create_tween().set_parallel()
	palmas.tween_callback(voz._sound.bind(SEDA,4.,1.07)).set_delay(.17)
	palmas.tween_callback(voz._sound.bind(preload("res://audio/anillo/acero21.wav"),-10.,1.16)).set_delay(.18)
	palmas.tween_callback(voz._sound.bind(preload("res://audio/peregrinos/peso.wav"),-3.,.66)).set_delay(.49)
	palmas.tween_callback(voz._sound.bind(CORTE,-5.,.88)).set_delay(.47)
	for dato in [[.89,4.,.78],[1.18,1.,.71],[1.28,-3.,.97],[1.34,-1.,.83],[1.39,-4.,1.06]]:
		palmas.tween_callback(voz._sound.bind(PALMA,dato[1],dato[2])).set_delay(dato[0])

func _process(dt):
	if visible:
		segundo+=dt
		queue_redraw()

func _pieza(id:int,aro:Vector2,alto:float,angulo:float,tinte:Color):
	var fuente:Rect2=CORTES[id]
	var escala:=alto/float(fuente.size.y)
	draw_set_transform(aro,angulo,Vector2.ONE*escala)
	draw_texture_rect_region(ATLAS,Rect2(-AROS[id],-19,fuente.size.x,fuente.size.y),fuente,tinte)
	draw_set_transform(Vector2.ZERO)

func _draw():
	if rasgando:
		_retales()
		return
	var t:=segundo
	var h:=size.y
	var w:=size.x
	var oscuro:=smoothstep(.06,1.42,t)
	draw_rect(Rect2(Vector2.ZERO,size),Color(.028,.014,.019,oscuro))
	for j in 36:
		var r:=float(j)/36.
		draw_set_transform(Vector2(w*.51,h*.71),0.,Vector2(1.66,.88))
		draw_circle(Vector2.ZERO,h*(.09+.63*r),Color(.36,.154,.083,.018*oscuro*(1.-r)))
	draw_set_transform(Vector2.ZERO)
	# Público en penumbra, iluminado sólo por el borde de las máscaras.
	for i in 29:
		var y:=h*(.69+.081*sin(21.7*i)+.061*cos(3.7*i))
		var pos:=Vector2(i*w/28.,y)
		var alto:=h*(.124+.043*cos(9.3*i))
		draw_set_transform(pos+Vector2(0,alto*3.1),0.,Vector2(.66,2.50))
		draw_circle(Vector2.ZERO,alto,Color(.012,.007,.008,oscuro))
		draw_set_transform(Vector2.ZERO)
		_pieza(4+i%3,pos,alto,.18*sin(i*2.3),Color(.168,.141,.123,oscuro*.85))
	if rey:
		var presencia:=smoothstep(1.92,2.17,t)*(1.-smoothstep(2.43,2.86,t))
		_pieza(7,Vector2(w*.5,h*.035),h*.96,0.,Color(.53,.48,.28,presencia))
	# La luz descubre la vara con los pesos ya recogidos. Las poleas
	# sueltan cuerda hasta el tope antes de que cedan las fibras.
	var luz_sala:=smoothstep(.18,.81,t)
	if luz_sala<=0.:return
	var barra:=h*(.069-.17*(1.-smoothstep(.08,.69,t)))
	_bambalina(barra)
	for i in REPARTO.size():
		var d:Array=REPARTO[i]
		var inicio:=_inicio(i)
		var u:=maxf(t-inicio,0.)
		var limite:float=.092+.74*(d[2]+.07)
		var altura:float=h*d[3]*.89
		var inicial:=_inicial(i)
		var llegada:=_recorrido(i)
		var tiron:=maxf(0.,u-llegada)
		var suelta:=_rotura(i)
		var libre:=maxf(0.,t-suelta)
		var x:float=w*d[1]
		var impulso:=sin(i*13.7+1.3)
		var escala:float=h*[.092,.107,.084][HERRAJES[i]]/1024.
		var ancla:=Vector2(x,barra+escala*(752.-[115.,152.,107.][HERRAJES[i]]))
		var longitud:=inicial+4.45*pow(minf(u,llegada),2.)
		longitud+=.032*sin(tiron*35.)*exp(-tiron*9.)
		var angulo:=impulso*(.036+.058*sin(11.*tiron)*exp(-tiron*5.))
		var aro:=ancla+Vector2.DOWN.rotated(angulo)*longitud*h
		if libre<=0.:
			_cabo(ancla,aro,i,.074*exp(-tiron*10.),true)
		else:
			# Fijar la longitud en el instante de rotura, sin recalcularla
			# a partir de la distancia al peso que cae.
			var tension:=maxf(0.,suelta-inicio-llegada)
			var cuerda:=h*(limite+.032*sin(tension*35.)*exp(-tension*9.))
			var dir:=Vector2.DOWN.rotated(impulso*(.036+.058*sin(11.*tension)*exp(-tension*5.)))
			var parte:=.38+.14*sin(i*7.)
			var latigo:=impulso*sin(libre*17.)*exp(-libre*3.2)
			var punta:=ancla+dir.rotated(latigo*.81)*cuerda*parte
			_cabo(ancla,punta,i,.19*absf(latigo),false)
			aro=ancla+dir*cuerda+h*Vector2(.18*libre*impulso,5.8*libre*libre)
			var rota:=aro-dir.rotated(impulso*libre*2.8)*cuerda*(1.-parte)
			_cabo(rota,aro,i,.24*libre,true)
		var giro:float=d[5]+impulso*(.29*sin(tiron*20.)*exp(-tiron*6.)+libre*2.85)
		var luz:float=(.38+.72*d[3]+.05*sin(t*4.+i))*(.26+.74*smoothstep(-.14,.26,t-inicio))
		var tinte:=Color(luz,luz*.89,luz*.81,luz_sala)
		var id:int=d[0]
		if id<3 or id==5:
			if id==5:
				giro*=1.-smoothstep(1.19,1.52,t)*(1.-smoothstep(.0,.13,libre))
			draw_set_transform(aro,giro,Vector2.ONE*(altura/CORTES[id].size.y))
			if id==5:
				Marionetas.cara(self,ATLAS,tinte,t,libre)
			else:
				Marionetas.mano(self,ATLAS,id,CORTES[id].position+Vector2(AROS[id],19),tinte,tiron,libre)
			draw_set_transform(Vector2.ZERO)
		else:
			_pieza(id,aro,altura,giro,tinte)
		var rueda:=poleas[i]
		rueda.visible=true
		rueda.position=ancla
		rueda.scale=Vector2.ONE*escala
		var brillo:=.64+.25*luz_sala+.09*exp(-tiron*10.)
		rueda.modulate=Color(brillo,brillo*.94,brillo*.85)
		var vueltas:float=(longitud-inicial)*h/(escala*207.)+.41*sin(libre*26.)*exp(-libre*9.)
		rueda.material.set_shader_parameter("giro",vueltas)

func _bambalina(y:float):
	var tela=preload("res://art/mapa/carcosa/terciopelo.res")
	var h:=size.y
	draw_texture_rect_region(tela,Rect2(0,y-.27*h,size.x,.27*h),Rect2(0,0,tela.get_width(),tela.get_height()*.27),Color(.54,.47,.42))
	draw_rect(Rect2(0,y-.015*h,size.x,.025*h),Color("120c0a"))
	for j in 6:
		var alto:=y-h*.014+j*h*.004
		draw_line(Vector2(0,alto),Vector2(size.x,alto),Color("492f24") if j==0 or j==4 else Color("2b1c14"),h*.002,true)

func _inicio(i:int)->float:
	return .69+(REPARTO[i][4]-.69)*.94

func _inicial(i:int)->float:
	return .038+.019*absf(cos(i*1.82))

func _recorrido(i:int)->float:
	return sqrt((.092+.74*(REPARTO[i][2]+.07)-_inicial(i))/4.45)

func _rotura(i:int)->float:
	return 1.58+.038*((i*7)%10)

# Dos ramales de cáñamo. El tramo suelto se arquea al retroceder.
func _cabo(a:Vector2,b:Vector2,id:int,holgura:float,atado:bool):
	var largo:=a.distance_to(b)
	if largo<3. or a.y>size.y:return
	var normal:=(b-a).normalized().orthogonal()
	var radio:=size.y*(.0028+.00135*(id%3))
	var pasos:=clampi(ceili(largo/radio*2.),5,480)
	var eje:=PackedVector2Array()
	var fibra:=PackedVector2Array()
	var luces:=PackedVector2Array()
	var pelos:=PackedVector2Array()
	for j in pasos+1:
		var f:=float(j)/pasos
		var s:=f*largo/radio
		var arco:=sin(PI*f)*(.002+holgura*.19)*largo*sin(11.*segundo+id+f*4.)
		var p:=a.lerp(b,f)+normal*(arco+.24*radio*sin(s*.31+id))
		eje.append(p)
		fibra.append(p+normal*(.48*radio*sin(s*2.3)))
		if j%5==1:
			luces.append(p-normal*radio*.67)
			luces.append(p+normal*radio*.32+(b-a).normalized()*radio*1.06)
		if j%29==id:
			pelos.append(p)
			pelos.append(p+normal*radio*2.9*sin(j*7.)+Vector2.DOWN*radio*4.)
	draw_polyline(eje,Color("0b0504"),radio*2.35,true)
	draw_polyline(eje,Color("674328"),radio*1.68,true)
	draw_polyline(fibra,Color("28160f"),radio*.85,true)
	if not luces.is_empty():draw_multiline(luces,Color("98774e"),radio*.39,true)
	if not pelos.is_empty():draw_multiline(pelos,Color("927147"),1.,true)
	if atado:
		for k in 4:
			var p:=b-Vector2.DOWN*radio*(1.+k*.78)
			draw_line(p-normal*radio*1.55,p+normal*radio*1.55+Vector2.DOWN*radio*.44,Color("2a140d"),radio*1.26,true)
			draw_line(p-normal*radio,p+normal*radio*1.3+Vector2.DOWN*radio*.44,Color("b79560"),radio*.48,true)
	else:
		for k in 6:
			draw_line(b,b+Vector2(sin(k*12.8+id)*3.7,3.+k)*radio,Color("8a6946"),1.45,true)

func _retales():
	for i in 174:
		var x:=fposmod(i*.618034,1.)
		var vuelta:=i%2==1
		var edad:=segundo-(.437+.098*(1.-x) if vuelta else .145+.098*x)
		if edad<=0. or edad>.88:continue
		var y:=(-.20+1.24*x+.196*sin(PI*x)) if vuelta else (1.09-1.02*x-.225*sin(3.57*x))
		var fuerza:=sin(53.7*i)
		var pos:=Vector2(x,y)*size
		pos+=size.y*Vector2((-.84 if vuelta else .84)*edad*(.47+.33*sin(i*7.)),edad*fuerza*.88+edad*edad*.75)
		var vida:=1.-smoothstep(.07,.48+.27*absf(fuerza),edad)
		var angulo:=(-2.6 if vuelta else -.6)+fuerza*edad*11.
		var r:=size.y*(.004+.017*absf(fuerza))
		draw_set_transform(pos,angulo)
		if i%4==0:
			var trapo:=PackedVector2Array([Vector2(-r,0),Vector2(.4*r,-.3*r),Vector2(r,.13*r),Vector2(.17*r,.06*r),Vector2(-.74*r,.3*r)])
			draw_colored_polygon(trapo,Color(.29,.037,.026,vida))
		else:
			draw_line(Vector2(-r,0),Vector2.ZERO,Color(1.,.53,.19,vida*.8),1.4,true)
			draw_circle(Vector2.ZERO,1.85,Color(1.,.87,.57,vida))
	draw_set_transform(Vector2.ZERO)
