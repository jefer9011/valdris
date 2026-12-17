extends Control
## El frente comparte los datos de coste y previsualización de CardVisual.
## Las tintas de cordura se pintan en la orla, nunca en la ilustración.
var card:CardVisual
const GOLD=Color("e4bf78")
const PAPER=Color("ffe4aa")

var caption:=RichTextLabel.new()
func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	caption.mouse_filter=MOUSE_FILTER_IGNORE
	caption.bbcode_enabled=true
	caption.scroll_active=false
	caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_override("normal_font",RitualDesign.heading_font())
	caption.add_theme_color_override("default_color",Color("f7e8d1"))
	caption.add_theme_constant_override("line_separation",1)
	add_child(caption)
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _letter(text:String,area:Rect2,point:int,ink:Color):
	var font:=RitualDesign.heading_font()
	var paragraph:=TextParagraph.new()
	paragraph.alignment=HORIZONTAL_ALIGNMENT_CENTER
	paragraph.width=area.size.x
	while point>6:
		paragraph.clear()
		paragraph.add_string(text,font,point)
		if paragraph.get_size().y<=area.size.y:break
		point-=1
	paragraph.draw(get_canvas_item(),area.position+Vector2(0,(area.size.y-paragraph.get_size().y)/2),ink)

func _rules(area:Rect2,point:int):
	var desc:=card.description_label.get_parsed_text().strip_edges()
	var markup:=CombatPalette.words(desc)
	var key:=[area,point,markup]
	if caption.get_meta("layout",[])==key:return
	caption.set_meta("layout",key)
	caption.position=area.position
	caption.size=area.size
	caption.text=markup
	while point>=7:
		caption.add_theme_font_size_override("normal_font_size",point)
		if caption.get_content_height()<=area.size.y:break
		point-=1

func _draw():
	if not is_instance_valid(card) or not card.base_card_data:return
	var offer:=card.view_mode==CardVisual.ViewMode.REWARD
	var u:=size.x/211.
	var box:=RitualDesign.box(Color("181411"),GOLD,roundi(2*u),0)
	box.set_corner_radius_all(roundi(12*u))
	box.shadow_size=roundi(8*u)
	box.shadow_color=Color("070307aa")
	draw_style_box(box,Rect2(Vector2.ZERO,size))
	var inset:=RitualDesign.box(Color.TRANSPARENT,Color("704524"),1,0)
	inset.set_corner_radius_all(roundi(8*u))
	draw_style_box(inset,Rect2(Vector2.ZERO,size).grow(-4*u))
	var art:=card.base_card_data.art_texture
	var window:=Rect2(7*u,7*u,size.x-14*u,153*u)
	if art:
		var source:=art.get_size()
		var crop:=window.size/maxf(window.size.x/source.x,window.size.y/source.y)
		draw_texture_rect_region(art,window,Rect2((source-crop)*Vector2(.5,.42),crop))
	var band:=Rect2(5*u,160*u,size.x-10*u,34*u)
	draw_rect(band,Color("362119"))
	for y in [band.position.y,band.end.y]:
		draw_line(Vector2(5*u,y),Vector2(size.x-5*u,y),Color("b59056"),u)
	_letter(card.base_card_data.card_name,band.grow(-2*u),roundi(19*u),PAPER)
	var body:=Rect2(10*u,199*u,size.x-20*u,size.y-207*u)
	if offer:
		var vows=preload("res://scripts/combat/votos.gd")
		var k:int=vows.family(card.base_card_data)
		var school:String=vows.NAMES[k] if k>=0 else "Común"
		var tag:=Rect2(52,14,size.x-104,31)
		draw_rect(tag,Color("120d10ef"))
		_letter(school,tag,20,PAPER)
		if card.get_index()==3:
			body.size.y-=31
			_letter("Eco  ·  −8 cordura",Rect2(6,size.y-42,size.x-12,31),20,CombatPalette.SANITY)
	if card.view_mode==CardVisual.ViewMode.DETAIL:
		_letter(card.type_label.text,Rect2(7*u,136*u,size.x-14*u,23*u),roundi(12*u),Color.WHITE)
	_rules(body,23 if offer else roundi(19*u))
	var at:=Vector2(16,16)*u
	draw_circle(at,24*u,Color("0e0b0a"),true,-1,true)
	draw_circle(at,22*u,GOLD,true,-1,true)
	draw_circle(at,20*u,Color("102631"),true,-1,true)
	draw_arc(at,17*u,0.,TAU,48,Color("578184"),u,true)
	var color:=Color("92ffdc") if card._conviction_discount_active else PAPER
	if not card.is_playable:color=Color("ff9a86")
	_letter(card.cost_label.text,Rect2(at-Vector2(19,19)*u,Vector2(38,38)*u),roundi(28*u),color)
	var level:=clampi(card.current_threshold,0,3)
	var tint:Color=[GOLD,Color("99dedb"),Color("ff916f"),Color("e1bdff")][level]
	at=Vector2(size.x-24*u,24*u)
	draw_circle(at,19*u,Color("130f12ed"))
	draw_arc(at,19*u,0.,TAU,40,tint,u,true)
	for i in level+1:
		var axis:=Vector2.from_angle(PI*.5+PI*i/(level+1.))*13*u
		draw_line(at-axis,at+axis,tint,1.6*u,true)
	draw_polyline(PackedVector2Array([at+Vector2.UP*9*u,at+Vector2.RIGHT*6*u,at+Vector2.DOWN*9*u,at+Vector2.LEFT*6*u,at+Vector2.UP*9*u]),tint,1.4*u,true)
