extends Node2D
## Proyección de los respaldos sobre la pintura una vez ajustada por memoria.gdshader.
## Las coordenadas se dan sobre el lienzo de 1920 × 1080, no sobre la ventana.
const SEATS := [Vector2(823,440),Vector2(954,421),Vector2(1088,440)]
const TITLES := ["I   ·   DELACIÓN","II   ·   MEMORIA","III   ·   VEREDICTO"]
const LINES := [
	"«Mi hermana cerró los ojos.\nYo la delaté.»",
	"«Olvidé su rostro.\nAún sé su canción.»",
	"«Me condenaron a mirar\npor los dos.»"
]
const GOLD := Color("#f4cc82")
const INK := Color("#050911")
const DISPLAY_TIME := 5.4

var witness
var halo:GradientTexture2D
var seat_light := Vector3.ZERO
var elapsed := 0.0
var face := -1
var age := 0.0
var show_text := false
var tick := -1

func setup(actor) -> void:
	witness=actor
	name="Tronos"
	halo=GradientTexture2D.new()
	halo.width=128
	halo.height=128
	halo.fill=GradientTexture2D.FILL_RADIAL
	halo.fill_from=Vector2(.5,.5)
	halo.fill_to=Vector2(1,.5)
	halo.gradient=Gradient.new()
	halo.gradient.offsets=PackedFloat32Array([0,.22,.61,1])
	halo.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.74),Color(1,1,1,.16),Color.TRANSPARENT])

func transcript(index:int) -> String:
	return TITLES[index]+"  "+LINES[index].replace("\n"," ")

func sever(index:int,first:bool) -> void:
	face=index
	age=0.
	show_text=first

func _process(delta:float) -> void:
	elapsed+=delta
	var released:bool=witness.clip=="free" or not witness.alive()
	var linked:bool=not released and not witness.cut
	for i in 3:
		var lit:bool=linked and witness.phase==i
		seat_light[i]=move_toward(seat_light[i],1. if lit else 0.,delta*(2.1 if lit else 3.6))
	if released:
		face=-1
	elif face>=0:
		age+=delta
		if age>=DISPLAY_TIME: face=-1
	var step:=int(elapsed*30)
	if tick!=step:
		tick=step
		queue_redraw()

func _draw() -> void:
	var view:=get_viewport_rect().size
	var fit:=view/Vector2(1920,1080)
	draw_set_transform(Vector2.ZERO,0.,fit)
	for i in 3:
		seat(i)
	if face<0: return
	if age<1.65: scatter()
	if not show_text or age<.68: return
	var battle=witness.battle
	if not battle._help_available() or battle.combat_ui.log_panel.visible: return
	# Evitar estirar la tipografía en 16:10 y dejar la superficie de juego disponible.
	var shade:=smoothstep(.68,1.1,age)*(1.-smoothstep(DISPLAY_TIME-.68,DISPLAY_TIME,age))
	var center:=Vector2(803,587)*fit
	draw_set_transform(center+Vector2(0,9*(1.-shade)),0.,Vector2.ONE*minf(fit.x,fit.y))
	inscription(shade)

func glow(center:Vector2,radii:Vector2,color:Color,strength:float) -> void:
	draw_texture_rect(halo,Rect2(center-radii,radii*2),false,Color(color,clampf(strength,0.,1.)))

