extends CanvasLayer
## La elección se graba una sola vez. Volver a ver el gesto no vuelve a decidir.
signal continued
const NAMES = ["Descanso","Silencio","El primer testimonio"]
const ACTIONS = ["Concederle descanso","Abandonarlo","Escuchar su testimonio"]
const LINES = [
	"Al terminar la plegaria, la mano se abre del todo. Entre los dedos se deshace un hilo de oro.",
	"Clea cruza el umbral. A sus espaldas, una uña empieza a escribir sobre la piedra.",
	"«Nos pidieron que mirásemos la Obra hasta el final. Cuando cerré los ojos por primera vez, alguien siguió mirando por mí.»"
]
const ECHOES = [
	"En la palma de Clea aún queda la marca del hilo de oro.",
	"En la piedra, Clea reconoce el surco de aquella uña. Esta vez sabe dónde empieza.",
	"Antes de que el hombre abra la boca, Clea recuerda la frase que nunca terminó."
]
const TINT = [Color("#e3be79"),Color("#c2bfba"),Color("#dac3fb")]
const TIME = [3.45,3.69,4.55]
const PAGES = [1,3,3,4]
var choice := -1
var heard := false
var done := false
var closing := false
var elapsed := 0.0
var encounter_id := ""
var stage := Control.new()
var figure := TextureRect.new()
var atlas := AtlasTexture.new()
var sheets: Array[Texture2D] = []
var caption: Label
var title: Label
var story: Label
var hint: Label
var actions := VBoxContainer.new()
var after := VBoxContainer.new()
var dusk := ColorRect.new()
var previous_frame := -1

