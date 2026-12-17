class_name RelicData
extends Resource
## Datos de una reliquia. Es un Resource de Godot, igual que CardData.
## Crea instancias de esto como archivos .tres en resources/relics/.

enum Rarity {
	COMUN,
	POCO_COMUN,
	RARA,
	JEFE,
	TIENDA
}

@export var id: String = ""
@export var relic_name: String = ""
@export_multiline var description: String = ""
@export var flavor_text: String = ""
@export var icon: Texture2D
@export var rarity: Rarity = Rarity.COMUN

## Las reliquias de historia no entran en las ofertas aleatorias.
@export var event_only: bool = false

## Si es true, la reliquia tiene efectos negativos además de positivos.
@export var is_cursed: bool = false

## El script que implementa los efectos de esta reliquia (hereda RelicEffect).
@export var effect: RelicEffect
