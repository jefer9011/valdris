extends RefCounted

const DRESS=preload("res://eco/delantal.png")
const SIEVE=Vector2(.49,.478)
const ARM=[211.,166.,211.,171.]
var hip_lag:=Vector2.ZERO
var dress_vel:=Vector2.ZERO
const BODY=preload("res://eco/miembros.png")
const CROP=preload("res://eco/hali.png")
const PART=[Rect2(105,100,395,885),Rect2(710,49,634,390),Rect2(600,490,108,448),Rect2(838,540,79,384),Rect2(1025,630,125,281),Rect2(1257,630,239,291)]
const BASE=[Vector2(283,960),Vector2(1020,250),Vector2(653,546),Vector2(875,579),Vector2(1120,646),Vector2(1349,647)]
const ITEMS=[Rect2(151,7,293,491),Rect2(614,3,311,504),Rect2(1116,5,258,492),Rect2(74,520,325,501),Rect2(555,512,446,508),Rect2(1197,516,148,491)]
const TIE=[Vector2(302,45),Vector2(790,39),Vector2(1277,36),Vector2(344,1011),Vector2(852,1011),Vector2(1272,516)]
# Trayectorias de la muñeca en coordenadas locales. El codo se resuelve
# a partir del hombro y la muñeca, sin escalar los huesos según la pose.
const WRIST=[Vector2(-121,-62),Vector2(-173,-174),Vector2(-75,-243),Vector2(-139,-275),Vector2(-287,-222),Vector2(-226,-102),Vector2(-155,-57),Vector2(-160,-54),Vector2(-124,-43)]
const PALM=[.24,1.31,2.20,1.06,1.32,.76,.25,.21,1.19]
const LEAN=[Vector2.ZERO,Vector2(-8,8),Vector2(-14,13),Vector2(3,-5),Vector2(-40,23),Vector2(-58,62),Vector2(-61,106),Vector2(-85,139),Vector2(-102,224)]
const TILT=[0.,-.055,-.16,.09,.15,-.08,-.22,-.44,-.66]
const MASS=[.48,.86,1.]
const FLIGHT=[.345,.405,.445]
const HEIGHT=[83.,72.,62.]
var turn:=0.
var brace:=Vector2(112,-42)
var stance:=0.
var fired_at:=[-10.,-10.]
var surco=preload("res://eco/surco.gd").new()
var shoulder:=Vector2.ZERO
var right:=Vector2.ZERO
var support:=Vector2.ZERO
var last_hook:=Vector2.ZERO
var velocity:=Vector2.ZERO
var spin:=0.
var flight_start:=-20.
var release_center:=Vector2.ZERO
var release_angle:=0.
var release_rope:=0.
var tail:=Vector2.ZERO
var landed:=false
var strain:=0.
var strain_speed:=0.
var hand_angle:=.24
var flight:=.35
var was_held:=false
var launched:=false
var time:=0.
var stage:=0.
var delayed:=0.
var load_id:=-1
var drops:Array=[]
var marks:Array=[]
var wet:=[0.,0.]
var next_drop:=0.
var serial:=0
var wrist:=Vector2.ZERO
var elbow:=Vector2.ZERO
var angle:=0.
var tilt:=0.
var lean:=Vector2.ZERO
var tray:=Vector2.ZERO
var lip:=Vector2.ZERO
var hook:=Vector2.ZERO
var end:=Vector2.ZERO
var tip:=Vector2.ZERO
var weight:=0.
var rot:=0.

var ear_pos:=[Vector2(-315,-79),Vector2(-217,-112)]
var ear_base:=[Vector2(-350,-3),Vector2(-246,-4)]
var ear_rot:=[0.,0.]
var ear_scale:=[.29,.38]
var pulse:=[0.,0.]
var target:=Vector2(-820,-167)

var spill:=0.
func choose():
	load_id=(load_id+1)%3
	launched=false
	landed=false
	was_held=false
	weight=0.
	flight=FLIGHT[load_id]

# Intersección de los dos círculos de alcance del brazo.
func joint(a:Vector2,b:Vector2,upper:float,lower:float)->Vector2:
	var axis:=b-a
	var d:=clampf(axis.length(),absf(upper-lower)+.1,upper+lower-.1)
	var off:=(d*d+upper*upper-lower*lower)/(2.*d)
	var h:=sqrt(maxf(0.,upper*upper-off*off))
	var unit:=axis.normalized()
	return a+unit*off+Vector2(unit.y,-unit.x)*h

