extends RefCounted
## V162: una revolución cada ocho segundos, con un desfase de 120 grados.
const PERIOD:=8.
var eyes:Array[Sprite2D]=[]
var back:Array[Sprite2D]=[]
var weights:=[0.,0.,0.]
var linking:=[false,false,false]
var elapsed:=[0.,0.,0.]
var anchor:=[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
var flank:=[1.,1.,1.]
var initialized:=false

func setup(body):
	for i in 3:
		var orb:=Sprite2D.new()
		orb.name="Satelite"+str(i)
		orb.texture=preload("res://art/testigo/satelites.png")
		orb.hframes=3
		orb.frame=i
		orb.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
		var iris:=ShaderMaterial.new()
		iris.shader=preload("res://scripts/combat/satelite.gdshader")
		orb.material=iris
		body.add_child(orb)
		eyes.append(orb)
		# Fundir entre planos en vez de cambiar el orden de dibujo en un fotograma.
		var behind:=orb.duplicate() as Sprite2D
		behind.name="Fondo"+str(i)
		behind.show_behind_parent=true
		body.add_child(behind)
		back.append(behind)

func advance(body,dt:float):
	var center:Vector2=body.eye()
	var neck:Vector2=body.visual_neck()
	for i in 3:
		var eye:=eyes[i]
		var a:float=body.orbit*TAU/PERIOD+i*TAU/3.+.22
		var depth:=sin(a)
		var target:=center+Vector2(164.*cos(a),101.*depth+12.*cos(a)+4.*sin(4.*a))
		var attached:bool=not body.cut and body.phase==i
		if not initialized:
			linking[i]=attached
			elapsed[i]=2.
			anchor[i]=neck
		if linking[i]!=attached:
			linking[i]=attached
			elapsed[i]=0.
			# Al romperse el vínculo la caída del cuerpo ya no tira del ojo.
			anchor[i]=eye.position
			flank[i]=1. if cos(a+.29)>.15 else -1.
		elapsed[i]+=dt
		var t:float=elapsed[i]
		var u:=clampf((t-.05)/.74 if attached else t/.86,0.,1.)
		var eased:=smoothstep(0.,1.,u)
		var w:=eased if attached else 1.-eased
		var arc:=sin(u*PI)*sin(u*PI)
		var side:=float(flank[i])*(52.+86.*maxf(0.,-depth))
		var point:Vector2=neck if attached else anchor[i]
		# Un trayecto corto no debe sobrepasar la órbita antes de unirse a ella.
		var lift:=minf(65.,absf(point.y-target.y)*.21)
		var offset:=Vector2(side,-lift*.5 if attached else -lift)*arc
		eye.position=target.lerp(point,w)+offset
		weights[i]=w
		var baked:bool=attached and not body.clip.begins_with("bind")
		var visible:bool=not baked and body.clip!="free"
		var front:=maxf(smoothstep(-.15,.13,depth),smoothstep(.01,.16,w))
		var opacity:=lerpf(.83+.17*depth,1.,smoothstep(0.,.23,w))
		var pulse:=smoothstep(.58,.70,t)*(1.-smoothstep(.70,.92,t)) if attached else 0.
		eye.scale=Vector2.ONE*(lerpf(.53+.085*depth,.58,w)+.055*pulse)
		eye.material.set_shader_parameter("gaze",body.gaze)
		var rear:=back[i]
		rear.position=eye.position
		rear.scale=eye.scale
		rear.visible=visible and front<1.
		rear.modulate.a=opacity*(1.-front)
		eye.visible=visible and front>0.
		eye.modulate.a=opacity*front
	initialized=true