func open(mind: int) -> void:
	layer = 135
	heard = mind < 25
	if not RunState.run_metrics.has("witness_id"):
		RunState.record_metric("witness_enter")
		RunState.run_metrics["witness_id"] = Crypto.new().generate_random_bytes(16).hex_encode()
	encounter_id = RunState.run_metrics.witness_id
	var memory := ProgressionManager.witness_memory
	var prior := int(memory.get("last",-1))
	var cover := ColorRect.new()
	cover.color = Color("#0e0a0b")
	add_child(cover)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.add_child(stage)
	stage.size = Vector2(1920,1080)
	stage.clip_contents = true
	cover.resized.connect(fit)
	fit()
	var bg := TextureRect.new()
	bg.texture = preload("res://art/testigo/capilla.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(0.58,0.51,0.48)
	place(bg,Vector2.ZERO,stage.size)
	var shade := GradientTexture2D.new()
	shade.gradient = Gradient.new()
	shade.gradient.offsets = PackedFloat32Array([0.0,0.28,0.62,1.0])
	shade.gradient.colors = PackedColorArray([Color("100c0b"),Color("100c0bf9"),Color("100c0b30"),Color("100c0b70")])
	var veil := TextureRect.new()
	veil.texture = shade
	place(veil,Vector2.ZERO,stage.size)
	dusk.color = Color.TRANSPARENT
	place(dusk,Vector2.ZERO,stage.size)
	figure.texture = atlas
	figure.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	place(figure,Vector2(646,4),Vector2(1280,1040))
	for margin in [29,36]:
		var border := Panel.new()
		border.add_theme_stylebox_override("panel",RitualDesign.box(Color.TRANSPARENT,Color("b7915655"),1,0))
		place(border,Vector2.ONE*margin,stage.size-Vector2.ONE*margin*2)
	caption = label("✧    ANILLO I     /     EL TESTIGO DE LA OBRA",22,134,50,RitualDesign.GOLD)
	title = label("Cuando se cortan los hilos",59,198,94,Color("#ffeac3"))
	story = label("El ojo se apaga. El hombre sigue respirando. Despacio, como si acabara de recordar el gesto, abre una mano.",31,322,240,RitualDesign.IVORY)
	place(actions,Vector2(117,517),Vector2(690,0))
	for i in (3 if heard else 2):
		button(actions,["Ⅰ","Ⅱ","Ⅲ"][i]+"      "+ACTIONS[i],choose.bind(i))
	hint = label("Reconoces las tres palabras del Umbral." if heard else "El testimonio se revela con menos de 25 de cordura.",24,802,84,RitualDesign.MUTED)
	if prior in [0,1,2] and memory.get("encounter","") != encounter_id:
		label(ECHOES[prior],24,893,106,TINT[prior]).size.x = 590
	place(after,Vector2(117,625),Vector2(650,0))
	button(after,"Continuar     ›     Recoger la recompensa",finish)
	button(after,"Repetir el gesto",replay)
	after.hide()
	if memory.get("encounter","") == encounter_id and prior in [0,1,2]:
		choice = prior
		record_once()
		replay()
	else:
		load_clip()
		preload("res://scripts/ui/ritual/foco_eleccion.gd").preparar(actions.get_child(0))
	stage.modulate.a = 0
	create_tween().tween_property(stage,"modulate:a",1.0,0.38)

func fit() -> void:
	var view := get_viewport().get_visible_rect().size
	stage.scale = Vector2.ONE*minf(view.x/1920.0,view.y/1080.0)
	stage.position = (view-stage.size*stage.scale)*0.5

func place(item: Control, pos: Vector2, extent: Vector2) -> void:
	stage.add_child(item)
	item.position = pos
	item.size = extent
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE

func label(text: String, font_size: int, y: float, height: float, color: Color) -> Label:
	var item := RitualDesign.label(text,font_size,color,true)
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	place(item,Vector2(118,y),Vector2(760,height))
	return item

func button(box: VBoxContainer, text: String, callback: Callable) -> void:
	var item := Button.new()
	item.text = text
	item.alignment = HORIZONTAL_ALIGNMENT_LEFT
	item.custom_minimum_size.y = 80
	item.add_theme_font_override("font",RitualDesign.heading_font())
	item.add_theme_font_size_override("font_size",29)
	item.add_theme_color_override("font_color",RitualDesign.IVORY)
	for state in ["normal","hover","pressed","focus"]:
		var style := RitualDesign.box(Color("ca9f521e") if state != "normal" else Color("130e0d50"),Color("bd9f6659"),0,19)
		style.border_width_top = 1
		if state != "normal":
			style.border_width_left = 3
			style.border_color = RitualDesign.GOLD
		item.add_theme_stylebox_override(state,style)
	item.pressed.connect(callback)
	item.mouse_entered.connect(item.grab_focus)
	box.add_child(item)

func choose(index: int) -> void:
	if choice != -1 or index not in [0,1,2] or (index == 2 and not heard): return
	var old := ProgressionManager.witness_memory
	var memory := old.duplicate(true)
	memory["last"] = index
	memory["encounter"] = encounter_id
	memory["seen"] = int(old.get("seen",0)) | (1 << index)
	ProgressionManager.witness_memory = memory
	if ProgressionManager.save_progression() != OK:
		ProgressionManager.witness_memory = old
		hint.text = "No se pudo guardar el destino. Vuelve a intentarlo."
		return
	choice = index
	record_once()
	replay()

func record_once() -> void:
	if RunState.run_metrics.get("witness_resolved","") == encounter_id: return
	RunState.run_metrics["witness_resolved"] = encounter_id
	RunState.record_metric("witness_fate",{"destino":NAMES[choice]})

func replay() -> void:
	if choice == -1 or closing: return
	AudioManager.play("card_draw")
	actions.hide()
	hint.hide()
	after.hide()
	done = false
	title.text = NAMES[choice]
	title.add_theme_color_override("font_color",TINT[choice])
	story.text = LINES[choice]
	story.modulate.a = 0.0
	if sheets.size() <= 1: load_clip()
	elapsed = 0.0
	previous_frame = -1

func load_clip() -> void:
	sheets.clear()
	for i in PAGES[choice+1]:
		sheets.append(load("res://art/testigo/destino%d_%d.png" % [choice+1,i]))
	display(0)

func display(frame: int) -> void:
	if previous_frame == frame and atlas.atlas == sheets[frame/20]: return
	previous_frame = frame
	atlas.atlas = sheets[frame/20]
	atlas.region = Rect2((frame%4)*640,((frame%20)/4)*520,640,520)

func _process(delta: float) -> void:
	if sheets.is_empty() or done: return
	elapsed += delta
	if choice == -1:
		display(roundi(9.5-9.5*cos(elapsed*1.75)))
		return
	var progress := minf(1.0,elapsed/float(TIME[choice]))
	display(roundi(progress*(20*sheets.size()-1)))
	story.modulate.a = smoothstep(0.32,1.35,elapsed)
	dusk.color = Color.TRANSPARENT.lerp([Color("cb79151c"),Color("060712ab"),Color("422e793c")][choice],smoothstep(0.0,1.3,elapsed))
	if choice == 1: figure.modulate = Color.WHITE.lerp(Color("9595a6"),progress)
	if progress >= 1.0:
		done = true
		after.show()
		preload("res://scripts/ui/ritual/foco_eleccion.gd").preparar(after.get_child(0))

func finish() -> void:
	if not done or closing: return
	closing = true
	after.hide()
	await create_tween().tween_property(stage,"modulate:a",0.0,0.28).finished
	continued.emit()

