extends Control
const E=preload("res://scripts/cards/escuela.gd")
var k:int
var pag:String
func marco(padre,escuela,indice):
	k=escuela
	pag=indice
	mouse_filter=MOUSE_FILTER_IGNORE
	padre.add_child(self)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	set_process(MapRitualDesign.motion_enabled)
var reloj:=0.
var lapso:=0.
func _process(dt:float):
	if not is_visible_in_tree() or not MapRitualDesign.motion_enabled:return
	reloj+=dt
	lapso+=dt
	if lapso>=.04:
		lapso=0.
		queue_redraw()

func _draw():
	var c=E.INK[k]
	var w=size.x
	var h=size.y
	var compacto:bool=w<420
	preload("res://scripts/ui/laton_carta.gd").esquinas(self,size,58.)
	for borde in [1.,w-1.]:
		draw_line(Vector2(borde,62),Vector2(borde,h-62),Color(c,.28),1.)
		for y in [h*.5-18,h*.5+18]:draw_circle(Vector2(borde,y),1.5,c)

	for a in [1,-1]:
		for b in [1,-1]:
			var p=Vector2(9 if a==1 else w-9,9 if b==1 else h-9)
			draw_set_transform(p,0,Vector2(a,b))
			E.trazo(self,[Vector2(0,86),Vector2(0,14),Vector2(14,0),Vector2(94,0)],Color(c,.64),1.)
			E.trazo(self,[Vector2(5,44),Vector2(5,5),Vector2(44,5)],Color(c,.4),1.)
			E.estrella(self,Vector2(5,5),4)
	draw_set_transform(Vector2.ZERO)
	var centro:=Vector2(41,56) if compacto else Vector2(74,81)
	var radio:=23 if compacto else 33
	if k!=E.NEUTRAL:E.pintar(self,centro,radio,k)
	else:E.estrella(self,centro,11.)
	if MapRitualDesign.motion_enabled:
		E.polvo(self,centro,radio,k,reloj,15)
	draw_string(RitualDesign.heading_font(),Vector2(w-131,62),pag,HORIZONTAL_ALIGNMENT_CENTER,98,18,Color("aa916b"))
	for i in 2:
		draw_line(Vector2(41,(104 if compacto else 149)+i*4),Vector2(w-41,(104 if compacto else 149)+i*4),Color(c,.49 if i==0 else .15),1,true)
	E.estrella(self,Vector2(w*.5,106 if compacto else 151),5)
