class_name ProgressionData
extends Resource

## Persistent global data (meta-progression).

@export var stats: Dictionary = {
	"enemies_killed": 0, "total_damage_dealt": 0, "total_block_gained": 0,
	"sanity_lost_total": 0, "sanity_restored_total": 0, "sacred_cards_played": 0,
	"self_damage_taken": 0, "energy_gained_total": 0, "times_insane": 0,
	"runs_failed": 0, "runs_completed": 0
}
@export var unlocked_achievements: Array[String] = []
@export var unlocked_cards: Array[String] = []
@export var pending_card_unlocks: Array[String] = []
@export var unread_achievements: Array[String] = []
@export var session_achievements: Array[Dictionary] = []
@export var witness_memory: Dictionary = {}
@export var listener_memory: Dictionary = {}
@export var version: int = 2