func lift(dt:float,mass:float):
	var held:=smoothstep(2.05,2.87,stage)
	var length:=lerpf(7.,74.-mass*7.,held)
	if not was_held:
		end=hook+Vector2(0.,length)
		velocity=Vector2.ZERO
		last_hook=hook
		rot=.0
		spin=.0
	was_held=true
	weight=smoothstep(2.09,2.84,stage)
	var n:=clampi(ceili(dt*180.),1,24)
	var h:=dt/n
	# Cuerda con tensión unilateral. El extremo libre conserva su velocidad.
	for i in n:
		var pin:=last_hook.lerp(hook,(i+1.)/n)
		var before:=end
		velocity.y+=1840.*h
		velocity*=exp(-h*(5.6+mass*1.2))
		# La trenza se desliza entre los dedos al salir del agua.
		velocity+=((hook-last_hook)/maxf(dt,.0001)-velocity)*minf(1.,h*19.*(1.-held))
		end+=velocity*h
		var delta:=end-pin
		if delta.length()>length:end=pin+delta.normalized()*length
		end.y=minf(end.y,-9.-weight*[92.,91.,134.][load_id]*cos(rot))
		velocity=((end-before)/maxf(.0001,h)).limit_length(2100.)
		var rest:=atan2(pin.x-end.x,maxf(26.,end.y-pin.y))*(.95-.36*mass)
		spin+=((rest-rot)*(155.-mass*38.)-spin*(18.+mass*2.))*h
		rot+=spin*h
	last_hook=hook
	tail=hook
	tip=end+Vector2(0,weight*[87.,73.,121.][load_id]).rotated(rot)

func projectile():
	var u:=clampf((time-flight_start)/flight,0.,1.)
	var center:=release_center.lerp(target,u)+Vector2(0.,-4.*HEIGHT[load_id]*u*(1.-u))
	rot=release_angle+u*[3.55,2.12,1.57][load_id]
	var arm:=Vector2(0.,[43.5,36.5,60.5][load_id]).rotated(rot)
	end=center-arm
	tip=center+arm
	var trailing:=lerp_angle(release_rope,-.52+1.05*u,smoothstep(.0,.38,u))
	tail=end+Vector2.from_angle(trailing)*lerpf(release_length,81.,smoothstep(0.,.3,u))
	if u<1.:
		if time>=trail_time:
			emit(end.lerp(tail,.6),Vector2(-208.,-49.+u*106.),2.45,false)
			trail_time=time+.022
	else:
		landed=true
		weight=0.
		burst(target,17)
		for i in 6:emit(target,Vector2(-140.+i*68.,-238.+i*51.),3.1,false)

var release_length:=0.
var trail_time:=0.

func value(keys:Array,t:float):
	if t<0.:
		if t>=-1.:return lerp(keys[0],keys[6],-t)
		return lerp(keys[6],keys[7],minf(1.,-t-1.))
	var a:=clampf(t,0.,7.9999)
	var i:=int(a)
	if i<3:
		return cubic(keys[maxi(0,i-1)],keys[i],keys[i+1],keys[mini(3,i+2)],a-i)
	return lerp(keys[i],keys[i+1],a-i)

func cubic(p,a,b,q,u:float):
	return a+.5*u*((b-p)+u*((2.*p-5.*a+4.*b-q)+u*(-p+3.*a-3.*b+q)))


