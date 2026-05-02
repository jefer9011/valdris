class_name DamagePopup
extends Label

## Componente para mostrar números flotantes de daño, bloqueo y estados.

enum Type { DAMAGE, HEAL, BLOCK, SANITY, BUFF }

func _ready() -> void:
	# Asegurar que el pivot esté en el centro para el pop de escala
	pivot_offset = size / 2

## Configura y lanza la animación del popup.
func display(amount: int, type: Type, is_critical: bool = false) -> void:
	text = str(amount)
	if amount == 0: text = "" # Para buffs sin valor numérico? Mejor manejarlo aparte si es necesario
	
	match type:
		Type.DAMAGE:
			text = str(amount)
			modulate = Color.INDIAN_RED if not is_critical else Color.RED
		Type.HEAL:
			text = "+" + str(amount)
			modulate = Color.LAWN_GREEN
		Type.BLOCK:
			text = "+" + str(amount)
			modulate = Color.SKY_BLUE
		Type.SANITY:
			text = str(amount)
			modulate = Color.GOLD if amount > 0 else Color.MEDIUM_PURPLE
		Type.BUFF:
			modulate = Color.CYAN
	
	if is_critical:
		text += "!"
		scale = Vector2(1.5, 1.5)
	
	# Animación profesional
	var tween = create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	
	# 1. Movimiento hacia arriba con arco ligero
	var random_x = randf_range(-20, 20)
	tween.tween_property(self, "position:y", position.y - 80, 0.8)
	tween.tween_property(self, "position:x", position.x + random_x, 0.8)
	
	# 2. Pop de escala
	scale = Vector2(0.5, 0.5)
	tween.tween_property(self, "scale", Vector2.ONE if not is_critical else Vector2(1.3, 1.3), 0.2)
	
	# 3. Desvanecimiento
	tween.set_parallel(false)
	tween.tween_interval(0.4)
	tween.set_parallel(true)
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	tween.tween_property(self, "scale", Vector2.ZERO, 0.3)
	
	tween.finished.connect(queue_free)
