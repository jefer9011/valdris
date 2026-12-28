extends RichTextLabel
## El icono y su palabra viajan juntos aunque cambie el ancho del texto.
const Whisper=preload("res://scripts/ui/ritual/susurro.gd")
const SIGNS={
	"bloqueo|bloqueos|bloquear":["93cded","M3 5L12 2L21 5L20 14L12 22L4 14Z M12 3V20 M6 9H18"],
	"ataque|ataques|atacar|daño":["ff9475","M7 14L18 3L22 2L21 6L10 17 M4 12L12 20 M3 21L8 16"],
	"vida|vidas|pv|cura|curar":["8cd8bb","M12 21L3 11Q0 2 8 4L12 8L16 4Q24 2 21 11Z M12 10V16 M9 13H15"],
	"cordura|locura":["d2aeff","M1 12Q12 -2 23 12Q12 26 1 12Z M12 8L15 12L12 16L9 12Z"],
	"fuerza|energía|oro":["ffcd72","M12 1L15 9L22 12L15 15L12 23L9 15L2 12L9 9Z"]
}
static var icons:Dictionary={}
var ink:=Whisper.Ink.new()

func write(value:String):
	name="Inscripcion"
	mouse_filter=MOUSE_FILTER_IGNORE
	scroll_active=false
	horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	position=Vector2(-2,348)
	size=Vector2(344,146)
	add_theme_font_override("normal_font",RitualDesign.heading_font())
	add_theme_color_override("default_color",Color("eedfc7"))
	add_theme_constant_override("line_separation",2)
	var points:=23 if value.length()<92 else 21
	add_theme_font_size_override("normal_font_size",points)
	var terms:=RegEx.new()
	terms.compile("(?i)\\b("+"|".join(SIGNS.keys())+")\\b")
	var animate:=MapRitualDesign.motion_enabled
	if animate:
		install_effect(ink)
		push_customfx(ink,{})
	var prev:=0
	var seen:={}
	for hit in terms.search_all(value):
		_phrase(value.substr(prev,hit.get_start()-prev))
		for group in SIGNS:
			if hit.get_string().to_lower() not in group.split("|"): continue
			var tone:=Color(SIGNS[group][0])
			if not icons.has(group):
				var image:=Image.new()
				var svg:='<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 24 24"><path fill="none" stroke="white" stroke-width="2" stroke-linejoin="round" stroke-linecap="round" d="%s"/></svg>'%SIGNS[group][1]
				if image.load_svg_from_string(svg)==OK:icons[group]=ImageTexture.create_from_image(image)
			var prefix:=""
			if icons.has(group) and not seen.has(group):
				seen[group]=true
				prefix=" "
				add_image(icons[group],19,19,tone,INLINE_ALIGNMENT_CENTER)
				ink.times.append(.24+ink.times.size()*.011)
			push_color(tone)
			_phrase(prefix+hit.get_string(),tone)
			pop()
			break
		prev=hit.get_end()
	_phrase(value.substr(prev))
	if animate:
		pop()
		visible_characters=0
		var reveal:=create_tween()
		reveal.tween_property(self,"visible_characters",get_total_character_count(),.011*ink.times.size()).set_delay(.24)
		reveal.tween_callback(func(): visible_characters=-1)
	while get_content_height()>size.y and points>17:
		points-=1
		add_theme_font_size_override("normal_font_size",points)

func _phrase(value:String,tone:=Color.TRANSPARENT):
	for letter in value:
		if tone.a>0.:ink.colors[ink.times.size()]=tone
		ink.times.append(.24+ink.times.size()*.011)
	add_text(value)
