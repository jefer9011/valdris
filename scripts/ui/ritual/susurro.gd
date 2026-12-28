extends RichTextLabel
## Cada glifo conserva su posición en el párrafo. La tinta aparece antes de asentarse.
const PALETTE = {
	"deuda|sangre|muerte|muertos|herida|diente|dientes|huesos|ataúd|mordiscos|hambre|olvido|espada|cuchillo":Color("f3997e"),
	"cordura|voz|voces|sombra|susurro|silencio|nombre|nombres|ojo|velo|niebla|ecos|eco|barca|reflejo|ausente|llanto":Color("cda6fb"),
	"oro|pan|hogaza|hogazas|campana|moneda|monedas|grano|fuego|humo|bronce|trigo|miel|lumbre|campanero|jornal|luz|paga|vela|corteza|polilla|polillas":Color("ffcd72"),
	"vida|agua|río|orilla|aliento|lágrimas|sal|lluvia|raíces":Color("8cd8cb")
}
class Ink extends RichTextEffect:
	var bbcode="susurro"
	var times:=PackedFloat32Array()
	var colors:Dictionary={}
	func _process_custom_fx(fx:CharFXTransform)->bool:
		var i:=fx.range.x
		if i>=times.size():return true
		var age:=fx.elapsed_time-times[i]
		var opacity:=smoothstep(0.,.135,age)
		if colors.has(i):
			fx.color=colors[i]
			var tremor:=1.-smoothstep(.32,1.85,age)
			fx.offset=Vector2(sin(i*3.1+age*28.),cos(i*4.2+age*34.))*tremor*1.34
		fx.offset.y+=(1.-opacity)*3.
		fx.color.a*=opacity
		return true

var ink:=Ink.new()
var prose:=""
var end_timer:Tween
func _init():
	fit_content=true
	scroll_active=false
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_theme_font_override("normal_font",RitualDesign.heading_font())
	add_theme_color_override("default_color",Color("dfd4c2"))
	add_theme_constant_override("line_separation",5)
	install_effect(ink)

func write(body:String,points:int,animate:bool):
	if end_timer:end_timer.kill()
	clear()
	prose=body
	ink.times.clear()
	ink.colors.clear()
	add_theme_font_size_override("normal_font_size",points)
	var terms:=RegEx.new()
	terms.compile("(?i)\\b("+ "|".join(PALETTE.keys()) +")\\b")
	var seen:={}
	for hit in terms.search_all(body):
		var word:=hit.get_string().to_lower()
		if seen.has(word):continue
		for group in PALETTE:
			if word in group.split("|"):
				for i in range(hit.get_start(),hit.get_end()):ink.colors[i]=PALETTE[group]
				break
		seen[word]=true
		if seen.size()>=2:break
	if not animate:
		settle()
		return
	var stamp:=0.
	for letter in body:
		ink.times.append(stamp)
		stamp+=.012+(.11 if letter in ".!?\n" else (.045 if letter in ",…" else 0.))
	var speed:=minf(1.,2.45/maxf(.1,stamp))
	for i in ink.times.size():ink.times[i]*=speed
	push_customfx(ink,{})
	add_text(body)
	pop()
	mouse_filter=Control.MOUSE_FILTER_STOP
	end_timer=create_tween()
	end_timer.tween_interval(stamp*speed+2.)
	end_timer.tween_callback(settle)

func _gui_input(event):
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		accept_event()
		if end_timer:end_timer.kill()
		settle()

func settle():
	clear()
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	var prev=0
	while prev<prose.length():
		var at=prev+1
		var color=ink.colors.get(prev)
		while at<prose.length() and ink.colors.get(at)==color:at+=1
		if color:push_color(color)
		add_text(prose.substr(prev,at-prev))
		if color:pop()
		prev=at