func tick(dt:float,t:float,step:float,hit:float,attack:String,signal_age:float,flashes:Array,active:bool):
	time=t
	stage=step
	delayed=lerpf(delayed,stage,1.-exp(-dt*17.))

	var breath:=sin(2.07*t)+.33*sin(4.1*t+.4)
	var reach:=sin(1.1*t+.65)
	var free:=1.-smoothstep(0.,1.,absf(stage))
	var mass:float=MASS[maxi(0,load_id)]
	var drag:=smoothstep(2.1,2.8,step)*(1.-smoothstep(3.26,3.85,step)) if not launched else 0.
	var draw_back:=smoothstep(3.,3.45,step)*(1.-smoothstep(3.45,4.,step))
	var arm_phase:=step
	if step>=3. and step<=4.:arm_phase=3.+smoothstep(3.47,3.99,step)
	var body_phase:=step
	if step>=3. and step<=4.:body_phase=3.+smoothstep(3.34,3.91,step)
	var pull:=mass*drag*18.
	var recoil:=0.
	if launched:
		var age:=time-flight_start
		recoil=sin(age*15.)*exp(-age*5.)*mass
	var n:=clampi(ceili(dt*150.),1,20)
	var h:=dt/n
	for j in n:
		strain_speed+=((pull-strain)*198.-strain_speed*16.)*h
		strain+=strain_speed*h
	lean=value(LEAN,body_phase)+Vector2(5.*reach+3.*sin(1.86*t)+hit*30.,4.7*breath+hit*9.)
	lean+=Vector2((18.+mass*12.)*draw_back-26.*recoil,strain+14.*mass*draw_back+recoil*17.)
	var gathering:=smoothstep(.03,.72,step)*(1.-smoothstep(.91,1.73,step))
	var idle:=free*(.5+.5*sin(t*1.77+.4))
	var stroke:=smoothstep(.13,.84,idle)
	var forward:=maxf(0.,sin(PI*clampf((step-3.46)/.57,0.,1.)))
	lean+=Vector2(-64.,36.)*gathering+Vector2(-22,13)*stroke
	lean+=Vector2(-22.,-16.)*forward
	# La cadera cede después del hombro. El dobladillo y los pies permanecen en el suelo.
	for j in n:
		dress_vel+=((lean-hip_lag)*88.-dress_vel*14.)*h
		hip_lag+=dress_vel*h
	# Vista de tres cuartos. Al rotar el pecho, el hombro lejano desaparece tras el lino.
	turn=.22*stroke+.54*gathering-.42*draw_back+.77*forward+.15*sin(t*1.83)
	shoulder=Vector2(-30.-11.*turn,-386.+5.*turn)+lean
	right=Vector2(11.-9.*turn,-380.-6.*turn)+lean
	# Carga sobre los nudillos. El apoyo se adelanta durante el barrido.
	stance=sin(PI*smoothstep(.0,.76,step))
	var plant:=smoothstep(.0,.76,step)*(1.-smoothstep(4.56,6.,step))
	brace=Vector2(152.-plant*38.-12.*stroke,-49.-stance*51.-7.*stroke)
	var to_ground:=brace-right
	if to_ground.length()>381.:brace=right+to_ground.normalized()*381.
	support=joint(right,brace,ARM[2],ARM[3])
	wrist=value(WRIST,arm_phase)+Vector2(5.*sin(1.75*t)+hit*17.,(11.*sin(2.14*t-.6)+5.*sin(3.7*t))*free+breath*2.)
	wrist+=Vector2((35.+mass*12.)*draw_back-23.*recoil,strain*1.35+mass*draw_back*15.+recoil*16.)
	if step>=0. and step<=2.:
		wrist=surco.rake(step,load_id)+Vector2(5.*sin(1.75*t)+hit*17.,7.*sin(t*2.2)*free+breath*2.)
	if step<0.:wrist.y-=19.*(1.-smoothstep(.0,1.,-step))
	wrist+=Vector2(-69.,-31.)*stroke+Vector2(-11.,-54.)*forward
	if step>4. and step<5.:
		wrist+=Vector2(-31.,27.)*sin(PI*(step-4.))
	wrist+=Vector2(-17.,-2.)*free
	var high:=smoothstep(1.04,1.98,step)*(1.-smoothstep(3.62,5.12,step))
	var extension:=smoothstep(3.44,3.94,step)*(1.-smoothstep(4.,5.58,step))
	wrist+=Vector2(-26.,-117.)*high+Vector2(-72.,-18.)*extension
	wrist.x-=23.*free
	var delta:=wrist-shoulder
	wrist=shoulder+delta.normalized()*clampf(delta.length(),68.,376.4)
	elbow=joint(shoulder,wrist,ARM[0],ARM[1])
	var aim:float=value(PALM,arm_phase)+.11*sin(2.2*t-.8)-.44*draw_back+.57*recoil
	aim+=stroke*.57-.45*gathering-.41*forward-.16*maxf(0.,1.-absf(step-2.)*3.)
	if step>4. and step<5.2:aim+=.43*sin(PI*(step-4.)/1.2)
	surco.fingers(step,launched,time-flight_start,stroke)
	hand_angle=lerp_angle(hand_angle,aim,1.-exp(-dt*21.))
	angle=hand_angle
	tilt=value(TILT,delayed)+.045*sin(1.76*t-.6)+.017*sin(3.8*t)+hit*.14-.1*draw_back+.093*recoil
	tray=Vector2(-34,-436)+lean+Vector2(3.*sin(2.7*t),3.*sin(2.13*t-.5))
	lip=tray+Vector2(-129,64).rotated(tilt)
	hook=wrist+Vector2(-9,57).rotated(angle)
	fired_at=flashes
	if launched and not landed:
		projectile()
	elif not launched and load_id>=0 and step>2. and step<4.5:
		lift(dt,mass)
	else:
		weight=0.
		was_held=false
	var inv:=attack=="Siega inversa"
	var telling:=inv or attack=="Primer surco"
	for i in 2:
		wet[i]=maxf(0.,wet[i]-dt*1.55)
		var lag:=.0 if (i==1)==inv else .78
		var u:=clampf((fmod(signal_age,2.65)-lag)/.72,0.,1.)
		var flash:=1.-smoothstep(.0,.56,t-flashes[i])
		var cue:=sin(PI*u) if telling and not active else 0.
		pulse[i]=maxf(flash,cue)
		var shock:float=sin((1.-wet[i])*10.)*wet[i]
		ear_rot[i]=.068*sin(t*1.98+i*2.)-.26*cue+.25*flash+.20*shock+.12*wet[i]+.29*gathering*float(i)
		var open:=smoothstep(0.,.48,signal_age)
		ear_scale[i]=(.439 if i else .339)*(1.-.13*flash-.105*wet[i])*(.79+.21*(open if telling else 1.-open))
		ear_pos[i]=ear_base[i]+(Vector2(-151,-373) if i else Vector2(-127,-379))*ear_scale[i]+Vector2(ear_rot[i]*310.*ear_scale[i],0.)
	surco.tick(dt,self)
	spill=maxf(0.,1.-absf(step-7.)) if step>=0. else maxf(0.,-step-1.)
	if t>=next_drop and stage<7.9:
		next_drop=t+(.046 if spill>.2 or weight>.1 else .42+.31*(.5+.5*sin(serial*3.7)))
		var spout:=tip if weight>.2 else lip+Vector2(-spill*12.,18.+spill*66.)
		emit(spout,Vector2(-17.+27.*sin(serial*2.4)-spill*89.,47.+spill*95.),3.+spill*2.,false)
	update_drops(dt)


