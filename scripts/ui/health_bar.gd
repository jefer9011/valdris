class_name HealthBarUI
extends Control

## Componente reutilizable para la barra de vida de cualquier entidad.
## Soporta animación de daño (sangrado residual), bloqueo (escudo azul) y feedback visual.

@onready var background: ColorRect = $Background
@onready var catchup_bar: ColorRect = $Background/CatchupBar # Muestra el daño reciente (amarillo/blanco)
@onready var health_bar: ColorRect = $Background/HealthBar   # Vida actual (roja)
@onready var block_bar: ColorRect = $Background/BlockBar     # Escudo (azul)
@onready var health_text: Label = $Background/HealthText     # Texto "X / Y"
@onready var block_icon: Label = $BlockIconContainer/Icon     # Usaremos un emoji por ahora
@onready var block_text: Label = $BlockIconContainer/BlockText
@onready var block_container: Control = $BlockIconContainer

var max_health: int = 1
var current_health: int = 1
var current_block: int = 0

var _catchup_tween: Tween

func _ready() -> void:
	for child in find_children("*", "Control", true, false):
		if child != self:
			child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Asegurarnos de que el pivot esté bien para la animación de escala del escudo
	block_container.pivot_offset = block_container.size / 2
	_update_visuals(true) # Forzar actualización inmediata al inicio

## Inicializa la barra con valores máximos y actuales.
func setup(p_current: int, p_max: int, p_block: int = 0) -> void:
	max_health = max(1, p_max)
	current_health = clamp(p_current, 0, max_health)
	current_block = p_block
	_update_visuals(true)

## Actualiza la vida con animación de reducción.
func update_health(new_health: int) -> void:
	var old_health = current_health
	current_health = clamp(new_health, 0, max_health)
	
	if current_health < old_health:
		# Si recibimos daño, actualizamos la barra roja al instante
		# y animamos la barra de "catchup" (sangrado) para que baje lentamente
		_update_health_instantly()
		_animate_catchup()
		_shake_bar()
	else:
		# Si nos curamos, ambas suben juntas
		_update_visuals(true)

## Actualiza el valor del escudo (bloqueo).
func update_block(new_block: int) -> void:
	var old_block = current_block
	current_block = new_block
	
	if current_block > old_block:
		# Animación pop al ganar escudo
		var t = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		block_container.scale = Vector2(1.5, 1.5)
		t.tween_property(block_container, "scale", Vector2.ONE, 0.3)
		
	_update_visuals(false)

func _update_visuals(instant_catchup: bool = false) -> void:
	_update_health_instantly()
	if instant_catchup:
		if _catchup_tween: _catchup_tween.kill()
		_update_bar_width(catchup_bar, current_health, max_health)
		
	_update_block_visuals()

func _update_health_instantly() -> void:
	_update_bar_width(health_bar, current_health, max_health)
	health_text.text = str(current_health) + " / " + str(max_health)

func _update_block_visuals() -> void:
	if current_block > 0:
		block_container.visible = true
		block_text.text = str(current_block)
		block_bar.visible = true
		
		# La barra de bloqueo se dibuja "sobre" la vida. 
		# Su longitud depende de cuánto del máximo representa, limitando al 100% de la barra.
		_update_bar_width(block_bar, min(current_block, max_health), max_health)
	else:
		block_container.visible = false
		block_bar.visible = false

func _update_bar_width(bar: ColorRect, value: int, maximum: int) -> void:
	var ratio = float(value) / float(maximum)
	# Usamos anchors para redimensionar la barra proporcionalmente
	bar.anchor_right = clamp(ratio, 0.0, 1.0)

func _animate_catchup() -> void:
	if _catchup_tween: _catchup_tween.kill()
	_catchup_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	
	# Pausa pequeña antes de que la barra amarilla empiece a bajar
	_catchup_tween.tween_interval(0.4)
	
	var target_ratio = float(current_health) / float(max_health)
	_catchup_tween.tween_property(catchup_bar, "anchor_right", clamp(target_ratio, 0.0, 1.0), 0.5)

func _shake_bar() -> void:
	var t = create_tween()
	var orig_pos = position
	t.tween_property(self, "position", orig_pos + Vector2(3, 0), 0.05)
	t.tween_property(self, "position", orig_pos - Vector2(3, 0), 0.05)
	t.tween_property(self, "position", orig_pos, 0.05)
