extends Control
## Dorso vectorial compartido entre reparto, descarte y barajado.
var violet:=false
var age:=-1.0
var trail:=Vector2.ZERO
func _ready():
	mouse_filter=MOUSE_FILTER_IGNORE
	set_process(false)
func _draw():
	if age>=0:
		for i in 26:
			var progress:=clampf(age*1.25-(i%6)*0.05,0,1)
			var offset:=Vector2.from_angle(i*2.4)*(1-progress)*87.0
			offset.y-=sin(progress*PI)*95
			var center:=offset+trail*progress
			draw_line(center,center+Vector2(-7,3),Color(0.86,0.69,1,sin(progress*PI)),3,true)
		return
	var ink:=Color("251527") if violet else Color("301b14")
	var foil:=Color("c2a2d8") if violet else Color("d1a35f")
	var box:=Rect2(Vector2.ZERO,size)
	draw_rect(box,ink,true,-1,true)
	var u:=size.x/80.0
	draw_rect(box.grow(-u*1.5),foil,false,maxf(u,1.35),true)
	draw_rect(box.grow(-u*4),Color(foil,0.61),false,maxf(1.,.65*u),true)
	for i in range(1,12 if size.x>100 else 1):
		var y:=size.y*i/12
		draw_line(Vector2(u*6,y),Vector2(size.x-u*6,y),Color(foil,0.10),u/3)
	for i in 2:
		draw_arc(size/2,u*(21+3*i),0,TAU,44,Color(foil,0.62),maxf(.95,u*.48),true)
	if size.x<100:
		draw_circle(size/2,u*19,Color("1b0f1afa") if violet else Color("1e110cfa"))
		return
	for i in 8:
		var a:=Vector2.from_angle(i*PI/4)
		var side:=a.orthogonal()*u*3
		draw_colored_polygon(PackedVector2Array([size/2-side,size/2+a*u*(17 if i%2 else 30),size/2+side]),foil)
func _process(delta):
	age+=delta/0.54
	queue_redraw()
	if age>=1:queue_free()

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
	if ashes:
		var dust=load("res://scripts/ui/ritual/folio_motion.gd").new()
		card.get_parent().get_parent().add_child(dust)
		dust.global_position=card.get_global_rect().get_center()
		dust.trail=center-dust.global_position
		dust.age=0.0
		dust.set_process(true)
	var tween:=card.create_tween()
	tween.tween_method(func(p:float):
		var a:=minf(1.,p/.45)
		var b:=maxf(0.,(p-.45)/.55)
		var mid:=from.lerp(to,.24 if played else .45)-Vector2(0,66 if played else 98)
		card.position=from.lerp(mid,a).lerp(to,b)
		card.rotation=lerpf(lerpf(angle,.21,a),0,b)
		var y:=lerpf(lerpf(1.,.67,a),.31,b)
		card.scale=Vector2(y if ashes else lerpf(lerpf(1.,.04,a),.31,b),y)
		reverse.visible=not ashes and p>=.45
		card.modulate.a=1.-smoothstep(.34 if ashes else .72,1,p)*(1. if ashes or played else .2)
	,0.0,1.0,(.29 if ashes else .235) if played else (.54 if ashes else .355))
	tween.tween_callback(pulse.bind(pile))
	return tween
