extends RefCounted

const Afinidad = preload("res://scripts/cards/afinidad_mazo.gd")
const Laton = preload("res://scripts/ui/laton_carta.gd")
const Cita = preload("res://scripts/ui/ritual/carta_citada.gd")

static func grupos(actual: CardData, fuentes: Array[CardData]) -> Dictionary:
	var filas := {}
	for antes in [true, false]:
		for otra in fuentes:
			if otra.id == actual.id:
				continue
			var efecto := Afinidad.efecto(otra, actual) if antes else Afinidad.efecto(actual, otra)
			if efecto.is_empty():
				continue
			var orden := "ANTES" if antes else "DESPUÉS"
			if efecto.begins_with("Conserva la carta"):
				orden = "EN MANO" if not antes else "EN JUEGO"
			var clave := orden + efecto
			if not filas.has(clave):
				filas[clave] = {"orden": orden, "efecto": efecto, "cartas": []}
			filas[clave].cartas.append(otra)
	return filas

static func mostrar(panel: CardReadingPanel, actual: CardData, fuentes: Array[CardData], partida: bool):
	var bloque := VBoxContainer.new()
	bloque.add_theme_constant_override("separation", 9)
	panel.content.add_child(bloque)
	panel.content.move_child(bloque, 2)
	panel.scroll.follow_focus = true
	var cabecera := HBoxContainer.new()
	bloque.add_child(cabecera)
	var icono := Control.new()
	icono.custom_minimum_size = Vector2(30, 26)
	cabecera.add_child(icono)
	icono.draw.connect(Laton.glifo.bind(icono, "Sinergias", RitualDesign.GOLD))
	var titulo := "SINERGIAS DEL MAZO" if partida else "SINERGIAS ENTRE RESCATADAS"
	cabecera.add_child(RitualDesign.label(titulo, 16, RitualDesign.GOLD))
	for grupo in grupos(actual, fuentes).values():
		var caja := PanelContainer.new()
		caja.add_theme_stylebox_override("panel", RitualDesign.box(Color("cc995510"), Color("bb955b60"), 1, 11))
		bloque.add_child(caja)
		var fila := VBoxContainer.new()
		caja.add_child(fila)
		var nombres := HFlowContainer.new()
		nombres.add_theme_constant_override("h_separation", 10)
		fila.add_child(nombres)
		var orden := RitualDesign.label(grupo.orden, 14, Color("c1ac90"))
		orden.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		nombres.add_child(orden)
		for data in grupo.cartas:
			var enlace := Button.new()
			enlace.flat = true
			enlace.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			enlace.text = data.card_name
			enlace.add_theme_font_override("font", RitualDesign.heading_font())
			enlace.add_theme_font_size_override("font_size", 19)
			enlace.add_theme_color_override("font_color", RitualDesign.GOLD)
			nombres.add_child(enlace)
			Cita.asociar(enlace, data, true)
		fila.add_child(panel.regla(grupo.efecto, 18))
