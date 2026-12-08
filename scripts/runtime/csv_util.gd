class_name EvaCsvUtil
extends RefCounted

const CP1251_HIGH: PackedInt32Array = [
	0x0402,
	0x0403,
	0x201A,
	0x0453,
	0x201E,
	0x2026,
	0x2020,
	0x2021,
	0x20AC,
	0x2030,
	0x0409,
	0x2039,
	0x040A,
	0x040C,
	0x040B,
	0x040F,
	0x0452,
	0x2018,
	0x2019,
	0x201C,
	0x201D,
	0x2022,
	0x2013,
	0x2014,
	0xFFFD,
	0x2122,
	0x0459,
	0x203A,
	0x045A,
	0x045C,
	0x045B,
	0x045F,
	0x00A0,
	0x040E,
	0x045E,
	0x0408,
	0x00A4,
	0x0490,
	0x00A6,
	0x00A7,
	0x0401,
	0x00A9,
	0x0404,
	0x00AB,
	0x00AC,
	0x00AD,
	0x00AE,
	0x0407,
	0x00B0,
	0x00B1,
	0x0406,
	0x0456,
	0x0491,
	0x00B5,
	0x00B6,
	0x00B7,
	0x0451,
	0x2116,
	0x0454,
	0x00BB,
	0x0458,
	0x0405,
	0x0455,
	0x0457,
	0x0410,
	0x0411,
	0x0412,
	0x0413,
	0x0414,
	0x0415,
	0x0416,
	0x0417,
	0x0418,
	0x0419,
	0x041A,
	0x041B,
	0x041C,
	0x041D,
	0x041E,
	0x041F,
	0x0420,
	0x0421,
	0x0422,
	0x0423,
	0x0424,
	0x0425,
	0x0426,
	0x0427,
	0x0428,
	0x0429,
	0x042A,
	0x042B,
	0x042C,
	0x042D,
	0x042E,
	0x042F,
	0x0430,
	0x0431,
	0x0432,
	0x0433,
	0x0434,
	0x0435,
	0x0436,
	0x0437,
	0x0438,
	0x0439,
	0x043A,
	0x043B,
	0x043C,
	0x043D,
	0x043E,
	0x043F,
	0x0440,
	0x0441,
	0x0442,
	0x0443,
	0x0444,
	0x0445,
	0x0446,
	0x0447,
	0x0448,
	0x0449,
	0x044A,
	0x044B,
	0x044C,
	0x044D,
	0x044E,
	0x044F,
]


static func decode_csv_bytes(raw: PackedByteArray) -> Dictionary:
	if raw.is_empty():
		return { "text": "", "encoding": "utf-8", "had_bom": false }

	var had_bom: bool = (raw.size() >= 3 and raw[0] == 0xEF and raw[1] == 0xBB and raw[2] == 0xBF)
	var payload: PackedByteArray = raw.slice(3) if had_bom else raw
	if is_valid_utf8(payload):
		var decoded_utf8: String = payload.get_string_from_utf8()
		var enc_label: String = "utf-8-bom" if had_bom else "utf-8"
		return { "text": decoded_utf8, "encoding": enc_label, "had_bom": had_bom }

	var decoded_cp1251: String = decode_cp1251(raw)
	return { "text": decoded_cp1251, "encoding": "windows-1251", "had_bom": false }


static func is_valid_utf8(bytes: PackedByteArray) -> bool:
	var i: int = 0
	var n: int = bytes.size()
	while i < n:
		var b0: int = bytes[i]
		if b0 <= 0x7F:
			i += 1
			continue
		if b0 >= 0xC2 and b0 <= 0xDF:
			if i + 1 >= n:
				return false
			var b1: int = bytes[i + 1]
			if b1 < 0x80 or b1 > 0xBF:
				return false
			i += 2
			continue
		if b0 == 0xE0:
			if i + 2 >= n:
				return false
			var b1: int = bytes[i + 1]
			var b2: int = bytes[i + 2]
			if b1 < 0xA0 or b1 > 0xBF or b2 < 0x80 or b2 > 0xBF:
				return false
			i += 3
			continue
		if (b0 >= 0xE1 and b0 <= 0xEC) or b0 == 0xEE or b0 == 0xEF:
			if i + 2 >= n:
				return false
			var b1: int = bytes[i + 1]
			var b2: int = bytes[i + 2]
			if b1 < 0x80 or b1 > 0xBF or b2 < 0x80 or b2 > 0xBF:
				return false
			i += 3
			continue
		if b0 == 0xED:
			if i + 2 >= n:
				return false
			var b1: int = bytes[i + 1]
			var b2: int = bytes[i + 2]
			if b1 < 0x80 or b1 > 0x9F or b2 < 0x80 or b2 > 0xBF:
				return false
			i += 3
			continue
		if b0 == 0xF0:
			if i + 3 >= n:
				return false
			var b1: int = bytes[i + 1]
			var b2: int = bytes[i + 2]
			var b3: int = bytes[i + 3]
			if (b1 < 0x90 or b1 > 0xBF or b2 < 0x80 or b2 > 0xBF or b3 < 0x80 or b3 > 0xBF):
				return false
			i += 4
			continue
		if b0 >= 0xF1 and b0 <= 0xF3:
			if i + 3 >= n:
				return false
			var b1: int = bytes[i + 1]
			var b2: int = bytes[i + 2]
			var b3: int = bytes[i + 3]
			if (b1 < 0x80 or b1 > 0xBF or b2 < 0x80 or b2 > 0xBF or b3 < 0x80 or b3 > 0xBF):
				return false
			i += 4
			continue
		if b0 == 0xF4:
			if i + 3 >= n:
				return false
			var b1: int = bytes[i + 1]
			var b2: int = bytes[i + 2]
			var b3: int = bytes[i + 3]
			if (b1 < 0x80 or b1 > 0x8F or b2 < 0x80 or b2 > 0xBF or b3 < 0x80 or b3 > 0xBF):
				return false
			i += 4
			continue
		return false
	return true