func seat(i:int) -> void:
	var p:Vector2=SEATS[i]
	var tone:Color=witness.COLORS[i]
	var amount:=seat_light[i]
	var known:bool=witness.heard & (1<<i) != 0
	var chant:bool=witness.clip.begins_with("chant") and witness.phase==i
	var pulse:=.79+.21*sin(elapsed*2.6+i)
	var flare:=sin(PI*clampf(float(witness.elapsed)/witness.duration,0.,1.)) if chant else 0.
	# Una cicatriz fina queda en el asiento al distinguir la voz humana.
	if known:
		glow(Vector2(p.x,473),Vector2(35,11),GOLD,.48)
		draw_line(Vector2(p.x-19,473),Vector2(p.x+19,473),Color(GOLD,.75),1.65,true)
		draw_circle(Vector2(p.x,473),3.2,GOLD,true,-1,true)
	if amount<.002: return
	var height:=70. if i==1 else 53.
	glow(p,Vector2(92,103),tone,amount*(.31*pulse+.3*flare))
	glow(p,Vector2(33,height),tone,amount*(.75*pulse+.29*flare))
	# El arco de luz sigue las agujas del respaldo y deja la piedra a la vista.
	for side in [-1,1]:
		var points:=PackedVector2Array([p+Vector2(24*side,24),p+Vector2(24*side,-height*.35),p+Vector2(12*side,-height*.43),p-Vector2(0,height*.67)])
		draw_polyline(points,Color(tone,amount*.83),1.8,true)
		var edge:=points[1]
		glow(edge,Vector2(13,24),tone,.72*amount)
		draw_line(edge,edge+Vector2(0,-15),Color(tone,.7*amount),1.45,true)
	var white:=tone.lerp(Color.WHITE,.62)
	var aperture:=amount*(.75+.25*pulse+.25*flare)
	for side in [-1,1]:
		var lid:=PackedVector2Array()
		for j in 19:
			var k:=j/18.
			lid.append(p+Vector2(40*k-20,side*sin(k*PI)*10*aperture))
		draw_polyline(lid,Color(white,amount),2.1,true)
	draw_circle(p,7*aperture,Color(white,amount),true,-1,true)
	draw_line(p-Vector2(0,6*aperture),p+Vector2(0,6*aperture),Color(INK,amount),3,true)
	# Reflejo discontinuo. La frecuencia de las ondas varía con la distancia.
	for n in 29:
		var k:=n/29.
		var wave:=sin(n*17.3+elapsed*3.3)
		var at:=Vector2(p.x+wave*(3+11*k),499+104*k)
		glow(at,Vector2(19+13*k+wave*8,3.8),tone,amount*(1.-k)*(.42+wave*.19+.25*flare))
	# Ecos de la cadena suspendida entre el orbe y el trono.
	for n in 19:
		var k:=fposmod(n*.618+elapsed*.415,1.)
		var at:=p+Vector2(sin(i*4+n*7+elapsed)*12,-25.-k*116)
		draw_circle(at,1.25+flare,Color(tone,sin(PI*k)*amount*.85),true,-1,true)

func scatter() -> void:
	var p:Vector2=SEATS[face]
	var tone:Color=witness.COLORS[face]
	var life:=age/1.65
	glow(p,Vector2(97,128),tone,sin(clampf(age*2.7,0.,1.)*PI)*.67)
	for n in 40:
		var k:=clampf((age-.011*(n%13))/1.44,0.,1.)
		var at:=p+Vector2(85*sin(13.4*n)*k,-sin(PI*k)*(53+27*cos(n*5.))+k*k*94)
		var ink:=tone.lerp(GOLD,k)
		var a:=sin(PI*k)
		glow(at,Vector2(6,10),ink,.58*a)
		draw_circle(at,1.3+n%3*.46,Color(ink,a),true,-1,true)
	for n in 2:
		var k:=clampf((life-.17*n)*1.23,0.,1.)
		draw_set_transform(Vector2(p.x,503)*get_viewport_rect().size/Vector2(1920,1080),0.,get_viewport_rect().size/Vector2(1920,1080)*Vector2(1,.15))
		draw_arc(Vector2.ZERO,108*k,.16,PI-.16,43,Color(tone,.84*sin(k*PI)),4.,true)

func inscription(alpha:float) -> void:
	var ink:=Color(INK,alpha*.92)
	glow(Vector2(0,6),Vector2(362,124),INK,.99*alpha)
	glow(Vector2(0,4),Vector2(318,95),INK,.88*alpha)
	var tone:Color=witness.COLORS[face].lerp(Color.WHITE,.39)
	var font:=RitualDesign.heading_font()
	var lines:PackedStringArray=LINES[face].split("\n")
	for j in 3:
		var line:String=TITLES[face] if j==0 else lines[j-1]
		var point:=21 if j==0 else 32
		var pos:=Vector2(-310,[-34,5,44][j])
		draw_string_outline(font,pos,line,HORIZONTAL_ALIGNMENT_CENTER,620,point,6,ink)
		draw_string(font,pos,line,HORIZONTAL_ALIGNMENT_CENTER,620,point,Color(tone if j==0 else Color("f6e9cf"),alpha))
