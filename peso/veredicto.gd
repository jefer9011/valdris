extends Node2D
## La trayectoria la controla el mismo Tween que entrega el impacto al combate.
const Stage = preload("res://scripts/ui/ritual/escenario.gd")
const GOLD := Color("e4a854")
const PALE := Color("ffdf9d")
const INK := Color("190f19")
const SILVER := Color("bfdfeb")
const CARMINE := Color("bd4635")
var atlas: Texture2D
var halo := GradientTexture2D.new()
var kind := 0
var step := 0
var origin := Vector2.ZERO
var aim := Vector2.ZERO
var progress := 0.
var age := 1.
var guarded := false

func _ready() -> void:
	var pigment := ShaderMaterial.new()
	pigment.shader = preload("res://peso/tinta.gdshader")
	material = pigment
	halo.width = 128
	halo.height = 128
	halo.fill = GradientTexture2D.FILL_RADIAL
	halo.fill_from = Vector2(.5,.5)
	halo.fill_to = Vector2(1.,.5)
	halo.gradient = Gradient.new()
	halo.gradient.offsets = PackedFloat32Array([0., .24, .62, 1.])
	halo.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.56),Color(1,1,1,.12),Color.TRANSPARENT])
	set_process(false)

func begin(style:int, index:int, source:Vector2, destination:Vector2, shield:bool) -> void:
	kind = style
	step = index
	origin = source
	aim = destination
	guarded = shield
	set_process(false)
	age = -1.
	advance(0.)

func advance(t:float) -> void:
	progress = t
	queue_redraw()

func contact() -> void:
	age = 0.
	set_process(true)
	queue_redraw()

func _process(dt:float) -> void:
	age += dt
	queue_redraw()
	if age >= .48: set_process(false)

func glow(at:Vector2, radius:float, tint:Color) -> void:
	draw_texture_rect(halo, Rect2(at-Vector2.ONE*radius,Vector2.ONE*radius*2.),false,tint)

func _draw() -> void:
	if age >= .48: return
	var fade := smoothstep(0.,.22,progress)*(1.-smoothstep(.015,.33,age))
	match kind:
		0,2: _weight(fade)
		1,3: _breath(fade)
		4: _hound(fade)
	if age >= 0.: _impact()

# Un contrapeso de hierro cae a plomo o entra de costado, sujeto a la balanza.
func _weight(fade:float) -> void:
	var anchor := Vector2(aim.x+55.,-20.) if kind == 0 else origin+Vector2(170,-222)
	var from := Vector2(aim.x-36.,65.) if kind == 0 else anchor+Vector2(-38.,175.)
	var t := progress*progress
	var pos := from.lerp(aim,t)
	pos.y += sin(PI*t)*(22. if kind==0 else 86.)
	pos += (anchor-aim).normalized()*smoothstep(.025,.35,age)*114.
	var delta := anchor-pos
	draw_set_transform(pos,delta.angle()+PI/2)
	var length := delta.length()
	var links := maxi(1,roundi(length/18.))
	for k in links:
		var y := -(k+.5)*length/links
		var w := 4. if k%2 else 7.
		var link := Rect2(-w,y-12.,2*w,24.)
		draw_rect(link,Color(INK,fade),false,5.,true)
		draw_rect(link,Color(GOLD,fade*.9),false,1.4,true)
	for j in 2:
		var shape := PackedVector2Array()
		for v in [Vector2(-13,-47),Vector2(13,-47),Vector2(32,-14),Vector2(40,27),Vector2(24,40),Vector2(-24,40),Vector2(-40,27),Vector2(-32,-14)]:
			shape.append(v*(1.-j*.10))
		draw_colored_polygon(shape,Color(GOLD if j==0 else INK,fade))
	draw_line(Vector2(-21,24),Vector2(21,24),Color(GOLD,fade),2.,true)
	for side in [-1,1]:
		var x:float = side*15.
		draw_line(Vector2(0,-22),Vector2(x,4),Color(GOLD,fade),2.,true)
		draw_arc(Vector2(x,3),8.,0,PI,12,Color(PALE,fade),2.,true)
	draw_line(Vector2(0,-32),Vector2(0,18),Color(PALE,fade),2.,true)
	draw_set_transform(Vector2.ZERO)

