extends Node2D
## Coordenadas de la ilustración original. El reloj y el azar son locales al menú.
const TAM := Vector2(1672,941)
const RITMO := [435.,495.,549.,603.,658.]
const ORIGEN := Vector2(1353,70)
const FIN := 20.55
const ANCHOS := [216.,280.,193.,157.,105.]
const PINCEL := preload("pincel.png")
const ROTULOS := preload("rotulos.png")
const TITULO := preload("titulo.png")
const Ambiente := preload("ambiente.gd")
var sonido := Ambiente.new()
var azar := RandomNumberGenerator.new()
var reloj := 0.
var proxima := 0.
var visita := -100.
var sono := false
var pausa := false
var archivo := false
var lectura := false
var activa := 0
var cambio := -1.
var pulso := -10.
var toque := -10.
var golpes: Array[float] = []
var impulsos: Array[float] = []
var motas: Array[Vector4] = []
var mano: Sprite2D
var peso: Sprite2D
var velo: ShaderMaterial
var agua: ShaderMaterial
var bruma: ShaderMaterial
var tinta := Node2D.new()
var opacidad := 1.

func _capa(tex: Texture2D, pos: Vector2, shader: Shader = null) -> Sprite2D:
	var s := Sprite2D.new()
	s.centered = false
	s.texture = tex
	s.position = pos
	if shader:
		var mat := ShaderMaterial.new()
		mat.shader = shader
		s.material = mat
	add_child(s)
	return s

func _ready() -> void:
	azar.randomize()
	proxima = azar.randf_range(9.,16.)
	add_child(sonido)
	_capa(preload("fondo.png"),Vector2.ZERO)
	mano = _capa(preload("mano.png"),Vector2(1494,316))
	mano.hframes = 16
	mano.vframes = 14
	mano.hide()
	var niebla := _capa(preload("limites.png"),Vector2(542,0),preload("niebla.gdshader"))
	niebla.scale = Vector2(2,779./330.)
	bruma = niebla.material
	bruma.set_shader_parameter("nube",preload("nube.png"))
	velo = _capa(preload("tela.png"),Vector2(510,0),preload("tela.gdshader")).material
	velo.set_shader_parameter("viento",preload("viento.png"))
	peso = _capa(preload("colgante.png"),ORIGEN)
	peso.offset = Vector2(-12,-2)
	agua = _capa(preload("agua.png"),Vector2(448,765),preload("agua.gdshader")).material
	add_child(tinta)
	tinta.draw.connect(_dibujar)
	for i in 32:
		motas.append(Vector4(azar.randf(),azar.randf(),azar.randf(),azar.randf()))
	_avanzar(0.)

func elegir(i: int) -> void:
	if i == activa: return
	activa = i
	cambio = reloj
	sonido.papel(i)
	tinta.queue_redraw()

func confirmar() -> void:
	pulso = reloj
	sonido.efecto(Ambiente.ELEGIR)

func amuleto() -> Vector2:
	return ORIGEN + Vector2(0,214).rotated(peso.rotation)

func llamar(directo := false) -> void:
	var ahora := Time.get_ticks_msec()*.001
	while not golpes.is_empty() and ahora-golpes[0]>8.:
		golpes.pop_front()
	golpes.append(ahora)
	var tercera := directo or golpes.size()>=3
	sonido.efecto(Ambiente.ECO if tercera else Ambiente.TOQUE)
	if not pausa:
		toque = reloj
		impulsos.append(reloj)
	if tercera:
		golpes.clear()
		_invocar()

func _invocar() -> void:
	if reloj-visita < FIN: return
	visita = reloj
	sono = false
	proxima = visita + FIN + azar.randf_range(45.,95.)
	if pausa:
		visita -= 3.5
		_actualizar_mano()
		var inicio := visita
		get_tree().create_timer(18.5).timeout.connect(func():
			if pausa and visita == inicio:
				visita = -100.
				mano.hide())

func _actualizar_mano() -> void:
	var edad := reloj-visita
	mano.visible = edad>=0. and edad<FIN
	if not mano.visible: return
	if edad>=2.21 and not sono:
		sono = true
		sonido.roce()
	# La misma secuencia de falanges y sombra del ensayo. Los dedos no resbalan.
	if edad<3.5:
		mano.frame = int(edad*24.)
	elif edad<18.5:
		mano.frame = 84+int((edad-3.5)*80./15.)
	else:
		mano.frame = 164+int((edad-18.5)*24.)

func _arco(t: float) -> float:
	if t<0. or t>7.: return 0.
	return exp(-.58*t)*sin(t*3.96)*(1.-smoothstep(5.5,7.,t))

