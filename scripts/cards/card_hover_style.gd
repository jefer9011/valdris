class_name CardHoverStyle
extends RefCounted

static func apply(panel:Panel, dorado:=false):
	var shadow := StyleBoxFlat.new()
	shadow.draw_center = false
	shadow.set_corner_radius_all(12)
	shadow.shadow_size = 16
	shadow.shadow_offset = Vector2(0,9)
	shadow.shadow_color = UITokens.SHADOW_CARD_HOVER
	if dorado:
		shadow.shadow_offset=Vector2.ZERO
		shadow.shadow_color=Color("e7a34691")
		shadow.shadow_size=20
		shadow.set_expand_margin_all(1.5)
		shadow.set_border_width_all(2)
		shadow.border_color=Color("f8d281ce")
	panel.add_theme_stylebox_override("panel",shadow)
