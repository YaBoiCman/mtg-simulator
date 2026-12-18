extends RefCounted
## Convert pasted or exported lists to the same three groups as import_deck.py.
const MAIN = ["deck", "main", "mainboard", "main deck", "maindeck", "library"]
const COMMAND = ["commander", "commanders", "command zone", "cmdr"]
const OUT = ["sideboard", "maybeboard", "maybe board", "considering", "companion", "companions",
    "tokens", "token", "attractions", "stickers", "signature spells"]

static func section(label: String) -> String:
    var key := label.strip_edges().to_lower().get_slice("{", 0).strip_edges()
    if key in MAIN: return "library"
    if key in COMMAND: return "commanders"
    if key in OUT: return "excluded"
    return ""

static func field(row: Dictionary, keys: Array, fallback := "") -> String:
    for key in keys:
        if row.get(key, "") != "":
            return row[key]
    return fallback

static func csv_fields(line: String) -> Array:
    var parts := []
    var value := ""
    var quoted := false
    var i := 0
    while i < line.length():
        var c := line[i]
        if c == '"':
            if quoted and line.substr(i, 2) == '""':
                i += 1
                value += '"'
            else:
                quoted = not quoted
        elif c == "," and not quoted:
            parts.append(value.strip_edges())
            value = ""
        else:
            value += c
        i += 1
    if quoted: return []
    parts.append(value.strip_edges())
    return parts

static func parse(source: String, commander_names := "") -> Dictionary:
    var deck := {"library": [], "commanders": [], "excluded": []}
    var lines := source.trim_prefix("\ufeff").replace("\r", "").strip_edges().split("\n")
    var headers := csv_fields(lines[0].to_lower())
    var csv := "name" in headers or "card name" in headers
    var wanted := []
    for entry in commander_names.split(";", false):
        if entry.strip_edges() != "":
            wanted.append(entry.strip_edges().to_lower().replace("’", "'"))
    var missing := wanted.duplicate()
    var group := "library"
    var quantity := RegEx.create_from_string("^([1-9][0-9]*)[xX]?\\s+(.+)$")
    var edition := RegEx.create_from_string("\\s+\\(([a-zA-Z0-9]+)\\)(?:\\s+(\\S+))?$")
    var metadata := RegEx.create_from_string("\\[([^\\]]+)\\]|\\^[^^]+\\^")
    var marker := RegEx.create_from_string("(?i)\\s+\\*(F|E|CMDR|COMMANDER|COMPANION)\\*$")
    var total := 0
    for i in range(1 if csv else 0, lines.size()):
        var line := lines[i].strip_edges()
        if line.is_empty(): continue
        var prefix := "Line %d — " % (i + 1)
        var title := ""
        var qty := ""
        var code := ""
        var number := ""
        var finish := ""
        var tags := PackedStringArray()
        var sid := ""
        if csv:
            var values := csv_fields(line)
            if values.size() != headers.size():
                return {"error": prefix + "Check CSV columns and quotes."}
            var row := {}
            for j in headers.size(): row[headers[j]] = values[j]
            group = section(field(row, ["board", "board type", "section", "zone"], "main"))
            if group == "": return {"error": prefix + "Unrecognized board."}
            title = field(row, ["name", "card name"])
            qty = field(row, ["quantity", "count", "qty"])
            code = field(row, ["edition code", "set code", "set", "edition"])
            number = field(row, ["collector number", "collector #", "collector_number", "collector"])
            sid = field(row, ["scryfall id", "scryfall_id"])
            finish = field(row, ["finish", "foil", "foiling", "printing"]).to_lower()
            for column in ["category", "secondary categories", "categories", "tags"]:
                tags.append_array(field(row,[column]).replace(";",",").replace("|",",").split(",",false))
            if field(row, ["commander", "is commander"]).to_lower() in ["true","yes","1"]:
                tags.append("Commander")
        else:
            var heading := section(line.trim_prefix("//").trim_prefix("#").trim_suffix(":"))
            if heading != "":
                group = heading
                continue
            if line.begins_with("#") or line.begins_with("//"): continue
            var match_qty := quantity.search(line)
            if not match_qty:
                return {"error": prefix + "Paste an exported list with quantities, such as 1 Sol Ring."}
            qty = match_qty.get_string(1)
            var pieces := match_qty.get_string(2).split(" #",true,1)
            if pieces.size() > 1: tags.append_array(pieces[1].split("#",false))
            for tag in metadata.search_all(pieces[0]):
                tags.append_array(tag.get_string(1).split(",",false))
            title = metadata.sub(pieces[0],"",true).strip_edges()
            var flag := marker.search(title)
            while flag:
                var value := flag.get_string(1).to_lower()
                if value in ["f","e"]: finish = value
                else: tags.append(value)
                title = title.left(flag.get_start()).strip_edges()
                flag = marker.search(title)
            var printing := edition.search(title)
            if printing:
                code = printing.get_string(1)
                number = printing.get_string(2)
                title = title.left(printing.get_start()).strip_edges()
        if title.is_empty() or "[" in title or "]" in title or "^" in title or not qty.is_valid_int() or int(qty) <= 0 or qty.length() > 4:
            return {"error": prefix + "Check the name, quantity and tags."}
        total += int(qty)
        if total > 1000: return {"error": "Choose a deck export with at most 1,000 cards."}
        var zone := group
        for j in tags.size():
            tags[j] = tags[j].strip_edges().trim_prefix("#")
            var tag_group := section(tags[j])
            if tag_group == "excluded" or "{nodeck}" in tags[j].to_lower(): zone = "excluded"
            elif tag_group == "commanders" and zone != "excluded": zone = "commanders"
        var key := title.to_lower().replace("’", "'")
        if zone != "excluded":
            for name in wanted:
                if name == key or name == key.get_slice(" // ",0):
                    zone = "commanders"
                    missing.erase(name)
        code = code.to_lower()
        var foil := finish in ["foil","true","yes","1","f","*f*"]
        var etched := finish in ["etched","etched foil","foil etched","e","*e*"]
        deck[zone].append({"name":title, "quantity":int(qty), "categories":Array(tags),
            "set":code if code else null, "collector":number if number else null,
            "foil":foil or etched, "finish":"etched" if etched else ("foil" if foil else null),
            "card_key":key, "printing_key":code + ":" + number if code and number else null,
            "scryfall_id":sid if sid else null})
    if missing: return {"error":"Commander missing from list — " + ", ".join(missing)}
    if not deck.commanders: return {"error":"Enter your commander below or mark it with [Commander]."}
    if not deck.library: return {"error":"Empty library. Add a Deck heading after the commander."}
    return deck
