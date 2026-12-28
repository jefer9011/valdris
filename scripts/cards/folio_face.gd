extends Control
## El frente comparte los datos de coste y previsualización de CardVisual.
## Las tintas de cordura se pintan en la orla, nunca en la ilustración.
var card:CardVisual
const GOLD=Color("e4bf78")
const PAPER=Color("ffe4aa")

var caption:=RichTextLabel.new()
const Astro=preload("res://scripts/ui/ritual/astro41.gd")
const Pulso=preload("res://scripts/ui/ritual/pulso.gd")
const Icon=preload("res://scripts/ui/ritual/insignia.gd")
static var serif:SystemFont
func _ready():
	if not serif:
		serif=SystemFont.new()
		serif.font_names=PackedStringArray(["Iowan Old Style","Palatino","Georgia","Liberation Serif","DejaVu Serif"])
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	caption.mouse_filter=MOUSE_FILTER_IGNORE
	caption.bbcode_enabled=true
	caption.scroll_active=false
	caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_override("normal_font",serif)
	caption.add_theme_color_override("default_color",UITokens.TEXT_PRIMARY)
	caption.add_theme_constant_override("line_separation",1)
	add_child(caption)
	mouse_filter=MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

# Una composición por zona visible de la carta. Solo se recompone al cambiar
# el texto, el espacio disponible o el tamaño de letra.
var letras:Dictionary={}
func _letter(text:String,area:Rect2,point:int,ink:Color):
	var font:=serif
	var anterior=letras.get(area)
	if anterior and anterior[0]==text and anterior[1]==point:
		anterior[2].draw(get_canvas_item(),anterior[3],ink)
		return
	var inicial=point
	var paragraph:=TextParagraph.new()
	paragraph.alignment=HORIZONTAL_ALIGNMENT_CENTER
	paragraph.width=area.size.x
	while point>6:
		paragraph.clear()
		paragraph.add_string(text,font,point)
		if paragraph.get_size().y<=area.size.y:break
		point-=1
	var origen=area.position+Vector2(0,(area.size.y-paragraph.get_size().y)/2)
	if letras.size()>=12:letras.clear()
	letras[area]=[text,inicial,paragraph,origen]
	paragraph.draw(get_canvas_item(),origen,ink)

func _rules(area:Rect2,point:int,desc:String):
	var key:=[area,point,desc]
	if caption.get_meta("layout",[])==key:return
	caption.set_meta("layout",key)
	caption.position=area.position
	caption.size=area.size
	caption.text=CombatPalette.words(desc)
	while point>=7:
		caption.add_theme_font_size_override("normal_font_size",point)
		if caption.get_content_height()<=area.size.y:break
		point-=1

