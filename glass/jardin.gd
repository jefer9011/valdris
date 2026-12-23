extends Node2D
var owner_glass
var lights:=Vector3.ONE
var night:=0.
var lamp_rate:=Vector3.ZERO
var presence:=0.
var retreat:=0.
var illumination:=0.
var tremor:=0.
var t:=0.
var mat:=ShaderMaterial.new()
const HOUSES=[Vector2(751,503),Vector2(890,494),Vector2(1001,431),Vector2(952,399)]
var release_time:=-1.
# Independent from combat and deck RNG. Position, depth and twist settle at new resting poses.
var shade_rng:=RandomNumberGenerator.new()
var gesture_due:=0.
var last_index:=-1
var last_shards:=0
var poses:Array[Vector3]=[]
var targets:Array[Vector3]=[]
var speeds:Array[Vector3]=[]
var tails:Array[Vector3]=[]
var rates:Array[float]=[]
const PARAMS=[&"left_pose",&"centre_pose",&"right_pose"]
const TRAILS=[&"left_tail",&"centre_tail",&"right_tail"]
func init_shades():
	shade_rng.randomize()
	gesture_due=shade_rng.randf_range(.65,2.7)
	for i in 3:
		poses.append(Vector3.ZERO)
		targets.append(Vector3.ZERO)
		tails.append(Vector3.ZERO)
		speeds.append(Vector3.ZERO)
		rates.append(4.)
func animate_shades(dt:float,shards:int):
	if release_time>=0.:return
	var startled:=shards>last_shards and shade_rng.randf()<.55
	last_shards=shards
	if t>=gesture_due or startled:
		var i:=shade_rng.randi_range(0,2)
		if i==last_index and shade_rng.randf()<.78:i=(i+shade_rng.randi_range(1,2))%3
		last_index=i
		var r:=shade_rng.randf_range(.38,1.)
		var dest:=Vector3(shade_rng.randf_range(-1.,1.),shade_rng.randf_range(-1.,1.),shade_rng.randf_range(-1.,1.))*r
		if startled:
			dest.y=lerpf(poses[i].y,-.52,.52)
			dest.z*=.35
		targets[i]=dest
		rates[i]=shade_rng.randf_range(3.1,3.65) if startled else shade_rng.randf_range(1.4,2.35)
		gesture_due=t+shade_rng.randf_range(1.8,5.9)
		if shade_rng.randf()<.19:gesture_due=t+shade_rng.randf_range(.38,.94)
	for i in 3:
		var remain:=minf(dt,.1)
		while remain>0.:
			var h:=minf(remain,.016)
			var k:=rates[i]
			speeds[i]+=((targets[i]-poses[i])*k*k-2.08*k*speeds[i])*h
			speeds[i]=speeds[i].limit_length(.54)
			poses[i]+=speeds[i]*h
			tails[i]+=(poses[i]-tails[i])*(2.15*h)
			remain-=h
		mat.set_shader_parameter(PARAMS[i],poses[i])
		mat.set_shader_parameter(TRAILS[i],tails[i])

func install(bg,actor):
	init_shades()
	owner_glass=actor
	mat.shader=load("res://glass/invernadero.gdshader")
	bg.material=mat
	bg.add_child(self)
	mat.set_shader_parameter("spirits",actor.texture("luto"))
func _process(dt):
	if not is_instance_valid(owner_glass):
		set_process(false)
		return
	scale=get_parent().size/Vector2(1672,941)
	dt=minf(dt,.05)
	t+=dt
	var a=owner_glass
	if a.fallen:
		release_time=maxf(0.,release_time)+dt
		mat.set_shader_parameter("release_time",release_time)
	animate_shades(dt,a.shards())
	var lost:int=3 if release_time>1.13 else a.panes()
	for i in 3:
		var j:int=[0,2,1][i]
		var target:=0. if lost>i else 1.
		var k:float=([6.1,5.3,4.9] if lost>i else [2.8,2.25,1.9])[i]
		var diff:=lights[j]-target
		var velocity:=lamp_rate[j]+k*diff
		lights[j]=target+(diff+velocity*dt)*exp(-k*dt)
		lamp_rate[j]=(lamp_rate[j]-k*velocity*dt)*exp(-k*dt)
	night=move_toward(night,1. if release_time>1.1 else 0.,dt*1.9)
	var threat:float=1. if not a.fallen and (a.pending_shadow or a.shards()>=2 or (a.actions_taken+1)%3==0) else 0.
	presence=lerpf(presence,threat,1.-exp(-dt*2.9))
	retreat=lerpf(retreat,maxf(0.,a.surge),1.-exp(-dt*(6. if a.surge>=0. else 2.3)))
	illumination=lerpf(illumination,a.charging,1.-exp(-dt*4.))
	tremor=lerpf(tremor,maxf(0.,1.-(a.clock-a.warning)*2.5),1.-exp(-dt*6.))
	mat.set_shader_parameter("omen",presence)
	mat.set_shader_parameter("surge",retreat)
	mat.set_shader_parameter("seconds",t)
	mat.set_shader_parameter("light",lights)
	mat.set_shader_parameter("night",night)
	mat.set_shader_parameter("shock",tremor)
	mat.set_shader_parameter("charge",illumination)
	queue_redraw()
