class_name EventOptionData
extends Resource

## Represents a single choice within a narrative event.

@export var option_text: String = ""
@export var consequence_text: String = "" # Visible cost/benefit hint
@export var hidden_twist: String = "" # Lore/hidden mechanic hint

## Impact mapping. Keys can be: "hp", "max_hp", "sanity", "max_sanity", "gold", "remove_card", "add_card", "add_relic", "vulnerable", "weak", "strength".
## Values should be the amount (int) or resource path (String).
@export var effects: Dictionary = {}

## Requirements to show/enable this option.
## Example: {"sanity_below": 25, "gold_above": 50, "has_relic": "res://..."}
@export var requirements: Dictionary = {}

## For mini-game events: which outcome this option represents ("win"|"lose"|"neutral"|outcome key)
@export var mini_game_outcome: String = ""
