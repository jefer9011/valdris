extends Node2D
const E=preload("res://scripts/cards/escuela.gd")
var carta:CardVisual
var reloj:=0.
var acumulado:=0.
func montar(origen:CardVisual):
	carta=origen
	z_index=9
	origen.visual_root.add_child(self)
	visible=false

func actualizar():
	var cara=carta.base_card_data
	if not cara or carta.is_madness_blocked or carta.view_mode==CardVisual.ViewMode.BACK:
		hide()
		return
	var animar=MapRitualDesign.motion_enabled and (carta.view_mode==CardVisual.ViewMode.DETAIL or (carta.view_mode==CardVisual.ViewMode.HAND and carta.is_hovered and not carta.is_dragging))
	visible=(not cara.uses_folio() or animar) and (E.grupo(cara.id)!=E.NEUTRAL or carta.card_data.is_sacred())
	if visible:queue_redraw()

func _process(dt):
	if not visible or not is_visible_in_tree():return
	acumulado+=dt
	if acumulado<.04:return
	reloj+=acumulado
	acumulado=0.
	actualizar()

func circulo()->Dictionary:
	var u:=carta.visual_root.size.x/211.
	var p:=E.CENTRO*u
	var r:=E.RADIO*u
	if not carta.base_card_data.uses_folio():
		var coste:=carta.cost_badge
		r=clampf(coste.size.y*.33,9.,22.)
		if is_zero_approx(global_transform.determinant()):return {"position":Vector2.ZERO,"radius":-10.}
		p=global_transform.affine_inverse()*coste.get_global_transform()*Vector2(coste.size.x*.5,coste.size.y+r*.62)
	return {"position":p,"radius":r}

func _draw():
	var k=E.grupo(carta.base_card_data.id)
	var zona:=circulo()
	var p:Vector2=zona.position
	var r:float=zona.radius
	if r<=0:return
	if not carta.base_card_data.uses_folio():
		E.pintar(self,p,r,k,carta.card_data.is_sacred(),true)
	if MapRitualDesign.motion_enabled and (carta.is_hovered or carta.view_mode==CardVisual.ViewMode.DETAIL):
		E.polvo(self,p,r,k,reloj,8)
