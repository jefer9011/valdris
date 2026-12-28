extends RefCounted
const ATLAS=preload("res://eco/siega.png")
const CELLS=[
	Rect2(102,9,222,400),Rect2(448,9,268,412),Rect2(841,8,378,414),
	Rect2(73,429,256,357),Rect2(511,429,199,345),Rect2(839,429,287,356),
	Rect2(6,928,410,311),Rect2(425,791,374,453),Rect2(816,794,432,451)]
const PINS=[
	Vector2(237,28),Vector2(638,28),Vector2(1038,28),
	Vector2(244,449),Vector2(629,449),Vector2(1051,449),
	Vector2(211,1215),Vector2(594,1226),Vector2(1016,1228)]
# Grupo, textura, distancia al tallo principal, altura, inclinación, luz y plano.
const PLANTS=[
	[0,6,-35,62,-.22,.52,0],[0,7,-14,101,-.13,.66,0],
	[0,8,11,91,.32,.60,0],[0,7,33,71,.48,.59,0],
	[1,8,-36,116,-.23,.60,0],[1,7,9,108,.13,.55,0],
	[1,8,26,137,.37,.69,0],[1,6,50,69,.46,.64,0],
	[0,6,22,46,-.24,.78,1],[0,6,-24,35,.21,.81,1],
	[1,6,-16,59,-.19,.66,1],[1,8,23,68,.32,.72,1],
	[1,6,56,38,.65,.65,1]]
var stems:Array[float]=[]
var speeds:Array[float]=[]
var seeds:Array=[]
var brush:=0.
var ready:=true
var age:=0.
var palm:=0
var hits:=[-5.,-5.]
func _init():
	stems.resize(PLANTS.size())
	speeds.resize(PLANTS.size())

func hand(c:Node2D,o:Vector2,p:Vector2,angle:float,frame:int,opacity:float,sz:=1.,shade:=Color.WHITE):
	var a:Rect2=CELLS[frame]
	var pin:Vector2=PINS[frame]
	c.draw_set_transform(o+p,angle,Vector2(.226,.197)*sz)
	c.draw_texture_rect_region(ATLAS,Rect2(a.position-pin,a.size),a,Color(.95*shade.r,.94*shade.g,.90*shade.b,opacity))
	c.draw_set_transform(Vector2.ZERO)

func rake(phase:float,state:int)->Vector2:
	# Abrir los dedos, atravesar la mies, enganchar y levantar la muñeca.
	var a:=smoothstep(.0,.69,phase)
	var b:=smoothstep(.72,1.24,phase)
	var d:=smoothstep(1.18,2.,phase)
	var low:=Vector2(-263.,-124.)
	if state==1:low=Vector2(-232.,-170.)
	if state==2:low=Vector2(-279.,-153.)
	var start:=Vector2(-122,-81)
	var pull:=Vector2(-203,-196)
	if state==1:pull=Vector2(-170,-151)
	if state==2:pull=Vector2(-230,-224)
	var p:=start.lerp(low,a)+Vector2(0.,-47.*sin(PI*a))
	p=p.lerp(pull,b)+Vector2(-19.,9.)*sin(b*PI)
	return p.lerp(Vector2(-75,-243),d)+Vector2(-6.,-23.)*sin(d*PI)

func fingers(phase:float,flying:bool,age_air:float,still:float):
	if absf(phase)<.01:
		palm=0
		if still>.28:palm=1
		if still>.74:palm=2
		if still>.91:palm=3
	elif phase<0.:
		palm=2 if phase<-.54 else 1
	elif phase<.17:palm=1
	elif phase<.86:palm=2
	elif phase<1.26:palm=3
	elif phase<1.58:palm=5
	elif phase<2.1:palm=1
	elif phase<2.34:palm=3
	elif phase<4.01 and not flying:palm=4
	elif phase<5.4:
		palm=5 if age_air<.09 else (2 if age_air<.29 else 1)
	elif phase<6.22:palm=3
	else:palm=2

