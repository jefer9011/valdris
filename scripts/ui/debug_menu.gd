class_name DebugMenuUI
extends CanvasLayer

## Menú de desarrollador para pruebas rápidas.

signal set_sanity_requested(value: int)
signal add_energy_requested(amount: int)
signal kill_enemy_requested
signal force_transformations_requested
signal fill_codex_requested
signal add_all_cards_requested
signal force_boss_fight_requested
signal reset_progression_requested
signal force_event_requested(event_id: String)

@onready var panel: PanelContainer = %DebugPanel
@onready var toggle_btn: Button = %ToggleDebugBtn

func _ready() -> void:
	panel.visible = false
	_crear_catalogo()
	if RunState.dev_duel:
		for key in ["ResetProgression", "FillCodex", "ForceBossFight"]:
			panel.get_node("Margin/VBox/" + key).disabled = true
	_ajustar_panel.call_deferred()

func _on_toggle_debug_btn_pressed() -> void:
	panel.visible = !panel.visible

func _on_sanity_100_pressed() -> void:
	set_sanity_requested.emit(100)

func _on_sanity_70_pressed() -> void:
	set_sanity_requested.emit(70)

func _on_sanity_45_pressed() -> void:
	set_sanity_requested.emit(45)

func _on_sanity_20_pressed() -> void:
	set_sanity_requested.emit(20)

func _on_add_energy_pressed() -> void:
	add_energy_requested.emit(3)

func _on_kill_enemy_pressed() -> void:
	kill_enemy_requested.emit()

func _on_force_transformations_pressed() -> void:
	force_transformations_requested.emit()

func _on_fill_codex_pressed() -> void:
	fill_codex_requested.emit()

func _on_add_all_cards_pressed() -> void:
	add_all_cards_requested.emit()

func _on_force_boss_pressed() -> void:
	force_boss_fight_requested.emit()

func _on_reset_progression_pressed() -> void:
	reset_progression_requested.emit()

func _on_force_event_random_pressed() -> void:
	force_event_requested.emit("")

func _on_force_event_dice_pressed() -> void:
	force_event_requested.emit("dados_del_destino")

func _on_force_event_pairs_pressed() -> void:
	force_event_requested.emit("el_archivo_de_simbolos")

func _on_force_event_roulette_pressed() -> void:
	force_event_requested.emit("ruleta_de_carcosa")

func _on_force_event_doors_pressed() -> void:
	force_event_requested.emit("tres_puertas_hali")

# Los botones originales conservan sus señales. La galería usa los capítulos
# de campaña, pero no llama a apply ni escribe la memoria de La Escucha.
const CAPITULOS = ["pozo","mercader","oraculo","teatro","grajo","campana","barca","velo","bronce","aula","cisterna","callador","luto"]
var catalogo:OptionButton
var abrir:Button
var visor:CanvasLayer
var pausa_previa:=false

func instalar_duelos(iniciar: Callable) -> void:
	var lista: VBoxContainer = panel.get_node("Margin/VBox")
	var fondo := RitualDesign.reading_panel(RitualDesign.GOLD, 6)
	fondo.bg_color = Color("100d16f5")
	panel.add_theme_stylebox_override("panel", fondo)
	var bloque := VBoxContainer.new()
	bloque.name = "Duelos"
	lista.add_child(bloque)
	lista.move_child(bloque, 0)
	var titulo := Label.new()
	titulo.text = "COMBATES  ·  SIN GUARDAR"
	titulo.add_theme_color_override("font_color", Color("edca85"))
	bloque.add_child(titulo)
	var nombres := {
		"capitan":"Capitán del Velo", "bailarin":"Bailarín del Velo",
		"coro":"La Congregación · 7 máscaras", "testigo":"Testigo de la Obra",
		"pesador":"Juez de Lutos",
		"cosechador":"Cosechador", "interprete":"Intérprete del Umbral",
		"segador":"Segador", "jauria":"Jauría", "palido":"Caballero Pálido"
	}
	var otros := OptionButton.new()
	otros.name = "OtrosCombates"
	otros.add_item("Otros combates…")
	for clave in nombres:
		if clave in ["capitan", "bailarin", "coro"]:
			var boton := Button.new()
			boton.name = clave
			boton.text = nombres[clave]
			boton.custom_minimum_size.y = 40
			boton.theme = RitualDesign.get_theme()
			boton.theme_type_variation = "RitualSecondary"
			boton.pressed.connect(iniciar.bind(clave))
			bloque.add_child(boton)
		else:
			otros.add_item(nombres[clave])
			otros.set_item_metadata(otros.item_count - 1, clave)
	otros.item_selected.connect(func(i):
		if i > 0: iniciar.call(otros.get_item_metadata(i))
	)
	bloque.add_child(otros)
	lista.get_node("ForceBossFight").text = "La Congregación · clásica"
	force_boss_fight_requested.connect(iniciar.bind("clasica"))
	panel.visibility_changed.connect(func():
		if panel.visible:
			bloque.get_node("capitan").grab_focus()
			var scroll := panel.get_child(0) as ScrollContainer
			if scroll: scroll.set_deferred("scroll_vertical", 0)
	)