static func decode_cp1251(bytes: PackedByteArray) -> String:
	var n: int = bytes.size()
	if n == 0:
		return ""
	var parts: PackedStringArray = PackedStringArray()
	var _resized: int = parts.resize(n)
	for i: int in range(n):
		var b: int = bytes[i]
		if b < 0x80:
			parts[i] = char(b)
		else:
			parts[i] = char(CP1251_HIGH[b - 0x80])
	return "".join(parts)


static func detect_delimiter(raw_text: String) -> String:
	var text: String = raw_text
	if not text.is_empty() and text.unicode_at(0) == 0xFEFF:
		text = text.substr(1)

	var length: int = text.length()
	var i: int = 0
	# Skip leading blank lines
	while i < length and (text[i] == "\r" or text[i] == "\n"):
		i += 1

	var comma_count: int = 0
	var semi_count: int = 0
	var tab_count: int = 0
	var in_quotes: bool = false

	while i < length:
		var ch: String = text[i]
		if in_quotes:
			if ch == "\"":
				if i + 1 < length and text[i + 1] == "\"":
					i += 2
					continue
				in_quotes = false
			i += 1
			continue
		if ch == "\"":
			in_quotes = true
			i += 1
			continue
		if ch == "\r" or ch == "\n":
			break
		if ch == ",":
			comma_count += 1
		elif ch == ";":
			semi_count += 1
		elif ch == "\t":
			tab_count += 1
		i += 1

	if semi_count > comma_count and semi_count >= tab_count and semi_count > 0:
		return ";"
	if tab_count > comma_count and tab_count > semi_count and tab_count > 0:
		return "\t"
	return ","


static func parse_csv(raw_text: String, delimiter: String = "") -> Array[PackedStringArray]:
	var text: String = raw_text
	if not text.is_empty() and text.unicode_at(0) == 0xFEFF:
		text = text.substr(1)

	var sep: String = delimiter if not delimiter.is_empty() else detect_delimiter(text)
	var sep_ch: String = sep[0]

	var rows: Array[PackedStringArray] = []
	var current_row: Array[String] = []
	var field: String = ""
	var in_quotes: bool = false
	var i: int = 0
	var length: int = text.length()

	while i < length:
		var ch: String = text[i]
		if in_quotes:
			if ch == "\"":
				if i + 1 < length and text[i + 1] == "\"":
					field += "\""
					i += 2
					continue
				in_quotes = false
				i += 1
				continue
			field += ch
			i += 1
			continue

		if ch == "\"" and field.is_empty():
			in_quotes = true
			i += 1
			continue
		if ch == sep_ch:
			current_row.append(field)
			field = ""
			i += 1
			continue
		if ch == "\r":
			if i + 1 < length and text[i + 1] == "\n":
				i += 1
			current_row.append(field)
			rows.append(PackedStringArray(current_row))
			current_row = []
			field = ""
			i += 1
			continue
		if ch == "\n":
			current_row.append(field)
			rows.append(PackedStringArray(current_row))
			current_row = []
			field = ""
			i += 1
			continue

		field += ch
		i += 1

	if not field.is_empty() or not current_row.is_empty():
		current_row.append(field)
		rows.append(PackedStringArray(current_row))

	return rows


static func escape_field(value: String) -> String:
	var needs_quotes: bool = (
		value.contains(",") or value.contains("\"") or value.contains("\n") or value.contains("\r")
	)
	if not needs_quotes:
		return value
	return "\"%s\"" % value.replace("\"", "\"\"")


static func format_row(fields: PackedStringArray) -> String:
	var parts: Array[String] = []
	for f: String in fields:
		parts.append(escape_field(f))
	return ",".join(PackedStringArray(parts))
