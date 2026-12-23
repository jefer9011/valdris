extends Node2D
# Coordinates in the original painting. Unlit pockets behind the open doors.
const EYES=[
	Vector3(39,338,.87),Vector3(63,403,.55),
	Vector3(590,355,.88),Vector3(640,298,.74),Vector3(724,332,.59),
	Vector3(665,405,1.22),Vector3(750,390,.8),Vector3(699,248,.59),Vector3(580,415,.53),
	Vector3(946,373,.68),Vector3(1003,322,1.),Vector3(1043,368,.53),
	Vector3(1210,368,.84),Vector3(1270,285,.78),Vector3(1322,346,1.03),Vector3(1252,417,.68)]
var actor
var rng:=RandomNumberGenerator.new()
var eyes:=[]
var time:=0.
var alert:=0.
func _ready():
	rng.randomize()
	for i in EYES.size():
		eyes.append({"until":rng.randf_range(.65,5.),"open":i%3!=1,"fade":.0 if i%3==1 else .86,"blink":rng.randf_range(1.,5.),"angle":rng.randf_range(-.24,.21),"offset":Vector2.ZERO,"go":Vector2.ZERO,"next":rng.randf_range(.4,4.5)})
func _process(delta):
	if not is_instance_valid(actor):return
	scale=get_parent().size/Vector2(1672,941./1.05)
	var dt:=minf(.05,delta)
	time+=dt
	var threat:float=maxf(actor.bow,1.-smoothstep(.05,.65,actor.clock-actor.strike))
	if actor.phase==1:threat=maxf(threat,1.35)
	if actor.chains_broken:threat=0.
	alert=lerpf(alert,threat,1.-exp(-dt*6.))
	for e in eyes:
		if time>=e.until:
			e.open=not e.open
			e.until=time+(rng.randf_range(2.3,6.9) if e.open else rng.randf_range(1.8,4.7))
		if time>=e.next:
			e.go=Vector2(rng.randf_range(-7.,7.),rng.randf_range(-4.,4.))
			e.next=time+rng.randf_range(1.5,6.)
		if time>e.blink+.23:e.blink=time+rng.randf_range(2.4,8.7)
		e.offset=e.offset.lerp(e.go,1.-exp(-dt*1.45))
		e.fade=lerpf(e.fade,maxf(1. if e.open else 0.,alert*.62),1.-exp(-dt*2.7))
	queue_redraw()
func _draw():
	for i in eyes.size():
		var e=eyes[i]
		var v:Vector3=EYES[i]
		var blink:=smoothstep(.01,.11,absf(time-e.blink-.1))
		var a:float=e.fade*blink*clampf(.54+.23*v.z+.26*alert,0.,1.)
		if actor.chains_broken:a*=1.-smoothstep(.02,.55,time-actor.fracture-i*.032)
		if a<.035:continue
		var base:Vector2=Vector2(v.x,v.y)+e.offset
		var tint:=Color("ffd481") if i%4 else Color("d48747")
		draw_set_transform(base,e.angle,Vector2(v.z,v.z))
		for side in [-1.,1.]:
			var at:=Vector2(13.*side,0.)
			for k in 5:draw_circle(at,10.-1.55*k,Color(1.,.43,.08,.055*a))
			var poly:=PackedVector2Array([at+Vector2(-4.8*side,-.2),at+Vector2(4.9*side,-2.5),at+Vector2(2.2*side,1.6),at+Vector2(-1.,2.)])
			draw_colored_polygon(poly,Color(tint,a))
			draw_circle(at+Vector2(-.9,0.),1.35,Color("fff5b7",a))
		draw_set_transform(Vector2.ZERO)