func _crear_catalogo():
	var lista:VBoxContainer=panel.get_node("Margin/VBox")
	var titulo=Label.new()
	titulo.text="ANILLO VERDE  ·  ENSAYOS"
	titulo.add_theme_color_override("font_color",Color("edca85"))
	catalogo=OptionButton.new()
	catalogo.name="Capitulos"
	catalogo.fit_to_longest_item=false
	catalogo.clip_text=true
	catalogo.item_selected.connect(func(_i):abrir.grab_focus())
	abrir=Button.new()
	abrir.name="AbrirAugurio"
	abrir.text="Probar augurio · sin guardar"
	abrir.pressed.connect(_abrir_augurio)
	for control in [abrir,catalogo,titulo]:
		lista.add_child(control)
		lista.move_child(control,0)
	# Cargar los textos e ilustraciones solo cuando se abre DEV.
	panel.visibility_changed.connect(_titulos)

func _titulos():
	if not panel.visible or catalogo.item_count>0:return
	var libro=load("res://scripts/map/augurios.gd")
	for clave in CAPITULOS:
		var texto="La cisterna del teatro" if clave=="cisterna" else libro.chapter(clave).title
		catalogo.add_item(texto)

func _ajustar_panel():
	# El HUD de combate ya instala su propio ScrollContainer.
	var margen=panel.get_node_or_null("Margin")
	if not margen:return
	var scroll=ScrollContainer.new()
	scroll.follow_focus = true
	scroll.name = "ScrollDEV"
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	margen.reparent(scroll,false)
	margen.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	panel.offset_left=-438
	panel.offset_right=-36
	panel.offset_top=105
	panel.offset_bottom=-92

func _abrir_augurio():
	if is_instance_valid(visor) or catalogo.selected<0:return
	var clave=CAPITULOS[catalogo.selected]
	pausa_previa=get_tree().paused
	panel.hide()
	visor=CanvasLayer.new()
	visor.name="EnsayoDEV"
	visor.layer=168
	visor.process_mode=Node.PROCESS_MODE_ALWAYS
	add_child(visor)
	get_tree().paused=true
	var salir=Button.new()
	salir.text="Cerrar ensayo"
	salir.theme=RitualDesign.get_theme()
	salir.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	salir.position=Vector2(-252,24)
	salir.size=Vector2(222,45)
	salir.pressed.connect(_cerrar_augurio)
	if clave=="cisterna":
		var pozo=load("res://congregacion/cisterna57.gd").new()
		pozo.vista_dev=true
		pozo.continuar.connect(func(_memoria):_cerrar_augurio(),CONNECT_ONE_SHOT)
		visor.add_child(pozo)
		visor.add_child(salir)
	else:
		var capitulo=load("res://scripts/map/augurios.gd").new()
		visor.add_child(capitulo)
		var page=await preload("res://scripts/ui/ritual/umbral.gd").turn(capitulo.illustration(clave),clave)
		if page:page.reveal()
		if not is_instance_valid(capitulo):return
		capitulo.show_chapter(clave,MapRitualDesign.motion_enabled)
		capitulo.layer=169
		capitulo.add_child(salir)
		capitulo.chosen.connect(_responder.bind(capitulo),CONNECT_ONE_SHOT)
	salir.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT,Control.PRESET_MODE_KEEP_SIZE,22)

func _responder(opcion:Dictionary,capitulo):
	if not opcion.is_empty():await capitulo.conclude(opcion)
	_cerrar_augurio()

func _cerrar_augurio():
	if not is_instance_valid(visor):return
	visor.queue_free()
	visor=null
	get_tree().paused=pausa_previa
	panel.show()
	catalogo.grab_focus()

func _exit_tree():
	if is_instance_valid(visor):get_tree().paused=pausa_previa
