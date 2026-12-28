extends RefCounted
var body:Sprite2D
var weapon:Sprite2D
var timer:=0.
var angle:=0.
var speed:=0.
var action:="idle"
var hit:=0.
var cast:=0.
var guard:=0.
var heavy:=false
const PIVOT=Vector2(374,106)
const TOE=Vector2(309,1340)
const SCALE=.38

func mount(c):
	var image:Texture2D=c.battle.enemy.enemy_data.art_texture
	for steel in [false,true]:
		var piece=Sprite2D.new()
		piece.name="Hoja" if steel else "Figura"
		piece.texture=image
		piece.centered=false
		piece.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
		piece.offset=-PIVOT if steel else -TOE
		var shader=ShaderMaterial.new()
		shader.shader=preload("res://silueta212.gdshader")
		shader.set_shader_parameter("steel",steel)
		piece.material=shader
		piece.hide()
		if steel:
			weapon=piece
			body.add_child(weapon)
			weapon.position=PIVOT-TOE
		else:
			body=piece
			piece.scale=Vector2.ONE*SCALE
			c.add_child(body)

func play(next:String,_delay:float):
	action=next
	if next=="hurt":speed+=.39
	print("POSE212 ",next)

func tick(dt:float,strike:float,ward:float,blade:bool,impact:float):
	timer+=dt
	cast=strike
	guard=ward
	hit=impact
	heavy=blade
	var rest=.032*sin(timer*1.83)-.013+.009*sin(timer*3.17)
	var aim=rest+.028*impact+.073*strike-.046*ward
	for i in maxi(1,ceili(dt*120)):
		var h=dt/maxi(1,ceili(dt*120))
		speed+=(125.*(aim-angle)-13.*speed)*h
		angle=clampf(angle+h*speed,-.109,.037)

func paint(c,foot:Vector2,flow:float,_impact:float)->Array:
	if not body:mount(c)
	body.show()
	weapon.show()
	body.position=foot
	body.rotation=(.017*sin(timer*1.47)+.006*sin(timer*2.35))+.096*hit-(.42 if heavy else .245)*cast+.059*guard-.14*(1.-flow)
	weapon.rotation=angle
	var phase=flow
	for node in [body,weapon]:
		var mat=node.material
		mat.set_shader_parameter("phase",phase)
		mat.set_shader_parameter("breath",sin(minf(timer,1.)*PI*.5))
		mat.set_shader_parameter("time_s",timer)
		mat.set_shader_parameter("shield",guard)
		mat.set_shader_parameter("hit",hit)
		mat.set_shader_parameter("thrust",cast)
		mat.set_shader_parameter("outline",1. if is_instance_valid(c.battle.enemy) and c.battle.enemy.is_targeted else 0.)
	var hilt:Vector2=c.to_local(weapon.to_global(Vector2(95,100)-PIVOT))
	var sternum:Vector2=c.to_local(body.to_global(Vector2(349,309)-TOE))
	return [hilt-foot,sternum-foot]
