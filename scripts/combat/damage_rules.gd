class_name DamageRules
extends RefCounted
## Una sola aritmética para resolver golpes y mostrar sus previsiones.
## Orden: suma de bonos, Débil, multiplicador, Vulnerable, bloqueo, vida.

static func attack(base: int, strength: int = 0, weak: bool = false, multiplier: float = 1.0, vulnerable: bool = false) -> int:
	var damage: int = max(0, base + strength)
	if weak: damage = int(damage * 0.75)
	damage = int(damage * multiplier)
	if vulnerable: damage = int(damage * 1.5)
	return damage

## `pierce` es la parte del golpe que el bloqueo nunca cubre. Solo algunas intenciones la tienen.
static func incoming(damage: int, block: int, health: int, ignore_block: bool, pierce: int = 0) -> Dictionary:
	if ignore_block or pierce <= 0: return hit(damage,block,health,ignore_block)
	var result := hit(damage,mini(block,maxi(0,damage-pierce)),health)
	result.block = maxi(0,block-result.blocked)
	return result

static func intent_pierce(intent: Dictionary) -> int:
	return maxi(0,int(intent.get("pierce",0)))

static func hit(damage: int, block: int, health: int, ignore_block: bool = false) -> Dictionary:
	var blocked: int = 0 if ignore_block else min(max(0, block), max(0, damage))
	var lost: int = min(max(0, health), max(0, damage - blocked))
	return {"damage": damage, "blocked": blocked, "lost": lost,
		"block": max(0, block - blocked), "health": max(0, health - lost)}

static func aplicar_nucleo(dano:int,porcentaje:int)->int:
	return roundi(dano*porcentaje/100.)

static func card_damage(data: CardData, context: Dictionary, vulnerable: bool = false) -> int:
	if data.damage <= 0: return 0
	var base := data.damage + int(context.get("relic_bonus", 0))
	if context.get("sanity", 100) < 50: base += data.bonus_damage_low_sanity
	if vulnerable: base += data.bonus_damage_vulnerable
	if context.get("first", false): base += data.bonus_damage_first_card
	var bruto=attack(base, context.get("strength", 0), context.get("weak", false), context.get("multiplier", 1.0), vulnerable)
	return aplicar_nucleo(bruto,context.get("nucleo57",100))

static func card_block(data: CardData, context: Dictionary) -> int:
	var amount := data.block
	if context.get("sanity", 100) > 75: amount += data.bonus_block_high_sanity
	elif context.get("sanity", 100) < 50: amount += data.bonus_block_low_sanity
	if context.get("first", false): amount += data.bonus_block_first_card + data.block_on_first_card
	return amount + data.block_per_sacrifice * int(context.get("sacrifices", 0))
