extends Control
## Dorso vectorial compartido entre reparto, descarte y barajado.
var violet:=false
var age:=-1.0
var trail:=Vector2.ZERO
const Astro=preload("res://scripts/ui/ritual/astro41.gd")
var live:=false
var cool:=false
var stack_count:Label
var timer:=0.
var interval:=0.
var source_node:Control
var samples:Array[Vector2]=[]
var duration:=.54
var finished:=false
var fade:=1.

# La misma estrella se repite hasta 84 veces por carta. Guardar el disco
# antialias y sus ocho puntas en una malla unitaria evita triangular en vuelo.
static var molde:ArrayMesh
static func estrella_base():
	if molde:return
	var vertices:=PackedVector2Array([Vector2.ZERO])
	var colores:=PackedColorArray([Color(1,1,1,.075)])
	var indices:=PackedInt32Array()
	for i in 32:
		var eje=Vector2.from_angle(i*TAU/32.)
		vertices.append(eje*1.91)
		vertices.append(eje*2.29)
		colores.append(Color(1,1,1,.075))
		colores.append(Color(1,1,1,0.))
		var j=1+2*i
		var k=1+2*((i+1)%32)
		indices.append_array([0,j,k,j,j+1,k,k,j+1,k+1])
	var base=vertices.size()
	vertices.append(Vector2.ZERO)
	colores.append(Color.WHITE)
	for i in 8:
		vertices.append(Vector2.from_angle(i*PI/4.)*(.29 if i%2 else 1.)*Vector2(.84,1.28))
		colores.append(Color.WHITE)
		indices.append_array([base,base+1+i,base+1+(i+1)%8])
	var datos=[]
	datos.resize(Mesh.ARRAY_MAX)
	datos[Mesh.ARRAY_VERTEX]=vertices
	datos[Mesh.ARRAY_COLOR]=colores
	datos[Mesh.ARRAY_INDEX]=indices
	molde=ArrayMesh.new()
	molde.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,datos)

func estrella(p:Vector2,r:float,col:Color):
	draw_mesh(molde,null,Transform2D(Vector2(r,0),Vector2(0,r),p),col)

func _ready():
	estrella_base()
	mouse_filter=MOUSE_FILTER_IGNORE
	set_process(live)

func _draw():
	if miniatura:
		draw_texture_rect(miniatura,Rect2(Vector2.ZERO,size),false)
		return
	if finished or is_instance_valid(source_node):
		var shade:=Color("99dafe") if cool else Color("ffd386")
		for j in samples.size():
			var f:=float(j+1)/samples.size()
			var q:=samples[j]+Vector2.from_angle(j*2.4)*13*(1.-f)
			estrella(q,1.+3.*f,Color(shade,f*fade*.78))
		return
	if age>=0:
		for i in 84:
			var t:=smoothstep(0.,1.,clampf(age*1.4-(i%9)*.05,0.,1.))
			var offset:=Vector2.from_angle(i*2.4)*(1.-t)*(28+i%75)
			offset.y-=sin(t*PI)*133
			var at:=offset+trail*t
			estrella(at,5. if i%9==0 else 1.5+i%3,Color(.84,.66,1.,sin(t*PI)*.94))
		return
	var foil:=Color("d5b3fa") if violet else (Color("a1d7e3") if cool else Color("efcc88"))
	var center:=size*.5
	var u:=size.x/160.
	var shape:=RitualDesign.box(Color("0d0c18"),foil,2,0)
	shape.set_corner_radius_all(roundi(9*u))
	draw_style_box(shape,Rect2(Vector2.ZERO,size))
	if stack_count and not live:return
	for j in 36:
		var dot:=size*Vector2(.08+fmod(j*.347,.84),.06+fmod(j*j*.173,.88))
		draw_circle(dot,maxf(.52,u*.8),Color(foil,.48+.31*sin(timer+j)),true,-1,true)
	for j in 2:
		var pts:=PackedVector2Array()
		for k in 57:
			var a:=Vector2.from_angle(k*TAU/56.)*Vector2(42,88)*u
			pts.append(center+a.rotated(.57*j))
		draw_polyline(pts,Color(foil,.65),maxf(.75,u),true)
	var rayos:=PackedVector2Array()
	for j in 28:
		var d:=Vector2.from_angle(TAU*j/28.+timer*.13)
		rayos.append(center+d*40*u)
		rayos.append(center+d*(51 if j%7==0 else 45)*u)
	draw_multiline(rayos,Color(foil,.77),maxf(.85,u),true)
	draw_arc(center,39*u,0,TAU,60,foil,maxf(1.,u),true)
	for side in [-1,1]:
		var peak:=center+Vector2(0,side*99*u)
		for x in [-1,1]:
			draw_polyline([peak,center+Vector2(x*56,side*91)*u,center+Vector2(x*71,side*64)*u],Color(foil,.76),maxf(.85,u),true)
		Astro.star(self,peak,6*u,foil)
	var rose:=PackedVector2Array()
	for j in 8:
		var d:=Vector2.from_angle(j*PI/4.)
		rose.append(center+d*(13. if j%2 else 54.)*u*Vector2(.83,1.29))
	draw_colored_polygon(rose,Color("14101b"))
	rose.append(rose[0])
	draw_polyline(rose,foil,maxf(1.,u*1.6),true)
	Astro.star(self,center,u*(22.+sin(timer*2.)),foil)
	if stack_count:
		var badge:=Vector2(center.x,size.y-13)
		draw_circle(badge,17,Color("0e0916"),true,-1,true)
		draw_arc(badge,16,0,TAU,36,foil,1.,true)
		draw_string(RitualDesign.heading_font(),badge+Vector2(-19,8),stack_count.text, HORIZONTAL_ALIGNMENT_CENTER,38,23,foil)

