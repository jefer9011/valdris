class_name EventData
extends Resource

## Represents a full narrative event encounter.

@export var id: String = ""
@export var title: String = ""
@export var illustration: Texture2D
@export_multiline var description: String = ""
@export var options: Array = [] # Array[EventOptionData]

## Specific description when sanity is in the MADNESS threshold (0-24%).
@export_multiline var madness_description: String = ""
