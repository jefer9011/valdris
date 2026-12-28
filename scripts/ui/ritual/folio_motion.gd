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
			var q:=samples[j]+Vector2.from_angle(j*2.4)*24*(1.-f)
			if j > 0:
				draw_line(samples[j-1], samples[j], Color(shade,.26*f*fade), 1.8, true)
			estrella(q,1.+4.*f,Color(shade,f*fade*.93))
		return
	if age>=0:
		# Brasas desde la zona que se consume, ceniza violeta al llegar a la pila.
		for i in 88:
			var seed_x := fmod(.618034 * i, 1.)
			var delay := .06 + .41 * fmod(i * .377, 1.)
			var t := clampf((age - delay) / (.46 + .05 * sin(i*8.)), 0., 1.)
			if t <= 0. or t >= 1.: continue
			var u := smoothstep(0., 1., t)
			var origin := Vector2((seed_x - .5) * 202., (delay - .35) * 305. - 44.)
			var at := origin.lerp(trail, u)
			at += Vector2(sin(i * 7. + t*5.) * 39., -85. - 58. * seed_x) * sin(t * PI)
			var col := Color("ffcd76").lerp(Color("c79bfd"), smoothstep(.09, .82, t))
			col.a = sin(t * PI) * .95
			if i % 4 == 0:
				estrella(at, 2. + seed_x * 3., col)
			else:
				var axis := Vector2.from_angle(i * 1.4 + t * 6.)
				draw_line(at, at + axis * (3. + seed_x * 6.), col, 1.6, true)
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
		samples.append(get_global_transform_with_canvas().affine_inverse() * source_node.get_global_transform_with_canvas() * source_node.pivot_offset)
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

# La segunda carta de Rito o Contrición sale de la mano antes del robo.
static func release_extra(card: CardVisual, pile: Control, ashes: bool):
	var hand := card.get_parent() as Control
	if not is_instance_valid(pile) or DisplayServer.get_name()=="headless":
		hand.remove_child(card)
		card.queue_free()
		return
	card.is_leaving = true
	var lane := Node2D.new()
	hand.get_parent().add_child(lane)
	lane.transform = hand.get_transform()
	card.reparent(lane, false)
	var flight := depart(card, pile, ashes)
	flight.tween_callback(lane.queue_free)

static func depart(card: CardVisual, pile: Control, ashes: bool, played := false) -> Tween:
	card.tooltip_dismissed.emit()
	if card._tween: card._tween.kill()
	if is_instance_valid(card.cover): card.cover.queue_free()
	card.dealing = false
	card.is_locked = true
	card.is_hovered = false
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if card.hand_face: card.hand_face.sync_hand(false, true)
	if card.glow_node: card.glow_node.hide()
	if card.preparar_frente and card.folio:
		card.preparar_frente = false
		card.folio.queue_redraw()
	# Conservar el centro y el tamaño que tenía la cara al soltarla.
	card.position += card.visual_root.position
	var initial := card.scale * card.visual_root.scale
	card.visual_root.position = Vector2.ZERO
	card.visual_root.scale = Vector2.ONE
	var origin := card.position
	var center := pile.get_global_transform_with_canvas() * (pile.size * .5)
	var to: Vector2 = card.get_parent().get_global_transform_with_canvas().affine_inverse() * center - card.size * .5
	var angle := card.rotation
	var seconds := (.96 if played else .76) if ashes else (.65 if played else .49)
	var reverse: Control
	var ash_face
	if ashes and DisplayServer.get_name() != "headless":
		if card.folio and card.folio.visible and not card.is_madness_blocked:
			ash_face = preload("res://scripts/ui/ritual/folio_ash.gd").new()
			ash_face.mount(card)
		var dust = load("res://scripts/ui/ritual/folio_motion.gd").new()
		card.get_parent().get_parent().add_child(dust)
		dust.z_index = 110
		var local = dust.get_parent().get_global_transform_with_canvas().affine_inverse()
		dust.position = local * card.get_global_transform_with_canvas() * card.pivot_offset
		dust.trail = local * center - dust.position
		dust.duration = seconds + .07
		dust.age = 0.
		dust.set_process(true)
	elif not ashes:
		reverse = back(card)
		reverse.hide()
		reverse.cool = true
		trace(card,true,seconds)
	var tween := card.create_tween()
	tween.tween_method(func(p: float):
		var start := .48 if ashes else (.24 if played else .07)
		var phase := smoothstep(start, 1., p)
		var rise := smoothstep(0., start, p) * (1. - phase)
		var arc := sin(PI * phase)
		var lift := sin(PI * smoothstep(0., .86, p)) if ashes else arc
		var height := 74. if ashes else clampf(absf(to.x - origin.x)*.19, 94., 180.)
		card.position = origin.lerp(to, phase) + Vector2.UP * (height * lift + rise * (36. if played else 14.))
		card.rotation = lerpf(angle, 0., phase) + lift * (-.115 if ashes else .22)
		var zoom := initial.lerp(Vector2.ONE * .25, phase) + Vector2.ONE * (.055 * lift + .065 * rise)
		var flip := 0. if ashes else smoothstep(.035, .87, phase)
		card.scale = zoom * Vector2(maxf(.023,absf(cos(PI*flip))),1.)
		if ashes:
			if ash_face: ash_face.progress = smoothstep(.14,.91,p)
			else: card.visual_root.modulate.a = 1.-smoothstep(.18,.82,p)
		else:
			reverse.visible = flip >= .5
		card.modulate.a = 1. - smoothstep(.84,1.,p)
	,0.,1.,seconds)
	# El ataque del golpe coincide con la llegada, incluso si cambia la duración del vuelo.
	if ashes:
		tween.parallel().tween_callback(AudioManager.folio.bind("arder")).set_delay(seconds*.13)
	else:
		tween.parallel().tween_callback(AudioManager.folio.bind("giro",.91)).set_delay(seconds*(.51 if played else .42))
		tween.parallel().tween_callback(AudioManager.folio.bind("caer")).set_delay(seconds-.068)
	tween.tween_callback(pulse.bind(pile))
	return tween
