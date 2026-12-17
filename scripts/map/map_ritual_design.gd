class_name MapRitualDesign
extends RefCounted
## Símbolos vectoriales y lenguaje compartido de la carta de expedición.
static var motion_enabled := true
const ICONS := [preload("res://art/ui/map/combat.svg"),preload("res://art/ui/map/event.svg"),preload("res://art/ui/map/rest.svg"),preload("res://art/ui/map/boss.svg"),preload("res://art/ui/map/elite.svg")]
static func title(kind: int) -> String:
	return ["Prueba de Sangre","Sala de Augurios","Refugio del Sol","La Congregación","Prueba del Signo"][kind]
static func caption(kind: int) -> String:
	return ["COMBATE","AUGURIO","REFUGIO","UMBRAL FINAL","ÉLITE"][kind]
static func description(kind: int) -> String:
	return ["Un adversario custodia la ruta. Supera el combate para continuar.","Un encuentro desconocido. Sus decisiones pueden dejar una marca en tu expedición.","Elige una acción: curar el 25 % de tu vida máxima, recuperar cordura o retirar una carta normal.","Las rutas convergen aquí. Vence a todos los enemigos para completar la expedición.","Un enemigo de élite. Al vencerlo, recibirás una oferta de reliquias."][kind]
static func accent(kind: int) -> Color:
	return [RitualDesign.BLOOD,RitualDesign.GOLD,Color("#B7BD92"),RitualDesign.BLOOD,Color("#D8BC7A")][kind]
static func place(control: Control,rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size
static func button(text: String,icon: Texture2D = null) -> Button:
	var b := Button.new()
	b.text = text
	b.icon = icon
	b.expand_icon = true
	b.add_theme_constant_override("icon_max_width",24)
	b.add_theme_constant_override("h_separation",12)
	b.theme_type_variation = "RitualSecondary"
	b.custom_minimum_size = Vector2(ThemeDB.fallback_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x + (82 if icon else 36),52)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return b
