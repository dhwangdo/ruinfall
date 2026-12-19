extends RefCounted
class_name PortCardDescriptionText

const EMPHASIS_700_FONT := "res://assets/fonts/PretendardVariable700.tres"
const FORGE_MARKUP_PREFIX := "[b]재련[/b]: [lb]"
const KEYWORD_COLORS := {"방어": "#17639c", "마법 저항": "#7341a5", "★": "#89601e"}
const DARK_KEYWORD_COLORS := {"방어": "#91deff", "마법 저항": "#dbbaff", "★": "#ffda84"}
const Keywords = preload("res://scripts/card_keywords.gd")
const CardUse = preload("res://scripts/card_use.gd")
static var _numbers: RegEx
static var _word_boundary: RegEx
# A line separator keeps the author's break without starting a RichTextLabel paragraph.
static var _continuation_break := RegEx.create_from_string("(?<=[가-힣,])\\n(?=[^\\n])")
# Keep short Korean phrases together, including keywords already wrapped in bold tags.
static var _phrase_boundary := RegEx.create_from_string(
	"(?<=무작위) (?=\\[b\\]룰)|(?<=룰|룰\\[/b\\]) (?=카드)|(?<=한) (?=장)"
	+ "|(?<=\\d\\[/b\\]|\\d\\[/b\\][개장번]) (?=부여|감소|증가|제거|얻습니다|줍니다|잃습니다|뽑습니다|버립니다|받습니다|더 )")


static func has_forge_requirement(source: String) -> bool:
	return source.contains("{forge}재련: [") or source.contains("{forge}재련 x")


# Join Hangul within each word and numbers to their counters, only for display.
static func for_card(source: String, dark_background := false, effect_list := false) -> String:
	if not effect_list:
		source = _continuation_break.sub(source, "\u2028", true)
	var markup := to_bbcode(source, "", DARK_KEYWORD_COLORS if dark_background else KEYWORD_COLORS)
	# Allow a break before a long forge requirement, never within its brackets.
	# Join after parsing so multiword keywords such as "사용 불가" stay bold.
	if has_forge_requirement(source):
		var lines := markup.split("\n")
		for i in lines.size():
			if lines[i].begins_with("[b]재련[/b] x") and lines[i].ends_with("[rb]"):
				# Keep the remaining count and its requirement on one line.
				lines[i] = lines[i].replace(" ", "\u00a0")
			elif lines[i].begins_with(FORGE_MARKUP_PREFIX) and lines[i].ends_with("[rb]"):
				var condition := lines[i].trim_prefix(FORGE_MARKUP_PREFIX)
				condition = condition.replace(" 또는 ", "\u202f또는\u202f")
				lines[i] = FORGE_MARKUP_PREFIX + condition.replace(" ", "\u00a0")
		markup = "\n".join(lines)
	markup = _phrase_boundary.sub(markup, "\u00a0", true)
	for phrase: String in ["한 번 더 공격합니다.", "모든 적을 공격합니다.",
			"다음 턴[lb]과 다다음 턴[rb]", "다음 턴과 다다음 턴", "처치할 때마다 피해가", "영구히 ",
			"이번 행동을", "모두 소모해", "마법 저항", "추가 턴", "다음 턴", "맨 위의", "(방어 ",
			"더 얻습니다.", "더 줍니다.", "더 발동합니다."]:
		markup = markup.replace(phrase, phrase.replace(" ", "\u00a0"))
	markup = markup.replace("턴[lb]과", "턴\u2060[lb]과")
	return keep_words(markup)


static func keep_words(text: String) -> String:
	if _word_boundary == null:
		_word_boundary = RegEx.create_from_string("(?<=[가-힣0-9]|\\[/b\\]|\\[/color\\]|\\[rb\\])(?=[가-힣])")
	return _word_boundary.sub(text, "\u2060", true)


static func _escape(text: String) -> String:
	var escaped := ""
	for character in text:
		escaped += "[lb]" if character == "[" else ("[rb]" if character == "]" else character)
	return escaped


static func _render_keyword(token: String, colors: Dictionary) -> String:
	var rendered := "[b]%s[/b]" % _escape(token)
	if token in ["★", "☆"]:
		rendered = "[font=%s]%s[/font]" % [EMPHASIS_700_FONT, token]
		token = "★"
	if colors.has(token):
		return "[color=%s]%s[/color]" % [colors[token], rendered]
	return rendered


static func to_bbcode(source: String, _context_source: String = "", colors: Dictionary = KEYWORD_COLORS) -> String:
	var result := ""
	var offset := 0
	for span in Keywords.marked_spans(source):
		result += _emphasize_numbers(source.substr(offset, int(span.start) - offset))
		result += _render_keyword(str(span.label), colors)
		offset = int(span.end)
	result += _emphasize_numbers(source.substr(offset))
	if source.contains("{forge}재련"):
		for requirement: String in CardUse.FORGE_ROLES:
			var role := requirement.trim_suffix(" 카드")
			result = result.replace("[lb]" + requirement + "[rb]", "[lb]%s 카드[rb]" % _render_keyword(role, colors))
	return result


static func _emphasize_numbers(source: String) -> String:
	if _numbers == null:
		_numbers = RegEx.create_from_string("\\d+(?:\\.\\d+)?")
	return _numbers.sub(_escape(source), "[b]$0[/b]", true)


static func wrap_words(source: String, label: RichTextLabel, max_width: float,
		max_height: float, font_size: int = 12) -> Dictionary:
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.add_theme_font_size_override("normal_font_size", font_size)
	var wrapped_paragraphs: Array[String] = []
	var too_wide_words: Array[String] = []
	for paragraph in source.split("\n", true):
		if paragraph.is_empty():
			wrapped_paragraphs.append("")
			continue
		var wrapped_lines: Array[String] = []
		var current_line := ""
		for word in paragraph.split(" ", false):
			var candidate := word if current_line.is_empty() else current_line + " " + word
			label.text = to_bbcode(candidate, source)
			var candidate_width := float(label.get_content_width())
			if current_line.is_empty() and candidate_width > max_width:
				too_wide_words.append(word)
				current_line = word
			elif not current_line.is_empty() and candidate_width > max_width:
				wrapped_lines.append(current_line)
				current_line = word
				label.text = to_bbcode(word, source)
				if float(label.get_content_width()) > max_width:
					too_wide_words.append(word)
			else:
				current_line = candidate
		if not current_line.is_empty():
			wrapped_lines.append(current_line)
		wrapped_paragraphs.append("\n".join(wrapped_lines))
	var wrapped_text := "\n".join(wrapped_paragraphs)
	label.text = to_bbcode(wrapped_text, source)
	var line_widths: Array[float] = []
	for line_index in range(label.get_line_count()):
		line_widths.append(float(label.get_line_width(line_index)))
	var max_line_width := 0.0
	for line_width in line_widths:
		max_line_width = maxf(max_line_width, line_width)
	var content_height := float(label.get_content_height())
	var expected_line_count := wrapped_text.split("\n", true).size()
	var line_count_matches := label.get_line_count() == expected_line_count
	return {
		"text": wrapped_text,
		"fits": too_wide_words.is_empty() and max_line_width <= max_width and content_height > 0.0
			and content_height <= max_height and line_count_matches,
		"content_height": content_height,
		"max_line_width": max_line_width,
		"line_widths": line_widths,
		"too_wide_words": too_wide_words,
		"line_count_matches": line_count_matches,
	}
