extends RefCounted
## Desplazamientos medidos entre pares de poses, en ambos sentidos.
## Una sola tabla compacta por gesto. La textura de destino puede estar en otra página.
const SHADER=preload("res://scripts/ui/ritual/mov244.gdshader")
var ink:=ShaderMaterial.new()
var clip:=""
var vectors:Texture2D
var last:Texture2D

func _init():
	ink.shader=SHADER

func pose(actor:CanvasItem,key:String,a:Texture2D,b:Texture2D,f:int,n:int,phase:float,height:int,rot:=0.):
	if actor.material!=ink: actor.material=ink
	if key!=clip:
		clip=key
		vectors=load("res://art/mov244/"+key+".res")
		ink.set_shader_parameter("flow",vectors)
	ink.set_shader_parameter("current_pose",a)
	if last!=b:
		last=b
		ink.set_shader_parameter("other",b)
	var pixels:=Vector2(a.get_width()/4,height)
	ink.set_shader_parameter("extent",a.get_size())
	ink.set_shader_parameter("cells",Vector4(f%4,(f%20)/4,n%4,(n%20)/4))
	ink.set_shader_parameter("grid",Vector4(pixels.x,pixels.y,f/4,ceilf(float(vectors.get_height())/float({"clea":160,"voz":108}.get(key.get_slice("_",0),88 if pixels.x==1440 else 104)))))
	ink.set_shader_parameter("phase",clampf(phase,0.,1.) if f!=n else 0.)
	ink.set_shader_parameter("rot",rot)
