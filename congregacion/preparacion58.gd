extends Node2D
## Muestras de los mismos materiales, en el mismo viewport y detrás del escenario.
## Godot crea las variantes de dibujo al renderizarlas por primera vez.
static func preparar(k):
	if DisplayServer.get_name()=="headless":return
	var banco=Node2D.new()
	banco.name="Preparacion58"
	banco.z_index=-4000
	k.add_child(banco)
	for original in [k.golpe_fx.gas,k.masks.velo,k.masks.sima]:
		var muestra=ColorRect.new()
		muestra.mouse_filter=Control.MOUSE_FILTER_IGNORE
		muestra.size=Vector2(3,3)
		muestra.material=original.material
		banco.add_child(muestra)
	# La rotura usa un polígono texturizado con el material de las caras.
	var fragmento=Node2D.new()
	fragmento.material=k.masks.material
	banco.add_child(fragmento)
	fragmento.draw.connect(func():
		var tri=PackedVector2Array([Vector2.ZERO,Vector2(3,0),Vector2(0,3)])
		fragmento.draw_polygon(tri,PackedColorArray([Color.WHITE]),tri,k.masks.FACES)
		fragmento.draw_circle(Vector2(2,2),1.,Color.BLACK))
	var mente=ColorRect.new()
	mente.mouse_filter=Control.MOUSE_FILTER_IGNORE
	mente.size=Vector2(3,3)
	mente.material=ShaderMaterial.new()
	mente.material.shader=preload("res://shaders/sanity_effects.gdshader")
	banco.add_child(mente)
	var ojo=k.c.madness_eye
	if ojo and ojo.socket_paint:
		var iris=TextureRect.new()
		iris.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		iris.texture=ojo.socket_paint.texture
		iris.material=ojo.socket_paint.material
		iris.size=Vector2(3,3)
		iris.mouse_filter=Control.MOUSE_FILTER_IGNORE
		banco.add_child(iris)
	RenderingServer.frame_post_draw.connect(banco.queue_free,CONNECT_ONE_SHOT)

# El velo oculta estas muestras en el mismo viewport MSAA del combate.
# Distribuir las primeras compilaciones de Metal entre los pasos del HUD.
static func anticipar(combate:Node):
	const Mascaras = preload("res://congregacion/mascara.gd")
	var tela := MeshInstance2D.new()
	tela.texture = Mascaras.CLOTH
	tela.mesh = Mascaras.preparar_manto(0)
	tela.scale = Vector2(.003,.003)
	tela.material = ShaderMaterial.new()
	tela.material.shader = preload("res://congregacion/escena.gdshader")
	combate.add_child(tela)
	RenderingServer.frame_post_draw.connect(tela.queue_free,CONNECT_ONE_SHOT)
	for grupo in [
		[preload("res://congregacion/portal.gdshader"),preload("res://congregacion/sima.gdshader")],
		[preload("res://congregacion/ceniza.gdshader"),preload("res://congregacion/velo.gdshader")],
	]:
		await combate.get_tree().process_frame
		if not is_instance_valid(combate) or not combate.is_inside_tree():return
		for shader in grupo:
			var muestra:=ColorRect.new()
			muestra.mouse_filter=Control.MOUSE_FILTER_IGNORE
			muestra.size=Vector2(3,3)
			muestra.material=ShaderMaterial.new()
			muestra.material.shader=shader
			combate.add_child(muestra)
			RenderingServer.frame_post_draw.connect(muestra.queue_free,CONNECT_ONE_SHOT)
