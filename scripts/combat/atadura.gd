extends "res://scripts/combat/mies.gd"
## Los tallos permanecen en la tierra. El avance de Clea abre el haz sin arrastrarlo.
var growth:=0.
var release:=1.
var held:=false
var germinated:=false
var casting:=false

func attach(actor):
	farm=actor
	foreground=true
	z_index=6
	held=farm.bound>0
	growth=1. if held else 0.

func cue(stream:AudioStream,db:float,pitch:float):
	var voice:=AudioStreamPlayer.new()
	voice.stream=stream
	voice.bus=AudioManager.mix162.CLEA
	voice.volume_db=db
	voice.pitch_scale=pitch
	add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()

func _process(dt:float):
	var active:bool=farm.living(0) and farm.battle.player_current_health>0
	casting=active and farm.clip=="atar"
	var rooted:bool=active and farm.bound>0
	if casting and farm.age>.65 and not germinated:
		germinated=true
		cue(preload("res://audio/trigo/gesto31.wav"),-10,1.27)
		if farm.dark>.4:cue(preload("res://audio/v162/piano3.wav"),-14,.79)
	if not casting:germinated=false
	if held and not rooted:
		release=0.
		cue(preload("res://audio/v162/papel1.wav"),-8,.66)
	held=rooted
	if not casting and not held and growth<=0 and release>=1:return
	release=minf(1.,release+dt*1.45)
	if casting and farm.age<1.17:
		growth=smoothstep(.67,1.17,farm.age)
	else:
		growth=move_toward(growth,1. if rooted else 0.,dt*2.35)
	queue_redraw()

func _draw():
	var clea=farm.battle.player_visual.clea
	var foot:Vector2=to_local(clea.global_position)
	var time:float=farm.clock
	var dark:float=farm.dark
	var gold:=Color("f2bc5c").lerp(Color("bc8c78"),dark)
	var ink:=Color("633317").lerp(Color("160e20"),dark)
	var wind:=sin(time*3.)*6.
	if casting:
		for i in 56:
			var u:=i/55.
			var phase:float=farm.age-.29-.47*u
			if phase<0 or phase>.44:continue
			var pulse:=sin(phase*PI/.44)
			var base:Vector2=farm.feet().lerp(foot,u)+Vector2(8*sin(i*17.),12*cos(i*1.7))
			stalk(base,pulse*(71+29*sin(i*2.3)),-pulse*48,Color(gold,pulse*.9),1.55)
			draw_line(base,base+Vector2(-27,-9),Color(ink,pulse*.7),4,true)
	if growth>.01:
		var tight:=1.-smoothstep(8.,130.,absf(clea.follow.x))
		for i in 25:
			var side:=1. if i%2 else -1.
			var u:=fmod(i*.618,1.)
			var base:=foot+Vector2(side*(26.+u*136.),sin(i*2.2)*11.)
			var h:float=growth*(54.+99.*u+37.*sin(i*8.2))*(.64+.36*tight)
			var bend:=side*(u*54.-33.)*growth+wind+8.*sin(time*2.+i)
			var tone:=ink.lerp(gold,.28+.26*sin(i*2.)+.23*u)
			stalk(base,h,bend,Color(tone,growth*.86),1.6)
		for i in 8:
			var path:=PackedVector2Array()
			var side:=1. if i%2 else -1.
			var high:float=(101.+i*13.+22.*sin(i*13.))*(.39+.61*tight)
			var root:=side*(44.+83.*fmod(.618*i+.32,1.))
			var bend:=sin(i*19.2)*32.
			var hue:=ink.lerp(gold,.35+.33*sin(i*1.74))
			for j in 29:
				var v:=growth*j/28.
				var angle:=v*(5.6+sin(i*7.))+i*.91
				var x:=lerpf(root,side*21.+bend,smoothstep(0.,.83,v))
				x+=v*wind+sin(v*9.+i+time*2.)*4.+sin(angle)*(29.+21.*tight)
				path.append(foot+Vector2(x,-high*v+sin(angle)*8.))
			draw_polyline(path,Color(ink,growth*.91),4.+i%3,true)
			draw_polyline(path,Color(hue,growth*.93),2.3,true)
			for j in range(5,28,5):
				var a:=path[j]
				var b:=a+Vector2(side*(13.+j*.4),-19.+wind*.45)
				draw_colored_polygon(PackedVector2Array([a,b,a+Vector2(0,-9)]),Color(ink.lerp(gold,.37),growth))
				draw_line(a,b,Color(hue,growth*.8),1.4,true)
			stalk(path[-1],growth*(34.+i*4.),bend+wind,Color(hue.lerp(gold,.44),growth),1.8)
			if dark>.01:
				var drop:=fmod(time*.83+i*.38,1.)
				var point:=path[22]+Vector2(0,drop*drop*high*.72)
				draw_line(point,point-Vector2(0,4+drop*9),Color("140b19",dark*growth*(1.-drop)),4,true)
	if growth>.01 or release<1.:
		for n in 46:
			var drift:=fmod(time*.6+n*.73,1.) if release>=1. else release
			var pos:=foot+Vector2(144.*sin(n*3.3)+drift*64.,-drift*(90.+n%9*23.))
			var tone:=gold.lerp(Color("b79afa"),dark*(n%2))
			draw_line(pos,pos+Vector2(2,-4),Color(tone,sin(PI*drift)*(.55 if release>=1. else .95)),2.,true)
