extends Node2D
## Cuatro franjas locales dejan el centro libre y no intervienen en la navegación.
const SKY=preload("res://scripts/ui/ritual/firmamento.gdshader")
static var cloud:NoiseTexture2D
var strips:Array[ColorRect]=[]
var points:Array[Vector3]=[]
var ink:=Color("ffdb93")
var elapsed:=0.
var hot:=0.
var strength:=1.
var inset:=0.
var reach:=0.
var host:Control
var span:Vector2

static func mount(target:Control,width:=56.,margin:=0.):
	if target.has_node("Firmamento"):return
	var sky=load("res://scripts/ui/ritual/firmamento.gd").new()
	sky.name="Firmamento"
	if target is BaseButton:sky.modulate.a=.44
	sky.host=target
	sky.reach=width
	sky.inset=margin
	target.add_child(sky)
	if not target is BaseButton:target.move_child(sky,0)

static var destello:GradientTexture2D

func estrella(p:Vector2,r:float,c:Color):
	var medio=Vector2.ONE*(r+.32)
	draw_texture_rect(destello,Rect2(p-medio,medio*2.),false,c)

func _ready():
	if not destello:
		destello=GradientTexture2D.new()
		var g=Gradient.new()
		g.offsets=PackedFloat32Array([0.,.54,1.])
		g.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.96),Color(1,1,1,0)])
		destello.gradient=g
		destello.width=32
		destello.height=32
		destello.fill=GradientTexture2D.FILL_RADIAL
		destello.fill_from=Vector2(.5,.5)
		destello.fill_to=Vector2(1.,.5)
	if not cloud:
		var seed_noise:=FastNoiseLite.new()
		seed_noise.seed=162
		seed_noise.frequency=.012
		seed_noise.fractal_octaves=5
		cloud=NoiseTexture2D.new()
		cloud.seamless=true
		cloud.noise=seed_noise
	for i in 4:
		var band:=ColorRect.new()
		band.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var mat:=ShaderMaterial.new()
		mat.shader=SKY
		mat.set_shader_parameter("clouds",cloud)
		mat.set_shader_parameter("phase",i*.313+float(host.get_index())*.123)
		band.material=mat
		band.show_behind_parent=true
		add_child(band)
		strips.append(band)
	host.resized.connect(_resize)
	_resize()

func _resize():
	span=host.size-Vector2.ONE*inset*2
	position=Vector2.ONE*inset
	if span.x<=0 or span.y<=0:return
	points.clear()
	var rng:=RandomNumberGenerator.new()
	rng.seed=311+host.get_index()
	for i in 4:
		var length:=span.x if i%2==0 else span.y
		var band:=strips[i]
		var start:Vector2=[Vector2.ZERO,Vector2(span.x,0),span,Vector2(0,span.y)][i]
		var axis:=Vector2.RIGHT.rotated(i*PI*.5)
		band.rotation=i*PI*.5
		band.position=start-axis*reach*.22-axis.rotated(PI*.5)*reach*.5
		band.size=Vector2(length+.44*reach,reach)
		band.material.set_shader_parameter("scale_px",maxf(.91,length/750.))
		for k in int(length/18):
			var p:=start+axis*rng.randf_range(0,length)+axis.rotated(PI*.5)*rng.randfn(0,reach*.101)
			points.append(Vector3(p.x,p.y,rng.randf_range(.46,1.65)))

func _process(dt):
	if not is_visible_in_tree():return
	elapsed+=dt
	var active:bool=host is BaseButton and (host.has_focus() or host.is_hovered())
	var next:=move_toward(hot,1. if active else 0.,dt*4)
	if next!=hot:
		hot=next
		modulate.a=strength*(.44+.56*hot)
		for band in strips:band.material.set_shader_parameter("emphasis",hot)
	queue_redraw()

func _draw():
	if span.x<=0 or span.y<=0:return
	for i in points.size():
		var star:=points[i]
		var pulse:=.55+.4*sin(i*2.7+elapsed*(.7+star.z))
		var p:=Vector2(star.x,star.y)+Vector2.from_angle(elapsed*.41+i)*reach*.024
		estrella(p,star.z*(.78+.48*pulse),Color(ink if i%3 else Color("e1e1eb"),pulse))
	for corner in 4:
		var axis:=Vector2(1 if corner%2==0 else -1,1 if corner<2 else -1)
		var start:=span*(Vector2.ONE-axis)*.5
		var length:=minf(span.x*.37,reach*[1.84,1.28,1.5,2.12][corner])
		var prev:=Vector2.ZERO
		for k in 6:
			var t:=elapsed*.55+corner*4.+k*1.74
			var p:=start+axis*Vector2(length*(k+.52+.22*cos(k*3.8+corner))/6.,reach*(.13*sin(k*1.21+corner*2.8)+.067*cos(t)))
			if k:draw_line(prev,p,Color(ink,.54+.23*sin(t)+.19*hot),1.05,true)
			var r:=(1.55+sin(t)*.54+hot*.52)*clampf(reach/66.,.65,1.22)
			estrella(p,r*2.6,Color(ink,.11))
			estrella(p,r,ink)
			if k==2 or k==5:
				for v in [Vector2.RIGHT,Vector2.DOWN]:
					draw_line(p-v*r*2.6,p+v*r*2.6,Color(ink,.77),1.2,true)
			prev=p