func emit(p:Vector2,v:Vector2,r:float,child:bool):
	if drops.size()>=85:return
	serial+=1
	drops.append({"p":p,"v":v,"r":r,"small":child,"floor":-2.+sin(serial*1.95)*4.,"ttl":1.35})

func burst(p:Vector2,amount:int):
	for i in amount:
		var angle_i:=i*2.39996+time*2.
		emit(p,Vector2(sin(angle_i)*(75.+i*8.),-64.-absf(cos(angle_i))*153.),1.2+(i%4)*.54,true)

func cut(echo:bool,wide:bool):
	var p:=Vector2(ear_pos[int(wide)]) if echo else tip
	if not echo:
		launched=true
		landed=false
		flight=FLIGHT[load_id]
		flight_start=time
		weight=1.
		release_center=(end+tip)*.5
		release_angle=rot
		release_rope=(hook-end).angle()
		release_length=hook.distance_to(end)
	burst(p,13)
	if echo:
		wet[int(wide)]=1.
		wet[int(not wide)]=.52

func update_drops(dt:float):
	for j in range(marks.size()-1,-1,-1):
		marks[j].age+=dt
		if marks[j].age>=1.45:marks.remove_at(j)
	for j in range(drops.size()-1,-1,-1):
		var d:Dictionary=drops[j]
		var old:Vector2=d.p
		d.ttl-=dt
		d.v.y+=1010.*dt
		d.p+=d.v*dt
		if d.ttl<=0.:
			drops.remove_at(j)
			continue
		if not d.small:
			for i in 2:
				if Geometry2D.get_closest_point_to_segment(ear_pos[i],old,d.p).distance_to(ear_pos[i])<29.:
					wet[i]=1.
					d.small=true
					d.v=Vector2(36.*sin(serial),85.)
					burst(d.p,4)
					break
		if d.p.y>=d.floor:
			var pos:=Vector2(d.p.x,d.floor)
			if not d.small:burst(pos,5)
			if not d.small or serial%4==0:
				if marks.size()>=24:marks.pop_front()
				marks.append({"p":pos,"age":.0,"r":d.r*4.})
			for i in 2:
				if absf(ear_base[i].x-pos.x)<35.:wet[i]=maxf(.52,wet[i])

			drops.remove_at(j)

