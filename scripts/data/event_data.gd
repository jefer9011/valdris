class_name EventData
extends Resource

## Represents a full narrative event encounter.
enum MusicMood { INHERIT, QUIET, TENSE }
@export var music_mood: MusicMood = MusicMood.INHERIT

@export var id: String = ""
@export var title: String = ""
@export var illustration: Texture2D
@export_multiline var description: String = ""
@export var options: Array = [] # Array[EventOptionData]

## Specific description when sanity is in the MADNESS threshold (0-24%).
@export_multiline var madness_description: String = ""

## Mini-game type: "dice" | "card_pairs" | "roulette" | "doors" | "" (narrative)
@export var mini_game_type: String = ""
## Configuration dict for the mini-game (thresholds, grid size, door labels, etc.)
@export var mini_game_config: Dictionary = {}