func _avanzar(dt: float) -> void:
	reloj += dt
	if reloj>=proxima: _invocar()
	_actualizar_mano()
	var u := fmod(reloj,54.)
	var a := .146*_arco(u-1.15)-.095*_arco(u-11.9)+.122*_arco(u-26.8)-.064*_arco(u-34.4)+.148*_arco(u-45.)
	var suma := 0.
	while not impulsos.is_empty() and reloj-impulsos[0]>7.:
		impulsos.pop_front()
	for t in impulsos:
		suma -= 1.28*_arco(reloj-t)
	peso.rotation = -a-.119*tanh(suma)
	peso.scale.x = 1.+.16*sin(12.*peso.rotation)
	peso.modulate = Color.WHITE*(1.+.45*exp(-2.*(reloj-toque)))
	velo.set_shader_parameter("estado",fmod(reloj*12.,256.))
	agua.set_shader_parameter("reloj",reloj)
	agua.set_shader_parameter("golpe",minf(3.,reloj-maxf(toque,pulso)))
	bruma.set_shader_parameter("reloj",reloj)
	bruma.set_shader_parameter("impulso",_destello())
	tinta.queue_redraw()

func _process(dt: float) -> void:
	if not pausa and not lectura and not archivo and (DisplayServer.get_name()=="headless" or get_window().mode != Window.MODE_MINIMIZED):
		_avanzar(minf(dt,.1))
	else:
		tinta.queue_redraw()

func _destello() -> float:
	var t := reloj-pulso
	return minf(1.,8.*t)*exp(-2.55*t)

func _dibujar() -> void:
	if archivo:
		tinta.draw_rect(Rect2(Vector2.ZERO,TAM),Color(.035,.024,.018,.69))
		return
	for v in motas:
		var k := fposmod(v.y+reloj*(.023+.026*v.z),1.)
		var punto := Vector2(645.+865.*v.x-74.*k+11.*sin(reloj*.59+v.w*12.),734.-445.*k+12.*cos(reloj*1.1+v.y*46.))
		tinta.draw_rect(Rect2(punto,Vector2(.8+1.8*v.w,.7+1.1*v.w)),Color(Color("dac997"),(.18+.36*v.w)*sin(PI*k)*(.65+.35*sin(reloj*2.+37.*v.y))))
	for j in 95:
		var a := fmod(j*79.17,1.)
		var b := fmod(j*.7637,1.)
		var f := fmod(a+reloj*.193+.15*b,1.)
		var p := Vector2(553.+1085.*b+14.*f,779.+147.*a+6.*f)
		var luz := pow(sin(PI*f),6.)*(.1+.28*b)
		tinta.draw_line(p,p+Vector2(2.+10.*a*sin(PI*f),.24),Color(Color("bda15b"),luz),.92,true)
	var blanco := Color(1,1,1,opacidad)
	tinta.draw_texture_rect(TITULO,Rect2(Vector2(310.-323.*.78,218.*.78),TITULO.get_size()*.78),false,blanco)
	var f := smoothstep(0.,.18,reloj-cambio)
	for i in 5:
		var y: float = RITMO[i]
		var on := i==activa
		var x := 310.+(.78*(10.+4.*(1.-f)) if on else 0.)
		if on:
			var factor := (.88+.12*f)*(1.-.05*_destello())
			var w := 510.*.78*factor*(.75 if i==4 else (.85 if i==3 else 1.))
			var h := 76.*.78*.93*factor
			tinta.draw_texture_rect(PINCEL,Rect2(300.64-w*.5,y-h*.5,w,h),false,Color(blanco,opacidad*(.79+.21*f)))
			var centro := Vector2(x-(ANCHOS[i]*.5+30.)*.78,y)
			var estrella := PackedVector2Array()
			for j in 8:
				var radio := (.27 if j%2 else 1.)*(17.5+sin(reloj*2.6)*1.2+5.*_destello())*.78
				estrella.append(centro+Vector2.from_angle(j*PI/4.)*radio)
			tinta.draw_colored_polygon(estrella,Color(Color("c5a132"),opacidad*.92))
		tinta.draw_texture_rect_region(ROTULOS,Rect2(x-117.,y-23.4,234,46.8),Rect2(300 if on else 0,i*60,300,60),blanco)
	tinta.draw_rect(Rect2(Vector2.ZERO,TAM),Color(.01,.01,.005,.18*_destello()))
	_altavoz()

func _altavoz() -> void:
	var pos := Vector2(1598,874)
	var color := Color(Color("d3b868"),.92 if sonido.silenciado else .56)
	tinta.draw_set_transform(pos,0.,Vector2.ONE*1.15)
	tinta.draw_polyline(PackedVector2Array([Vector2(3,10),Vector2(8,10),Vector2(14,5),Vector2(14,21),Vector2(8,16),Vector2(3,16),Vector2(3,10)]),color,1.5,true)
	for r in [6,11]:
		tinta.draw_arc(Vector2(15,13),r,-.85,.85,15,color,1.5,true)
	if sonido.silenciado: tinta.draw_line(Vector2(4,24),Vector2(28,2),color,1.5,true)
	tinta.draw_set_transform(Vector2.ZERO)
