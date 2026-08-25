class_name UIGlitchHelper
extends Node

## Helper class to apply visual "glitches" to UI components based on sanity.

const OCCULT_SYMBOLS = ["𒀭", "𒆠", "𒈨", "𒈾", "𒃻", " машиналарын", "𒅒", "𒈙", "原始内容存档", "𒎕", "𒎙", "🜏"]

## Periodically glitches a label's text by replacing characters with occult symbols.
static func glitch_text(label: Control, original_text: String, sanity_threshold: int) -> void:
	if sanity_threshold >= 2: # DORADO or MURMULLOS (assuming Threshold enum order)
		if label is Label: label.text = original_text
		elif label is RichTextLabel: label.text = original_text
		return
		
	# Intensity increases as sanity drops
	var chance = 0.05 if sanity_threshold == 1 else 0.15 # RABIA or LOCURA
	
	var new_text = ""
	for i in range(original_text.length()):
		if original_text[i] == " " or original_text[i] == "\n":
			new_text += original_text[i]
		elif randf() < chance:
			new_text += OCCULT_SYMBOLS.pick_random()
		else:
			new_text += original_text[i]
			
	if label is Label: label.text = new_text
	elif label is RichTextLabel: label.text = new_text

## Briefly shakes a node.
static func shake_node(node: Control, intensity: float = 5.0) -> void:
	var original_pos = node.position
	var tween = node.create_tween()
	for i in range(5):
		var offset = Vector2(randf_range(-intensity, intensity), randf_range(-intensity, intensity))
		tween.tween_property(node, "position", original_pos + offset, 0.05)
	tween.tween_property(node, "position", original_pos, 0.05)
