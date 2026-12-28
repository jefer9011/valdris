extends Node2D
var nebula:ColorRect
var parent_actor
var mist:ShaderMaterial
var motes:Array=[]
var last_impact:=0.
var last_strike:=0.
var rng=RandomNumberGenerator.new()
var moving:=true

func setup(actor):
	parent_actor=actor
	moving=MapRitualDesign.motion_enabled
	rng.seed=212
	nebula=ColorRect.new()
	nebula.size=Vector2(738,684)
	nebula.position=Vector2(-369,-588)
	nebula.mouse_filter=Control.MOUSE_FILTER_IGNORE
	nebula.show_behind_parent=true
	mist=ShaderMaterial.new()
	mist.shader=preload("res://nebulosa212.gdshader")
	nebula.material=mist
	add_child(nebula)

func burst(n:int,body:bool):
	for j in n:
		var a=rng.randf_range(-PI,PI)
		var v=Vector2.from_angle(a)*rng.randf_range(68.,282.)
		var start=Vector2(0,-266)+Vector2.from_angle(a)*rng.randf_range(20,74)
		if not body:
			start.x-=75.
			v.x=-absf(v.x)*2.6
		motes.append([start,v,0.,rng.randf_range(.36,.86),rng.randf_range(1.6,5.8)])

func _process(dt):
	var c=parent_actor
	if not is_instance_valid(c) or not is_instance_valid(c.battle.player_visual):return
	global_position=c.feet()
	var density=smoothstep(.36,.84,c.rise)*(1.-smoothstep(.12,.94,c.retreat))
	visible=density>.001
	if not visible:return
	modulate.a=density
	mist.set_shader_parameter("clock",c.time if moving else 0.)
	mist.set_shader_parameter("life",density)
	mist.set_shader_parameter("force",c.strike)
	mist.set_shader_parameter("impulse",c.impact)
	mist.set_shader_parameter("ward",c.guard)
	if not moving:return
	if c.impact>last_impact+.25:burst(39,true)
	if c.strike>.6 and last_strike<=.6:burst(31,false)
	last_impact=c.impact
	last_strike=c.strike
	for j in range(motes.size()-1,-1,-1):
		var d=motes[j]
		d[2]+=dt
		if d[2]>=d[3]:motes.remove_at(j)
		else:
			d[0]+=d[1]*dt
			d[1]=d[1]*exp(-dt*1.45)+Vector2(0,-71)*dt
	queue_redraw()

func flake(p:Vector2,s:float,a:float,bright:bool,t:float):
	var v=Vector2.from_angle(t)*s
	var u=v.orthogonal()*.58
	if bright:
		draw_circle(p,s*2.4,Color(1,.38,.09,.08*a))
		draw_line(p-v*1.45,p+v*1.45,Color(1,.69,.32,a),1.7,true)
		draw_line(p-u,p+u,Color(1,.92,.56,a),1.3,true)
	else:
		draw_colored_polygon(PackedVector2Array([p-v*1.6,p+u,p+v,p-u*.5]),Color(.034,.008,.044,a))

func _draw():
	if not moving:return
	var t:float=parent_actor.time
	for j in 93:
		var phase=fposmod(j*.417+t*(.09+.012*(j%8)),1.)
		var angle=j*2.399+t*(.42+.03*(j%11))+phase*2.3
		var r=68.+70.*sin(j*1.3)+54.*phase
		var p=Vector2(cos(angle)*r, -42.-phase*411.+sin(angle)*45.)
		p.x-=parent_actor.strike*80.*phase
		flake(p,1.3+j%5*.72,sin(PI*phase)*.94,j%6==0,angle+phase*4.)
	for j in motes.size():
		var d=motes[j]
		var k:float=d[2]/d[3]
		flake(d[0],d[4]*(1.-k*.72),1.-k,j%6==0,k*6.+j)
