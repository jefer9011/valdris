extends Node2D
var actor
var triangles=PackedInt32Array()

func _ready():
	# Cada borde conserva su orden incluso cuando la cinta se reduce a unos píxeles.
	for i in 96:
		triangles.append_array(PackedInt32Array([i,i+1,i+97,i+97,i+1,i+98]))

func _process(_dt):
	queue_redraw()

func puddle(p:Vector2,r:float,a:float):
	draw_set_transform(p,0,Vector2(1.,.15))
	for j in 6:
		draw_circle(Vector2.ZERO,r*(1.-.11*j),Color(.021,.004,.028,a*(.07+.06*j)))
	draw_set_transform(Vector2.ZERO)

func _draw():
	if not is_instance_valid(actor) or not is_instance_valid(actor.battle.player_visual) or actor.rise<=0. or actor.retreat>=1.:return
	var points=actor.anchors()
	var clea:Vector2=points[0]
	var foot:Vector2=points[1]
	var span=foot.distance_to(clea)
	if span<2.:return
	var ink=smoothstep(1.,210.,span)
	var t=actor.time if MapRitualDesign.motion_enabled else 0.
	var drive=clampf(actor.strike,0.,1.)
	var pulse=actor.impact+.6*drive
	var v=foot-clea
	var normal=Vector2(-v.y,v.x).normalized()
	puddle(clea,119.*ink,.86)
	puddle(foot,63.*ink,.85)
	for n in 4:
		var a=PackedVector2Array()
		var b=PackedVector2Array()
		var c=PackedVector2Array()
		for j in 97:
			var u=j/96.
			var low=sin(PI*u)
			var waves=sin(u*12.-t*1.55)*3.7+sin(u*23.+t)*1.5+sin(u*6.+t*.72)*3.
			var pull=exp(-pow((u-(1.-drive))*6.,2.))*drive
			var base=clea.lerp(foot,u)+normal*low*(waves-5.-pull*6.)
			var thick=2.+(1.-u)*9.+low*(3.6+2.4*sin(u*19.+t)+pulse*3.+pull*6.)
			var shift=low*(n*1.4)*sin(u*14.-t*(n+1)*.45+n*3)
			var r=ink*(thick*(1.65-n*.24)+low*2.*sin(u*33.+t*.83+n))
			a.append(base+normal*(r+shift))
			b.append(base-normal*(r-shift))
			c.append(base+normal*(r*.54+shift))
		a.append_array(b)
		var tint=Color(.021,.004,.028,[.14,.25,.54,.96][n])
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),triangles,a,PackedColorArray([tint]))
		if n<3:
			draw_polyline(c,Color(.58,.09,.087,.19+pulse*.22),1.35,true)
	if not MapRitualDesign.motion_enabled:return
	for j in 42:
		var u=fposmod(j*.618+t*(.09+.013*(j%6))*(-1 if actor.retreat>0. else 1),1.)
		var p=clea.lerp(foot,u)
		var lift=sin(PI*u)*(.5+.5*sin(t*2.2+j*7.))
		p.y-=lift*(15.+j%8*4.)+5.
		var v2=Vector2(2.*sin(t+j),3.+j%5)
		draw_line(p,p+v2,Color(.047,.007,.048,lift*ink),1.6+j%3,true)
		if j%8==0:draw_circle(p,1.5,Color(1,.44,.18,lift*ink))