func _breath(fade:float) -> void:
	var cold := kind == 3
	var tint := SILVER if cold else CARMINE
	var head := progress + maxf(age,0.)*2.7
	for j in (5 if cold else 3):
		var curve := PackedVector2Array()
		var height:float = (-170.+45*j) if cold else [-78., 61., -17.][step] + 13*j
		for k in 27:
			var t := clampf(head-(1.-k/26.)*(.93 if cold else .57),0.,1.)
			var sway := (sin(t*9.+j*1.5-head*4.)*35. if cold else 0.)
			var offset := (height+sway)*sin(PI*t)+(j-1)*12.*t
			curve.append(origin.lerp(aim,t)+Vector2(0,offset))
		# Una estela que se deshilacha desde la punta, de tinta a pan de oro.
		for k in range(1,27):
			var weight := k / 26.
			var at := curve[k]
			var w := sin(PI*weight)*(.78+.22*sin(k*9.+j))
			var intensity := fade*weight
			draw_line(curve[k-1],at,Color(INK,fade*w),1.+w*15.,true)
			draw_line(curve[k-1],at,Color(tint,intensity),.4+2.*w,true)
			if k%3 == j%3:
				var fleck := at + Vector2(0,sin(k*24.+j)*23.*(1.-weight))
				draw_line(fleck,fleck+Vector2(4.+k%6,-2.),Color(SILVER if cold else PALE,fade*w),1.6,true)
		if cold: glow(curve[-1],52.,Color(tint,.38*fade))
	if cold:return
	# Los colmillos dejan una marca sesgada en cada uno de los tres cierres.
	var pivot := origin.lerp(aim,progress)
	draw_set_transform(pivot,[-.55,.55,-.12][step])
	glow(Vector2.ZERO,133.,Color(INK,fade*.89))
	for side in [-1.,1.]:
		var gap:float = 10.+61.*(1.-smoothstep(.54,1.,progress))
		var ridge := PackedVector2Array()
		var inner := PackedVector2Array()
		for k in 19:
			var t := k/18.
			var v := Vector2(-88.+t*186.,side*(gap*(1.-t)+24.*sin(PI*t)))
			ridge.append(v+Vector2(0,side*(2.+(21.+12.*sin(k*13.2))*sin(t*PI))))
			inner.append(v)
			if k in [2,5,7,9,11,14]:
				var tip := v+Vector2(8,-side*(44. if k==2 else 12.+6.*sin(k*7.)))
				var root := v+Vector2(-7,side*7)
				var tooth := PackedVector2Array([root,v+Vector2(8,side*6),tip.lerp(v,.4)+Vector2(3,0),tip])
				draw_colored_polygon(tooth,Color(GOLD,fade*.91))
				draw_line(root,tip,Color(PALE,fade),2.5,true)
		var jaw := ridge.duplicate()
		inner.reverse()
		jaw.append_array(inner)
		draw_colored_polygon(jaw,Color(INK,fade*.97))
		draw_polyline(ridge,Color(CARMINE,fade*.38),1.4,true)
		draw_polyline(inner,Color(GOLD,fade*.56),1.4,true)
	draw_set_transform(Vector2.ZERO)

func _hound(fade:float) -> void:
	var t := smoothstep(.0,1.,progress)
	var p := origin.lerp(aim+Vector2(125.,12.),t)
	p.y -= sin(t*PI)*(54.+step*29.)
	var size := lerpf(153.,342.,t)
	var f := 8+mini(5,int(progress*6))
	var region := Rect2(Vector2(f%4,f/4)*340,Vector2.ONE*340.)
	for j in 12:
		var q := p+Vector2(52.+j*13.,-31.+23.*sin(j*7.+t*5.)-maxf(0.,age)*j*18.)
		glow(q,52.-j*2.,Color(INK,fade*.65))
		draw_line(q,q+Vector2(28.,-4.),Color(GOLD,fade*.6),1.,true)
	draw_set_transform(p,sin(PI*t*2.)*.14)
	draw_texture_rect_region(atlas,Rect2(-size*.5,-size*.62,size,size),Stage.source(atlas,region),Color(.91,.77,.69,fade))
	draw_set_transform(Vector2.ZERO)

func _impact() -> void:
	var u := (age+.022)/.502
	var tint := SILVER if guarded or kind==3 else (CARMINE if kind==1 else GOLD)
	glow(aim,128.-60.*u,Color(tint,.6*(1.-smoothstep(0.,.44,u))))
	for i in 33:
		var speed := 110.+fmod(i*139.,452.)
		var v := Vector2.from_angle(i*2.4)*speed+Vector2(-110,-86)
		var pt := aim+v*(age+.022)+Vector2(0,620.*age*age)
		var tail := (v+Vector2(0,1240.*age))*.020*(1.-u)
		draw_line(pt-tail,pt,Color(INK,1.-u),3.,true)
		draw_line(pt-tail,pt,Color(PALE if i%3 else tint,1.-u),1.6,true)