func piece(c:Node2D,origin:Vector2,idx:int,p:Vector2,ang:float,k:Vector2,tint:Color,prop:bool=false):
	var rect:Rect2=ITEMS[idx] if prop else PART[idx]
	var base:Vector2=TIE[idx] if prop else BASE[idx]
	c.draw_set_transform(origin+p,ang,k)
	c.draw_texture_rect_region(CROP if prop else BODY,Rect2(rect.position-base,rect.size),rect,tint)
	c.draw_set_transform(Vector2.ZERO)

func bone(c:Node2D,o:Vector2,idx:int,a:Vector2,b:Vector2,tint:Color,width:=1.):
	var d:=b-a
	piece(c,o,idx,a,d.angle()-PI*.5,Vector2((.374 if idx==2 else .383)*width,d.length()/(347. if idx==2 else 325.)),tint)

func thread(c:Node2D,a:Vector2,b:Vector2,width:float,opacity:float):
	var curve:=PackedVector2Array()
	for i in 10:
		var u:=i/9.
		curve.append(a.lerp(b,u)+Vector2(sin(PI*u)*3.*sin(time*5.+u),0.))
	c.draw_polyline(curve,Color("16120f",opacity),width,true)
	c.draw_polyline(curve,Color("baa779",opacity*.78),.86,true)

# El cuerpo conserva los pliegues de la pintura. El delantal sigue el giro de la pelvis.
func fabric(y:float)->Vector2:
	var u:=clampf((1994.-y)/1840.,0.,1.)
	var influence:=smoothstep(.10,.97,u)
	var lower:=sin(PI*u)*smoothstep(.11,.43,u)
	var offset:=lean*influence+(hip_lag-lean)*lower*.49
	offset.x+=lower*(4.*sin(time*2.74+u*3.7)+turn*7.)
	offset.y+=lower*2.6*sin(time*2.1-3.*u)
	return Vector2(-400.*.249,(y-1994.)*.207)+offset

func draw_dress(c:Node2D,o:Vector2,tint:Color):
	const COUNT=24
	var h:=2042./COUNT
	var a:=fabric(0.)
	for i in COUNT:
		var b:=fabric((i+1)*h)
		c.draw_set_transform_matrix(Transform2D(Vector2(.249,0.),(b-a)/h,o+a))
		c.draw_texture_rect_region(DRESS,Rect2(0.,0.,770.,h+1.),Rect2(0.,h*i,770.,h+1.),tint)
		a=b
	c.draw_set_transform(Vector2.ZERO)

func rim(c:Node2D,o:Vector2,opacity:float):
	var edge:=PackedVector2Array([Vector2(10,295),Vector2(40,299),Vector2(50,321),Vector2(77,334),Vector2(129,333),Vector2(207,315),Vector2(287,288),Vector2(378,250),Vector2(420,226),Vector2(420,390),Vector2(10,390)])
	var uv:=PackedVector2Array()
	for j in edge.size():
		var at:=edge[j]+Vector2(710,48)
		uv.append(at/BODY.get_size())
		edge[j]=o+tray+((at-BASE[1])*SIEVE).rotated(tilt)
	c.draw_colored_polygon(edge,Color(1,1,1,opacity),uv,BODY)