func _draw():
	if not is_instance_valid(card) or not card.base_card_data:return
	if card.dealing and card.preparar_frente:return
	var offer:=card.view_mode==CardVisual.ViewMode.REWARD
	var u:=size.x/211.
	var box:=RitualDesign.box(Color("181411"),UITokens.BORDER_SUBTLE,1,0)
	box.set_corner_radius_all(roundi(12*u))
	box.shadow_size=roundi(8*u)
	box.shadow_color=Color("070307aa")
	draw_style_box(box,Rect2(Vector2.ZERO,size))
	var inset:=RitualDesign.box(Color.TRANSPARENT,Color("704524"),1,0)
	inset.set_corner_radius_all(roundi(8*u))
	draw_style_box(inset,Rect2(Vector2.ZERO,size).grow(-4*u))
	var art:=card.base_card_data.art_texture
	var w:=size.x
	var h:=size.y
	var arch:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var window:=Rect2(w*.04,h*.035,w*.92,h*.568)
	if art:
		var source:=art.get_size()
		var crop:=window.size/maxf(window.size.x/source.x,window.size.y/source.y)
		for j in 41:
			var a:=PI+j*PI/40.
			var v:=Vector2(.5+.5*cos(a),.38+.38*sin(a))
			arch.append(window.position+window.size*v)
		arch.append(window.end)
		arch.append(Vector2(window.position.x,window.end.y))
		# Conservar la pista narrativa en la ventana baja de la mano.
		var focal:=.42
		match card.base_card_data.id:
			"bv_medida","bv_replica": focal=.82
			"bv_segunda": focal=.29
			"bv_ceder": focal=.60
			"bv_quiebre","bv_retorno": focal=.52
		for pt in arch:uv.append(((pt-window.position)/window.size*crop+(source-crop)*Vector2(.5,focal))/source)
		draw_polygon(arch,PackedColorArray([Color.WHITE]),uv,art)
		var shade:=Color("100d13")
		draw_polygon([Vector2(w*.035,h*.36),Vector2(w*.965,h*.36),Vector2(w*.965,h*.60),Vector2(w*.035,h*.60)],[Color(shade,0),Color(shade,0),shade,shade])
		draw_polyline(arch.slice(0,41),GOLD,u*1.55,true)
	draw_rect(Rect2(6*u,h*.6,w-12*u,h*.36),Color("100d13"))
	for side in [-1,1]:
		var pt:=Vector2(w*.5,h*.955)
		var line:=PackedVector2Array()
		for pair in [Vector2(0,-.035),Vector2(.065,0),Vector2(.32,0),Vector2(.44,-.03),Vector2(.47,-.095)]:
			line.append(pt+pair*Vector2(side*w,h))
		draw_polyline(line,Color(GOLD,.76),u*1.25,true)
		Astro.star(self,pt+Vector2(side*w*.21,0),2.4*u,GOLD)
		draw_line(Vector2(w*.5,h*.625),Vector2(w*(.5+side*.42),h*.614),Color(GOLD,.7),u,true)
	Astro.star(self,Vector2(w*.5,h*.95),5.5*u,GOLD)
	var band:=Rect2(7*u,h*.493,w-14*u,h*.12)
	_letter(card.base_card_data.card_name,band,roundi(21*u),PAPER)
	var body:=Rect2(10*u,h*.634,w-20*u,h*.278)
	var sagrada:=card.card_data.is_sacred()
	var escuela=preload("res://scripts/cards/escuela.gd")
	var familia=escuela.grupo(card.base_card_data.id)
	if offer:
		var school:String=escuela.NAMES[familia]
		if sagrada:school+="  ·  Sagrada"
		var tag:=Rect2(45*u,6*u,w-90*u,20*u)
		draw_rect(tag,Color("120d10ef"))
		_letter(school,tag,roundi(11.5*u),PAPER)
		if card.get_index()==3:
			body.size.y-=31
			_letter("Eco  ·  −8 cordura",Rect2(6,size.y-59,size.x-12,31),20,CombatPalette.SANITY)
	if card.view_mode==CardVisual.ViewMode.DETAIL:
		_letter(card.type_label.text.trim_suffix(" · SAGRADA"),Rect2(7*u,h*.418,size.x-14*u,23*u),roundi(12*u),Color.WHITE)
	var desc:=card.description_label.get_parsed_text().strip_edges()
	var first:=desc.get_slice("\n",0)
	var guard:=first.ends_with(" BLOQUEO")
	if (guard or first.ends_with(" DAÑO")) and first.get_slice(" ",0).is_valid_int() and first.count(" ")==1:
		var ink:=CombatPalette.BLOCK if guard else UITokens.CAT_DAMAGE
		var line_h:=minf(h*.096,body.size.y*.42)
		var glifo:=Vector2(w*.19,body.position.y+line_h*.5)
		if guard:Pulso.pintar(self,glifo,23*u,"escudo",0.)
		else:Icon.symbol(self,glifo,"attack",ink,.66*u)
		_letter(first,Rect2(w*.255,body.position.y,w*.62,line_h),roundi(20*u),ink)
		body.position.y+=line_h
		body.size.y-=line_h
		desc=desc.trim_prefix(first).strip_edges()
	_rules(body,clampi(roundi(16*u),23,32) if offer else roundi(19*u),desc)
	var at:=Vector2(19,20)*u
	draw_circle(at,24*u,Color("0e0b0a"),true,-1,true)
	draw_circle(at,22*u,GOLD,true,-1,true)
	draw_circle(at,20*u,Color("102631"),true,-1,true)
	draw_arc(at,17*u,0.,TAU,48,Color("578184"),u,true)
	var color:=Color("92ffdc") if card._conviction_discount_active else PAPER
	if not card.is_playable:color=Color("ff9a86")
	Pulso.pintar(self,at-Vector2(9,0)*u,15*u,"energia",0.)
	_letter(card.cost_label.text,Rect2(at-Vector2(5,18)*u,Vector2(22,36)*u),roundi(25*u),color)
	# La montura cruza el bisel inferior, lejos de la cifra.
	if familia!=escuela.NEUTRAL or sagrada:
		escuela.pintar(self,escuela.CENTRO*u,escuela.RADIO*u,familia,sagrada,true)
	var level:=clampi(card.current_threshold,0,3)
	var tint:Color=[GOLD,Color("99dedb"),Color("ff916f"),Color("e1bdff")][level]
	at=Vector2(size.x-24*u,24*u)
	draw_circle(at,19*u,Color("130f12ed"))
	draw_arc(at,19*u,0.,TAU,40,tint,u,true)
	for i in level+1:
		var axis:=Vector2.from_angle(PI*.5+PI*i/(level+1.))*13*u
		draw_line(at-axis,at+axis,tint,1.6*u,true)
	draw_polyline(PackedVector2Array([at+Vector2.UP*9*u,at+Vector2.RIGHT*6*u,at+Vector2.DOWN*9*u,at+Vector2.LEFT*6*u,at+Vector2.UP*9*u]),tint,1.4*u,true)