func glow(p:Vector2,b:float,s:float):
	for k in 14:
		draw_circle(p,(31.-2.*k)*s,Color(1.,.56,.18,.048*b*(.2+k*.12)))
	draw_rect(Rect2(p-Vector2(1.8,3.6)*s,Vector2(3.6,7.2)*s),Color(1.,.91,.56,b))
func pendant(x:float,length:float,i:int):
	var a:=sin(t*(.71+i*.08)+i*5.)*.044+night*.03
	var tip:=Vector2(x,0)+Vector2(0,length).rotated(a)
	draw_line(Vector2(x,0),tip,Color("241910"),2.,true)
	for j in range(0,int(length),9):
		draw_line(Vector2(x,0)+Vector2(0,j).rotated(a),Vector2(x,0)+Vector2(0,j+3).rotated(a),Color(.92,.66,.34,.7),1.,true)
	draw_set_transform(tip,a,Vector2(.74+.24*sin(t*1.4+i),1.)*(.75+.1*i))
	var rim:=Color(.76,.58,.34,.86)
	draw_arc(Vector2(0,3),4.,0.,TAU,12,rim,1.,true)
	var path:=PackedVector2Array([Vector2(0,7),Vector2(-7,14),Vector2(-4,25),Vector2(-14,33),Vector2(-9,42),Vector2(-16,74),Vector2(0,88),Vector2(13,70),Vector2(7,45),Vector2(13,31),Vector2(4,25),Vector2(7,14),Vector2(0,7)])
	draw_colored_polygon(path,Color(.04,.16,.19,.68))
	draw_polyline(path,rim,1.1,true)
	draw_colored_polygon(PackedVector2Array([path[3],path[6],path[8]]),Color(.62,.95,.95,.26+.17*sin(2.*t+i)))
	draw_line(path[9],path[6],Color(1.,.88,.58,.6),1.,true)
	glow(Vector2(0,36),(.68+.28*sin(2.*t+i))*(1.-night),.54)
	draw_set_transform(Vector2.ZERO)
func _draw():
	fracture()
	for i in 4:
		var power:float=lights[[0,2,1][i]] if i<3 else 1.
		var p:Vector2=HOUSES[i]
		var b:=power*(.89+.055*sin(t*2.1+i)+.035*sin(t*3.14+i*7.))
		glow(p,b,1.)
		for j in 12:
			var u:=Vector2(p.x+sin(t*1.6+j*7.+i)*5,568+j*6+i*2)
			draw_line(u,u+Vector2(4+sin(j+t)*4,0),Color(1,.62,.19,b*.36*(1.-j/12.)),1.4,true)
	pendant(352,107,0)
	pendant(406,206,1)
	pendant(1320,98,2)
	pendant(1586,271,3)
	for i in 18:
		var f:=fposmod(t*(.045+.012*sin(i*3.))+i*.618,1.)
		var p:=Vector2(75+fmod(i*311.,1510.)+sin(f*9.+i)*30+55*f,42+530*f)
		var dir:=Vector2.from_angle(t*1.3+i)*5
		var side:=dir.orthogonal()*maxf(.10,absf(sin(i+t*2.1))*.45)
		draw_colored_polygon(PackedVector2Array([p-dir,p+side,p+dir,p-side*.48]),Color(.63,.18,.055,.78*sin(f*PI)))

func fracture():
	var a=owner_glass
	if not is_instance_valid(a) or a.fallen:return
	var points:=[Vector2(530,234),Vector2(1135,249),Vector2(834,195),Vector2(1031,444)]
	for i in a.panes():
		var elapsed:float=a.clock-a.fracture_times[i]
		var origin:Vector2=points[i]
		var flash:=1.-smoothstep(0.,.65,elapsed)
		for j in 6:
			var angle:float=j*TAU/6.+i*.72
			var cursor:=origin
			for k in 7:
				var u:=smoothstep(.037*k,.037*k+.055,elapsed)
				if u<=0.:break
				var next:=cursor+Vector2.from_angle(angle+.42*sin(j*14.+k*4.)) * Vector2(10,18)*u
				draw_line(cursor,next,Color(.045,.026,.046,.84),2.6,true)
				draw_line(cursor+Vector2.ONE,next+Vector2.ONE,Color(.98,.79,.51,.34+.62*flash),1.,true)
				if k==3:draw_line(cursor,cursor+Vector2.from_angle(angle+.66)*24.,Color(.76,.8,.69,.58),1.,true)
				cursor=next
		if flash>0.:glow(origin,flash,2.2)
	if presence>.01:
		var p:=Vector2(1135,249)
		var pulse:=presence*(.52+.18*sin(t*1.9))
		for j in 12:
			var d:=Vector2.from_angle(j*2.4+t*.37)
			var f:=fposmod(t*.54+j*.383,1.)
			draw_circle(p+d*(13.+67.*f),1.9,Color(1.,.78,.41,sin(PI*f)*.76*presence))
		glow(p,pulse,1.1)
