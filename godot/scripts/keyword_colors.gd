extends RefCounted

# Approved card keyword colors, shared by Windows and Web exports.
const COLORS := {
	"★": "#89601e",
	"방어": "#17639c",
	"마법 저항": "#7341a5",
	"공격": "#b83730",
	"스킬": "#875b07",
	"룰": "#7841aa",
}
const DEFAULT_COLOR := "#242620"


static func color_for(keyword: String) -> String:
	var canonical := "사용 불가" if keyword == "사용불가" else keyword.trim_suffix(".")
	return str(COLORS.get(canonical, DEFAULT_COLOR))
