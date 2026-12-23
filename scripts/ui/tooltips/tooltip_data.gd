class_name TooltipData
extends Resource

var title: String
var primary: String
var accent: Color
var kind: String
var secondary_header := ""
var secondary := ""
var lore := ""
var satellites: Array[TooltipData] = []

func _init(header:="", body:="", color:=UITokens.CAT_FAITH, role:="status"):
	title = header
	primary = body
	accent = color
	kind = role

func define(word:String) -> void:
	var explanation := KeywordRegistry.definition_bbcode(word)
	if explanation != "":
		satellites.append(TooltipData.new(word,explanation,KeywordRegistry.accent_color(word),"keyword"))
