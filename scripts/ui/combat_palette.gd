class_name CombatPalette
extends RefCounted
## Un solo color por significado en cartas, estados e intenciones.
const DAMAGE := Color("#F08E85")
const BLOCK := Color("#8EC9EA")
const SANITY := Color("#BDA6EF")
const MADNESS := Color("#DB91C5")
const VULNERABLE := Color("#F0B36F")
const WEAK := Color("#B6C69A")
const STRENGTH := Color("#D6B66E")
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
		"strength","luz","convicción","fuerza": return STRENGTH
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
static var regex:RegEx
static func words(text: String) -> String:
	if not regex:regex=RegEx.create_from_string("(?i)(?:[+−-]?\\d+(?:\\.\\d+)?\\s*(?:de\\s+)?)?(daño|a vida|reflejo|bloqueo|bloqueado|luz|heridas?|convicción|escudo|cordura|locura|vulnerable|débil|debil|fuerza)\\b")
	var matches := regex.search_all(text.to_lower())
	var result := text
	for i in range(matches.size()-1,-1,-1):
		var found: RegExMatch = matches[i]
		var color := state(found.get_string(1)).to_html(false)
		result = result.substr(0,found.get_start())+"[color=#"+color+"]"+text.substr(found.get_start(),found.get_end()-found.get_start())+"[/color]"+result.substr(found.get_end())
	return result
static func secondary(text: String) -> String:
	return "[i][color=#"+SECONDARY.to_html(false)+"]"+words(text)+"[/color][/i]"
