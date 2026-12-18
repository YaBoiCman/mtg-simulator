extends RefCounted
## One pool per seat. A plan is a quote, never a reservation or a mutation.
const COLORS = ["W","U","B","R","G","C"]
const TINTS = ["#fff3cc","#72ceff","#d2afff","#ff927a","#86e4a0","#c3d2da"]
const NAMES = ["White","Blue","Black","Red","Green","Colorless"]
const BASICS = {"plains":"W","island":"U","swamp":"B","mountain":"R","forest":"G","wastes":"C"}
var pool := {"W":0,"U":0,"B":0,"R":0,"G":0,"C":0}

static func source(row: Dictionary) -> String:
    return BASICS.get(row.name.to_lower().trim_prefix("snow-covered "),"")

static func land(row: Dictionary) -> bool:
    return source(row) != "" or "Land" in str(row.get("type_line","")).get_slice(" — ",0).split(" ")

static func destination(row: Dictionary) -> String:
    var types := str(row.get("type_line","")).get_slice(" — ",0).split(" ")
    return "graveyard" if "Instant" in types or "Sorcery" in types else "battlefield"

static func total(amounts: Dictionary) -> int:
    var n := 0
    for amount in amounts.values(): n += int(amount)
    return n

func clear():
    for color in COLORS: pool[color] = 0

func plan(cost: String, selection := {}) -> Dictionary:
    if cost.is_empty():
        return {"error":"No printed cost available. Load card data or use Sandbox."}
    var remaining := pool.duplicate()
    var generic := 0
    var offset := 0
    while offset < cost.length():
        var end := cost.find("}",offset)
        if cost[offset] != "{" or end < 0:
            return {"error":"Invalid cost " + cost}
        var symbol := cost.substr(offset+1,end-offset-1)
        offset = end+1
        if symbol in COLORS:
            remaining[symbol] -= 1
        elif symbol.is_valid_int() and symbol.length() <= 5 and int(symbol) >= 0:
            generic += int(symbol)
        else:
            return {"error":"Unsupported cost " + cost + ". Use Sandbox."}
    for i in COLORS.size():
        var color: String = COLORS[i]
        if remaining[color] < 0:
            return {"error":"Need %d more %s mana for %s." % [-remaining[color],NAMES[i].to_lower(),cost]}
    if total(remaining) < generic:
        return {"error":"Need %d more mana for %s." % [generic-total(remaining),cost]}
    var flexible := generic > 0 and generic < total(remaining) and remaining.values().count(0) < 5
    var extra := selection.duplicate()
    if extra.is_empty():
        var left := generic
        for color in COLORS:
            extra[color] = mini(remaining[color],left)
            left -= extra[color]
    for color in extra:
        var n = extra[color]
        if not remaining.has(color) or not n is int or n < 0 or n > remaining[color]:
            return {"error":"Invalid mana selection."}
    if total(extra) != generic:
        return {"error":"Choose exactly %d generic mana." % generic}
    var after := remaining.duplicate()
    for color in extra: after[color] -= extra[color]
    return {"after":after,"remaining":remaining,"generic":generic,"flexible":flexible,"extra":extra}
