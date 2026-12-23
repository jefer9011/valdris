class_name CombatPalette
extends RefCounted
## Un solo color por significado en cartas, estados e intenciones.
const DAMAGE := UITokens.CAT_DAMAGE
const BLOCK := UITokens.CAT_BLOCK
const SANITY := UITokens.CAT_SANITY
const MADNESS := UITokens.CAT_SANITY
const VULNERABLE := UITokens.CAT_DEBUFF
const WEAK := UITokens.CAT_DEBUFF
const STRENGTH := UITokens.CAT_BUFF
const SECONDARY := RitualDesign.IVORY
static var _italic: SystemFont
static func secondary_font() -> Font:
	if not _italic:
		_italic = SystemFont.new();_italic.font_names = PackedStringArray(["Georgia","Liberation Serif","DejaVu Serif"])
		_italic.font_italic = true
	return _italic
static func state(type: String,fallback: Color = RitualDesign.IVORY) -> Color:
	match type.to_lower():
		"damage","daño","reflejo","a vida": return DAMAGE
		"block","bloqueo","bloqueado","escudo": return BLOCK
		"sanity","cordura": return SANITY
		"madness","heridas","herida","locura": return MADNESS
		"vulnerable": return VULNERABLE
		"weak","débil","debil": return WEAK
		"luz","convicción": return UITokens.CAT_FAITH
		"strength","fuerza": return STRENGTH
	return fallback
static func intention(type: String) -> Color:
	match type:
		"ATTACK","ATTACK_DEBUFF","ATTACK_IGNORE_BLOCK","ATTACK_MULTI","ATTACK_DRAIN": return DAMAGE
		"BLOCK","SUMMON_AND_BLOCK","GUARD_ALL": return BLOCK
		"SANITY_ATTACK","SANITY_DAMAGE": return SANITY
		"DEBUFF": return VULNERABLE
		"DEBUFF_WEAK": return WEAK
		"BUFF": return STRENGTH
		"REANIMATE","REVIVE_SELF": return MADNESS
	return RitualDesign.IVORY
static func words(text: String) -> String:
	return KeywordRegistry.rich(text)

static func secondary(text: String) -> String:
	return words(text)
