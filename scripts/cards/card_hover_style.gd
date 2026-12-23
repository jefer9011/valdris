class_name CardHoverStyle
extends RefCounted

static func apply(panel:Panel):
	var shadow := StyleBoxFlat.new()
	shadow.draw_center = false
	shadow.set_corner_radius_all(12)
	shadow.shadow_size = 16
	shadow.shadow_offset = Vector2(0,9)
	shadow.shadow_color = UITokens.SHADOW_CARD_HOVER
	panel.add_theme_stylebox_override("panel",shadow)
