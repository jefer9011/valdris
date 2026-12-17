extends Node
# Sólo para grabación reproducible. El dispositivo 9 es el control virtual de la prueba.
func _input(e):
	if e is InputEventMouse or ((e is InputEventJoypadMotion or e is InputEventJoypadButton) and e.device!=9):
		get_viewport().set_input_as_handled()