func thresh(p:Vector2,n:int,direction:float,force:float):
	for i in n:
		if seeds.size()>=72:break
		var ph:=i*2.39996+age*4.7
		var speed:=Vector2(direction*(53.+41.*sin(ph)),-63.-111.*absf(cos(ph*.8)))*force
		seeds.append([p+Vector2(14.*sin(ph),12.*cos(ph)),speed,0.,ph,.46+.37*absf(sin(ph))])

func tick(dt:float,r):
	age=r.time
	var since_heavy:float=r.time-r.fired_at[1]
	var gape:float=-.107+.033*sin(age*2.7)+.31*r.pulse[1]
	if since_heavy<.22:gape=-.185
	elif since_heavy<.63:gape=-.04
	if r.stage>.3 and r.stage<1.2:gape+=.19*float(r.load_id==2)
	var slices:=clampi(ceili(dt*120.),1,16)
	for j in slices:
		var elapsed:=dt/slices
		jaw_rate+=((gape-jaw_open)*345.-jaw_rate*21.)*elapsed
		jaw_open+=jaw_rate*elapsed
	var p:Vector2=r.wrist+Vector2(-9,60).rotated(r.angle)
	var stroke:float=smoothstep(.27,.64,r.stage)*(1.-smoothstep(.94,1.25,r.stage))
	brush=stroke
	if r.stage<.1:ready=true
	if stroke>.63 and ready:
		ready=false
		thresh(p,16,1.,1.24)
	for i in 2:
		if hits[i]!=r.fired_at[i]:
			hits[i]=r.fired_at[i]
			if hits[i]>0.:thresh(r.ear_pos[i],22,-1.,1.34)
	for j in PLANTS.size():
		var info:Array=PLANTS[j]
		var g:int=info[0]
		var x:float=r.ear_base[g].x+info[2]
		var phase:=age*2.27+x*.012+float(j)*.53
		var breeze:=.048*sin(phase)+.034*sin(phase*1.7+.78)
		var touch:=clampf(1.-absf(p.x-x)/116.,0.,1.)*stroke
		var delay:float=(x+400.)*.00074
		var since:float=age-hits[g]-delay
		var whip:=sin(clampf(since/.34,0.,1.)*PI)*.67
		var lead:float=r.pulse[g]*(.125+.066*sin(j))
		var desired:float=breeze-whip-lead+.53*touch+.15*r.wet[g]
		var n:=clampi(ceili(dt*100.),1,10)
		var h:=dt/n
		for k in n:
			speeds[j]+=((desired-stems[j])*(151.+12.*(j%6))-speeds[j]*10.)*h
			stems[j]+=speeds[j]*h
	for i in range(seeds.size()-1,-1,-1):
		var seed:Array=seeds[i]
		seed[2]+=dt
		seed[1].y+=dt*412.
		seed[0]+=seed[1]*dt
		if seed[2]>=seed[4] or seed[0].y>1.:seeds.remove_at(i)

# La curvatura se concentra arriba. Cada tramo comparte los bordes con sus vecinos.
func stalk(c:Node2D,o:Vector2,texture:Texture2D,rect:Rect2,pin:Vector2,factor:float,bend:float,tint:Color,stretch:float=1.):
	var top:float=rect.position.y-pin.y
	var bottom:float=rect.end.y-pin.y
	var height:=maxf(1.,-top)
	var left:=rect.position.x-pin.x
	var n:=9
	for j in n:
		var y0:=lerpf(top,bottom,j/float(n))
		var y1:=lerpf(top,bottom,(j+1.)/n)
		var x0:=bend*y0*y0/height
		var x1:=bend*y1*y1/height
		var dx:=(x1-x0)/(y1-y0)
		c.draw_set_transform_matrix(Transform2D(Vector2(factor,0.),Vector2(dx*factor,factor*stretch),o+Vector2(x0,y0*stretch)*factor))
		c.draw_texture_rect_region(texture,Rect2(left,0.,rect.size.x,y1-y0+.65),Rect2(rect.position.x,pin.y+y0,rect.size.x,y1-y0+.65),tint)
	c.draw_set_transform(Vector2.ZERO)

