extends RefCounted
const E=preload("res://scripts/cards/escuela.gd")
const ORO=Color("cfac72")
const SOMBRA=Color("705135")
const PAPEL=Color("f3dfb9")

static func rombo(n,p:Vector2,r:Vector2,c:Color):
	n.draw_colored_polygon([p-Vector2(r.x,0),p-Vector2(0,r.y),p+Vector2(r.x,0),p+Vector2(0,r.y)],c)

static func esquinas(n,dim:Vector2,largo:float):
	for x in [-1,1]:
		for y in [-1,1]:
			n.draw_set_transform(Vector2(4 if x>0 else dim.x-4,4 if y>0 else dim.y-4),0,Vector2(x,y))
			E.trazo(n,[Vector2(0,13),Vector2(0,6),Vector2(6,0),Vector2(largo,0)],ORO,1.)
			rombo(n,Vector2(largo,0),Vector2(3,1.6),ORO)
			n.draw_circle(Vector2(2,2),1.1,PAPEL,true,-1,true)
	n.draw_set_transform(Vector2.ZERO)

static func glifo(n,t:String,c:Color):
	var p:=Vector2(13,13)
	for i in E.NEUTRAL:
		if t.begins_with("Escuela de "+E.NAMES[i]):
			E.pintar(n,p,11.7,i,false,true)
			return
	n.draw_set_transform(p)
	n.draw_arc(Vector2.ZERO,11.4,0,TAU,36,SOMBRA,1.,true)
	if t.begins_with("Sinergias"):
		for x in [-4,4]:n.draw_arc(Vector2(x,0),5.6,0,TAU,24,c,1.45,true)
		E.estrella(n,Vector2.ZERO,3.)
	elif t.begins_with("Bloqueo"):
		E.trazo(n,[Vector2(-6,-5),Vector2(0,-7),Vector2(6,-5),Vector2(5,2),Vector2(0,8),Vector2(-5,2),Vector2(-6,-5)],c,1.4)
		n.draw_line(Vector2(0,-6),Vector2(0,7),c,1.2,true)
	elif t.begins_with("Luz"):
		for i in 10:
			var v:=Vector2.from_angle(TAU*i/10.)
			n.draw_line(v*5,v*9,c,1.1,true)
		n.draw_circle(Vector2.ZERO,3.3,c,true,-1,true)
	elif t=="Sagrada":
		rombo(n,Vector2.ZERO,Vector2(3,10),c)
		rombo(n,Vector2(0,-2),Vector2(8,2),c)
		E.estrella(n,Vector2(0,-2),3.)
	elif t.begins_with("Cordura"):
		E.pintar(n,p,10.,3,false,true)
	elif t.begins_with("Agotar"):
		for i in [-1,1]:
			n.draw_line(Vector2(-5,7*i),Vector2(5,-7*i),c,1.5,true)
			n.draw_line(Vector2(-6,7*i),Vector2(6,7*i),c,1.,true)
	else:
		rombo(n,Vector2.ZERO,Vector2(6,9),c)
		rombo(n,Vector2.ZERO,Vector2(4,7),Color("161013"))
		E.estrella(n,Vector2.ZERO,4.)
	n.draw_set_transform(Vector2.ZERO)

static func barra(scroll:ScrollContainer):
	var b:=scroll.get_v_scroll_bar()
	b.custom_minimum_size.x=18
	for tipo in ["scroll","scroll_focus","grabber","grabber_highlight","grabber_pressed"]:
		var estilo:=StyleBoxEmpty.new()
		estilo.content_margin_left=8
		estilo.content_margin_right=8
		b.add_theme_stylebox_override(tipo,estilo)
	for icono in ["increment","decrement"]:
		for sufijo in ["","_highlight","_pressed"]:b.add_theme_icon_override(icono+sufijo,ImageTexture.new())
	b.draw.connect(_riel.bind(b))
	var velo:=Control.new()
	velo.mouse_filter=Control.MOUSE_FILTER_IGNORE
	velo.z_index=1
	scroll.get_parent().add_child(velo)
	velo.draw.connect(_fundido.bind(velo,b))
	b.value_changed.connect(func(_v):velo.queue_redraw())
	b.changed.connect(velo.queue_redraw)
	b.visibility_changed.connect(velo.queue_redraw)
	b.value_changed.connect(func(_v):b.queue_redraw())
	b.mouse_entered.connect(b.queue_redraw)
	b.mouse_exited.connect(b.queue_redraw)

static func _riel(b:VScrollBar):
	var x:=b.size.x*.5
	var h:=b.size.y
	var largo:=clampf(h*b.page/maxf(1.,b.max_value),16.,h)
	var y:=(h-largo)*clampf(b.value/maxf(1.,b.max_value-b.page),0.,1.)
	var c:=PAPEL if b.get_rect().has_point(b.get_parent().get_local_mouse_position()) else ORO
	b.draw_line(Vector2(x,0),Vector2(x,h),SOMBRA,1.,true)
	for extremo in [4.,h-4.]:rombo(b,Vector2(x,extremo),Vector2(3,4),ORO)
	b.draw_line(Vector2(x,y+7),Vector2(x,y+largo-7),c,3.,true)
	rombo(b,Vector2(x,y+largo*.5),Vector2(6,11),c)
	rombo(b,Vector2(x,y+largo*.5),Vector2(3,6),Color("241915"))

static func flecha(b:Button,lado:int):
	b.text=""
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.accessibility_name="Carta anterior" if lado<0 else "Carta siguiente"
	for estado in ["normal","hover","pressed","focus","hover_pressed"]:b.add_theme_stylebox_override(estado,StyleBoxEmpty.new())
	b.draw.connect(_dibujar_flecha.bind(b,lado))

static func _dibujar_flecha(b:Button,lado:int):
	var c:=PAPEL if b.is_hovered() or b.has_focus() else ORO
	var p:=b.size*.5
	b.draw_set_transform(p,0,Vector2(lado,1))
	rombo(b,Vector2.ZERO,Vector2(30,39),SOMBRA)
	rombo(b,Vector2.ZERO,Vector2(28,37),Color("20181a") if b.is_hovered() else Color("100d11"))
	for y in [-1,1]:
		E.trazo(b,[Vector2(-20,4*y),Vector2(0,30*y),Vector2(20,4*y)],Color(c,.48),1.)
		rombo(b,Vector2(0,30*y),Vector2(3,6),c)
	b.draw_line(Vector2(-13,0),Vector2(12,0),c,1.5,true)
	E.trazo(b,[Vector2(0,-11),Vector2(12,0),Vector2(0,11)],c,2.)
	rombo(b,Vector2(-12,0),Vector2(4,3),c)
	b.draw_set_transform(Vector2.ZERO)

static func _fundido(velo:Control,b:VScrollBar):
	if not b.visible:return
	var w:=velo.size.x-b.size.x
	var h:=velo.size.y
	var fondo:=Color("120f11")
	var claro:=Color(fondo,0.)
	for y in [0.,h]:
		if y==0. and b.value<.5:continue
		if y==h and b.value+b.page>=b.max_value-.5:continue
		var fin:=18. if y==0. else h-18.
		velo.draw_polygon([Vector2(0,y),Vector2(w,y),Vector2(w,fin),Vector2(0,fin)],[fondo,fondo,claro,claro])