func _process(delta):
	timer+=delta
	if live:
		interval+=delta
		if interval<.05:return
		interval=0.
		modulate.a=.48 if stack_count and stack_count.text=="0" else 1.
	elif age>=0:
		age+=delta/duration
		if age>=1:queue_free()
	elif is_instance_valid(source_node) and not source_node.is_queued_for_deletion() and timer<duration:
		samples.append(get_global_transform_inverse_point(source_node.get_global_transform()*source_node.pivot_offset))
		if samples.size()>14:samples.pop_front()
	else:
		finished=true
		fade-=delta*6
		if fade<=0:queue_free()
	queue_redraw()

func get_global_transform_inverse_point(p:Vector2)->Vector2:
	return get_global_transform().affine_inverse()*p

# Las cinco miniaturas del barajado tienen un dibujo idéntico y estático.
# Se renderiza una sola vez a 4x, en GPU. Cada carta conserva su propio vuelo.
const MINI=Vector2(66,86)
static func reverso_mezcla(padre:Node)->Texture2D:
	var lienzo=SubViewport.new()
	lienzo.name="ReversoMezcla"
	lienzo.size=Vector2i(MINI*4.)
	lienzo.transparent_bg=true
	lienzo.disable_3d=true
	lienzo.gui_disable_input=true
	lienzo.render_target_update_mode=SubViewport.UPDATE_ONCE
	padre.add_child(lienzo)
	var dorso=load("res://scripts/ui/ritual/folio_motion.gd").new()
	dorso.size=MINI
	dorso.scale=Vector2.ONE*4.
	lienzo.add_child(dorso)
	return lienzo.get_texture()

var miniatura:Texture2D
static func trace(card:CardVisual,blue:bool,seconds:float):
	var trail_node=load("res://scripts/ui/ritual/folio_motion.gd").new()
	trail_node.source_node=card
	trail_node.cool=blue
	trail_node.duration=seconds
	card.get_parent().get_parent().add_child(trail_node)
	trail_node.set_process(true)

static func pulse(pile:Control):
	pile.pivot_offset=pile.size/2
	if pile.has_meta("pulse18"):
		var old:Tween=pile.get_meta("pulse18")
		if old and old.is_valid():old.kill()
	var tween:=pile.create_tween()
	pile.set_meta("pulse18",tween)
	tween.tween_property(pile,"scale",Vector2.ONE*1.115,0.09)
	tween.tween_property(pile,"scale",Vector2.ONE,0.18)

static func back(card:CardVisual)->Control:
	var b=load("res://scripts/ui/ritual/folio_motion.gd").new()
	b.size=card.size
	b.z_index=35
	card.add_child(b)
	return b

static func depart(card:CardVisual,pile:Control,ashes:bool,played:=false) -> Tween:
	if card._tween:card._tween.kill()
	if is_instance_valid(card.cover):card.cover.queue_free()
	card.dealing=false
	card.is_locked=true
	card.mouse_filter=Control.MOUSE_FILTER_IGNORE
	if played:
		card.is_hovered=false
		card.glow_node.hide()
		card.position+=card.visual_root.position
	var from:=card.position
	var center:=pile.get_global_rect().get_center()
	var to:Vector2=card.get_parent().get_global_transform().affine_inverse()*center-card.size/2
	var angle:=card.rotation
	var reverse:=back(card)
	reverse.visible=false
	card.visual_root.position=Vector2.ZERO
	card.visual_root.scale=Vector2.ONE
	var seconds:=(.37 if played else .55) if ashes else (.24 if played else .265)
	reverse.cool=true
	if ashes:
		var dust=load("res://scripts/ui/ritual/folio_motion.gd").new()
		card.get_parent().get_parent().add_child(dust)
		dust.position=dust.get_global_transform_inverse_point(card.get_global_transform()*card.pivot_offset)
		dust.trail=dust.get_global_transform_inverse_point(center)
		dust.duration=seconds+.07
		dust.age=0.
		dust.set_process(true)

	else:trace(card,true,seconds)
	var tween:=card.create_tween()
	tween.tween_method(func(p:float):
		var phase:=smoothstep(.18 if ashes else 0.,1.,p)
		var arc:=sin(PI*p)
		card.position=from.lerp(to,phase)+Vector2.UP*arc*(120 if played else 166)
		card.rotation=lerpf(angle,0.,phase)+arc*(-.09 if ashes else .23)
		var y:=lerpf(1.,.31,phase)+arc*.06
		card.scale=Vector2(y if ashes else maxf(.025,y*absf(cos(PI*p))),y)
		reverse.visible=not ashes and p>=.5
		if ashes:
			card.visual_root.modulate.a=1.-smoothstep(.18,.82,p)
		card.modulate.a=1.-smoothstep(.76,1.,p)
	,0.,1.,seconds)
	tween.tween_callback(pulse.bind(pile))
	return tween
