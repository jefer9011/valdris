class_name HitFeedback
extends VBoxContainer
## Un golpe es un solo grupo: escudo absorbido y vida perdida en filas distintas.
const FEEDBACK_THEME = preload("res://resources/ui/end_screen_theme.tres")
var lane: int = 0

static func spawn(parent: Control, blocked: int, health_lost: int) -> HitFeedback:
	if blocked <= 0 and health_lost <= 0: return null
	if RunState.letania:
		if blocked>0:verse(parent,"Bloqueado · %d"%blocked,CombatPalette.BLOCK)
		if health_lost>0:verse(parent,"−%d"%health_lost,CombatPalette.DAMAGE)
		return null
	var popup := HitFeedback.new()
	var layer := parent.get_node_or_null("HitFeedbackLayer") as CanvasLayer
	if not layer:
		layer = CanvasLayer.new()
		layer.name = "HitFeedbackLayer"
		layer.layer = 75
		parent.add_child(layer)
	var occupied: Array[int] = []
	for child in layer.get_children():
		if child is HitFeedback and not child.is_queued_for_deletion(): occupied.append(child.lane)
	while occupied.has(popup.lane): popup.lane += 1
	popup.theme = FEEDBACK_THEME
	popup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	popup.z_index = 200
	popup.add_theme_constant_override("separation", 8)
	popup.custom_minimum_size = Vector2(220, 72)
	layer.add_child(popup)
	var point := Vector2(parent.size.x / 2.0 - 110.0,100.0+popup.lane*110.0)
	if parent is PlayerVisual: point = Vector2(parent.size.x+16.0,80.0+popup.lane*110.0)
	popup.position = parent.get_global_transform_with_canvas() * point
	var view := parent.get_viewport_rect().size
	popup.position.x = clampf(popup.position.x,16.0,view.x-236.0)
	popup.position.y = clampf(popup.position.y,120.0,view.y-120.0)
	if blocked > 0: popup._add_line("Bloqueado %d" % blocked, "HitBlocked")
	if health_lost > 0: popup._add_line("Vida −%d" % health_lost, "HitDamage")
	var tween := popup.create_tween()
	tween.set_parallel(true)
	tween.tween_property(popup, "position:y", popup.position.y - 20.0, 0.9)
	tween.tween_property(popup, "modulate:a", 0.0, 0.25).set_delay(0.85)
	tween.chain().tween_callback(popup.queue_free)
	return popup

func _add_line(value: String, variation: String) -> void:
	var label := Label.new()
	label.text = value
	label.theme_type_variation = variation
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)

static func verse(actor:Control,copy:String,col:Color,recurso:="") -> void:
	var layer:=actor.get_node_or_null("Voz162") as CanvasLayer
	if not layer:
		layer=CanvasLayer.new()
		layer.name="Voz162"
		layer.layer=32
		actor.add_child(layer)
	var scene:Node=actor
	while scene and not scene.has_method("save_combat_state"):
		scene=scene.get_parent()
	var x:=350.0 if actor is PlayerVisual else 1340.0
	if scene and scene.ring:
		var idx:int=scene.ring.members.find(actor)
		if idx>=0:x=scene.ring.feet(idx).x
	var label:=Label.new()
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var font:=SystemFont.new()
	font.font_names=PackedStringArray(["Georgia","Times New Roman"])
	font.font_weight=700
	label.add_theme_font_override("font",font)
	label.add_theme_font_size_override("font_size",37)
	label.add_theme_constant_override("outline_size",4)
	label.add_theme_color_override("font_outline_color",Color("090609cf"))
	label.add_theme_color_override("font_color",col)
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.size=Vector2(440,60)
	var y:=380.0
	for sibling in layer.get_children():
		y=maxf(y,sibling.position.y+48)
	label.position=Vector2(x-220,y)
	label.text=copy
	label.modulate.a=0
	layer.add_child(label)
	if recurso!="":
		var icono=preload("res://scripts/ui/ritual/pulso.gd").montar(label,recurso,33.)
		icono.position=Vector2((label.size.x-font.get_string_size(copy,HORIZONTAL_ALIGNMENT_LEFT,-1,37).x)*.5-41,13)
	if preload("res://scripts/map/verde.gd").green():
		# El modelo lógico se retira a los 800 ms. La cifra debe salir antes.
		var lethal:bool=actor is EnemyVisual and actor.current_health<=0
		var length:=.74 if lethal else 1.08
		var rise:=label.create_tween().set_parallel()
		rise.tween_property(label,"position:y",y-(82. if lethal else 116.),length).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		rise.tween_property(label,"modulate:a",1.,.06)
		rise.tween_property(label,"modulate:a",0.,length*.48).set_delay(length*.52).from(1.).set_trans(Tween.TRANS_SINE)
		rise.chain().tween_callback(label.queue_free)
		return
	var tween:=label.create_tween()
	tween.tween_property(label,"position:y",y-125,1.0)
	tween.parallel().tween_property(label,"modulate:a",1.,.15)
	tween.parallel().tween_property(label,"modulate:a",0.,.85).set_delay(.15)
	tween.tween_callback(label.queue_free)