func draw(c:Node2D,o:Vector2,opacity:float):
	var white:=Color(1.,1.,1.,opacity)
	# Una única sombra de contacto con borde suave.
	c.draw_set_transform(o+Vector2(2,1),0.,Vector2(1.,.094))
	for i in 13:
		c.draw_circle(Vector2.ZERO,166.-i*9.,Color("160e0c",.075*opacity),true,-1.,true)
	c.draw_set_transform(Vector2.ZERO)
	for m in marks:
		var age:float=m.age
		var a:=opacity*(1.-smoothstep(.36,1.45,age))
		c.draw_set_transform(o+m.p,0.,Vector2(1.,.19))
		c.draw_circle(Vector2.ZERO,m.r*(1.+age*.5),Color("151418",.7*a))
		if age<.55:c.draw_arc(Vector2.ZERO,m.r*(.5+age*3.),.25,4.9,22,Color("e7c78c",a*(.7-age)),1.9,true)
		c.draw_set_transform(Vector2.ZERO)
	surco.field(c,o,self,0,opacity)
	for i in 2:
		var tint:=Color(1.,.94,.84,opacity).lerp(Color(1.72,1.45,1.05,opacity),pulse[i])
		if i==1:surco.mouth(c,o+ear_base[i],self,tint)
		else:surco.stalk(c,o+ear_base[i],CROP,ITEMS[i+3],TIE[i+3],ear_scale[i],ear_rot[i],tint)
		if wet[i]>.05:
			var pos:Vector2=o+ear_pos[i]
			thread(c,pos,pos+Vector2(1.,20.*(1.-wet[i])+4.),2.6,opacity*wet[i])
		if pulse[i]>.1:
			for j in 6:
				var u:=fposmod(time*1.25+j*.37,1.)
				var p:Vector2=o+ear_pos[i]+Vector2(sin(7.*j+time)*25.-18.*u,-u*57.)
				c.draw_line(p,p+Vector2(2.,5.),Color("ffe49d",opacity*pulse[i]*sin(PI*u)),1.65,true)
	surco.field(c,o,self,1,opacity)
	# El brazo que siega está en el plano alejado, incluida la mano.
	var shade:=Color(.66,.65,.70,opacity)
	var reflected:=Color(.80,.79,.81,opacity)
	bone(c,o,2,shoulder,elbow,shade,.98)
	bone(c,o,3,elbow,wrist,reflected,1.01)
	var dip:=smoothstep(1.47,1.75,stage)*(1.-smoothstep(2.36,2.62,stage))
	var hand_size:=1.15 if surco.palm==4 else 1.06
	if dip<.999:surco.hand(c,o,wrist,angle,surco.palm,opacity,hand_size,reflected)
	draw_dress(c,o,white)
	bone(c,o,2,right,support,white,1.25)
	bone(c,o,3,support,brace,white,1.18)
	if stance>.46:
		surco.hand(c,o,brace,.085,1 if stance>.78 else 2,opacity,.82)
	else:
		piece(c,o,5,brace,-.12+.13*stance,Vector2(.429,.193+.039*stance),white)
	piece(c,o,1,tray,tilt,SIEVE,white)
	# Dentro del cuenco solo los dedos pasan por encima del agua.
	if dip>.001:
		surco.hand(c,o,wrist,angle,surco.palm,opacity*dip,hand_size,reflected)
		rim(c,o,opacity)
	var sheen:=o+tray
	var glint:=11.+7.*sin(time*2.4)+weight*11.
	c.draw_line(sheen-Vector2(glint,0.),sheen+Vector2(glint,0.),Color("fff4c4",opacity*.69),1.3,true)
	var scoop:=maxf(0.,1.-absf(stage-2.)*3.)
	if scoop>.01:
		var surf:=o+hook
		c.draw_set_transform(surf,-.24,Vector2(1.,.23))
		c.draw_arc(Vector2.ZERO,27.-scoop*14.,0.,TAU,27,Color("ffecad",.83*scoop*opacity),1.9,true)
		c.draw_set_transform(Vector2.ZERO)
	if weight>.02 and stage<3.35:
		thread(c,o+lip,o+hook,4.*weight,.9*opacity*weight)
	var length:=12.+15.*(.5+.5*sin(time*4.2))+spill*minf(90.,-lip.y)
	thread(c,o+lip,o+lip+Vector2(-spill*12.,length),3.3+spill*4.,opacity*.92)
	if weight>.015 and load_id>=0:
		var axis:=end-tail
		var size:float=[.22,.244,.31][load_id]*weight
		if axis.length()>1.:
			piece(c,o,5,tail,axis.angle()-PI*.5,Vector2(.195*weight,axis.length()/480.),white,true)
		piece(c,o,load_id,end,rot,Vector2.ONE*size,white,true)
		if weight>.35 and not launched:
			thread(c,o+tip,o+tip+Vector2(-2.,14.+7.*sin(time*13.)),2.5,opacity*.87)

	surco.husks(c,o,opacity)
	for d in drops:
		var dir:Vector2=d.v.normalized()
		var a:=opacity*clampf(d.ttl*6.,0.,1.)
		var p:Vector2=o+d.p
		var tail:=p-dir*minf(19.,d.v.length()*.028)
		c.draw_line(tail,p,Color("121317",a),d.r*1.28,true)
		c.draw_circle(tail,d.r*.64,Color("121317",a),true,-1.,true)
		c.draw_circle(p,d.r,Color("161416",a),true,-1.,true)
		c.draw_line(tail+Vector2.LEFT,p+Vector2.LEFT,Color("d3bb82",a*.72),1.1,true)
		c.draw_circle(p+Vector2(-.6,1.),.85,Color("fff1c3",a*.8))