func field(c:Node2D,o:Vector2,r,layer:int,opacity:float):
	for j in PLANTS.size():
		var info:Array=PLANTS[j]
		if info[6]!=layer:continue
		var i:int=info[0]
		var k:int=info[1]
		var pin:Vector2=PINS[k]
		var rect:Rect2=CELLS[k]
		var light:float=info[5]*(1.23+.23*r.pulse[i])
		var tint:=Color(light,light*.95,light*.88,opacity)
		var root:Vector2=o+r.ear_base[i]+Vector2(info[2],layer*4.-1.6+2.*sin(j*5.))
		var size:float=info[3]*1.09/(pin.y-rect.position.y)
		var scale_y:float=1.-.12*absf(stems[j])-.14*brush*float(i)
		stalk(c,root,ATLAS,rect,pin,size,info[4]+stems[j],tint,scale_y)

func husks(c:Node2D,o:Vector2,opacity:float):
	for seed in seeds:
		var u:float=seed[2]/seed[4]
		var a:=sin(PI*u)*opacity
		var p:Vector2=o+seed[0]
		var d:=Vector2.from_angle(seed[3]+seed[2]*8.)
		c.draw_line(p-2.*d,p+2.*d,Color("5e351a",a),3.1,true)
		c.draw_line(p-d,p+3.*d,Color("efbe72",a),1.8,true)
		c.draw_line(p+2.*d,p+7.*d,Color("ffdb98",a*.8),.7,true)

# Una mandíbula articulada en la unión de las dos hileras de granos.
# Los vértices se indican en coordenadas del detalle de 720 × 750.
const SPLIT=[Vector2(22.5,271),Vector2(139,246),Vector2(197,228),
	Vector2(231,213),Vector2(254,199),Vector2(284,184),Vector2(314,172),
	Vector2(339,160),Vector2(364,140),Vector2(399,192),Vector2(335,274),
	Vector2(279,345),Vector2(227,435),Vector2(22.5,439)]
var jaw_open:=.0
var jaw_rate:=.0
var jaw_sets:=[]
func jaw_init():
	var jaw:=PackedVector2Array(SPLIT)
	var rest:=PackedVector2Array([Vector2(22.5,0)])
	rest.append_array(jaw)
	rest.append_array(PackedVector2Array([Vector2(22.5,762),Vector2(691.5,762),Vector2(691.5,0)]))
	for poly in [rest,jaw]:
		var tex:=PackedVector2Array()
		var local_pts:=PackedVector2Array()
		for p in poly:
			var pixel:Vector2=Vector2(540,512)+p/1.5
			tex.append(pixel/Vector2(1536,1024))
			local_pts.append(pixel-Vector2(852,1011))
		jaw_sets.append([local_pts,tex])

func jaw_point(p:Vector2,bend:float,move:bool)->Vector2:
	var hinge:=Vector2(-69.33,-405.67)
	if move:p=hinge+(p-hinge).rotated(-jaw_open)
	return p+Vector2(bend*p.y*p.y/499.,0.)

func mouth(c:Node2D,o:Vector2,r,tint:Color):
	var k:float=r.ear_scale[1]
	var bend:float=r.ear_rot[1]
	if jaw_sets.is_empty():jaw_init()
	for i in 2:
		var poly:=PackedVector2Array()
		for pt in jaw_sets[i][0]:
			poly.append(o+jaw_point(pt,bend,i==1)*k)
		c.draw_colored_polygon(poly,tint,jaw_sets[i][1],r.CROP)
	if jaw_open>.06:
		var a:=o+jaw_point(Vector2(-168,-371),bend,false)*k
		var b:=o+jaw_point(Vector2(-161,-343),bend,true)*k
		c.draw_line(a,b,Color("dcc784",tint.a*.73),1.,true)
		c.draw_circle(b,1.65,Color("f0dca4",tint.a*.88),true,-1.,true)
