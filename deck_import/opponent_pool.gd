extends RefCounted
## Only normalized deck rows and provenance are retained. Never cache account profiles.
const ARCH = "Archidekt"
const MOX = "Moxfield"
const LOCAL = "Export"
const ARCH_API = "https://archidekt.com/api/decks/"
const MOX_API = "https://api2.moxfield.com/v2/decks/"
var entries := []
var path := "user://opponents.json"

static func leaders(deck: Dictionary) -> Array:
    var names := []
    for row in deck.get("commanders", []):
        names.append(row.name.get_slice(" // ",0).strip_edges().to_lower().replace("’","'"))
    names.sort()
    return names

static func valid(deck: Dictionary) -> bool:
    var count := 0
    for group in ["commanders","library"]:
        if not deck.get(group) is Array or deck[group].is_empty(): return false
        for row in deck[group]:
            if not row is Dictionary or not row.get("name") is String or row.name.strip_edges().is_empty(): return false
            var n = row.get("quantity")
            if not (n is int or n is float) or n != int(n) or n < 1: return false
            if group == "commanders" and n != 1: return false
            count += int(n)
    return count == 100

static func matches(item: Dictionary, provider: String, bracket: int) -> bool:
    if bracket < 1 or bracket > 5: return false
    if provider == ARCH:
        return item.get("deckFormat") == 3 and item.get("edhBracket") == bracket and not item.get("private",true) and not item.get("unlisted",false)
    return item.get("format") == "commander" and item.get("visibility") == "public" and not item.get("ignoreBrackets",false) and item.get("userBracket",item.get("bracket")) == bracket

static func convert(item: Dictionary, provider: String, bracket: int) -> Dictionary:
    if not matches(item,provider,bracket): return {}
    var deck := {"library":[], "commanders":[], "excluded":[]}
    if provider == ARCH:
        if not item.get("cards") is Array or not item.get("categories") is Array: return {}
        var zones := {"Commander":"commanders", "Sideboard":"excluded", "Maybeboard":"excluded"}
        for cat in item.get("categories",[]):
            if not cat is Dictionary or not cat.get("name") is String: return {}
            if not cat.get("includedInDeck",true): zones[cat.name] = "excluded"
            elif cat.get("isPremier",false): zones[cat.name] = "commanders"
        for entry in item.get("cards",[]):
            if not entry is Dictionary: return {}
            if entry.get("deletedAt") or entry.get("companion"): continue
            var zone := "library"
            var tags = entry.get("categories",[])
            if not tags is Array: return {}
            for tag in tags:
                if zones.has(tag): zone = zones[tag]
                if zone == "excluded": break
            if zone == "excluded": continue
            var card = entry.get("card",{})
            if not card is Dictionary or not card.get("oracleCard") is Dictionary or not card.get("edition",{}) is Dictionary: return {}
            deck[zone].append({"name":card.get("oracleCard",{}).get("name"),"quantity":entry.get("quantity"),
                "categories":tags,"set":card.get("edition",{}).get("editioncode"),"collector":card.get("collectorNumber")})
    else:
        if not item.get("boards",{}) is Dictionary: return {}
        for board in ["commanders","mainboard"]:
            if not item.get("boards",{}).get(board,{}) is Dictionary: return {}
            var cards = item.get("boards",{}).get(board,{}).get("cards",item.get(board,{}))
            if not cards is Dictionary: return {}
            for entry in cards.values():
                if not entry is Dictionary or not entry.get("card") is Dictionary: return {}
                if entry.get("isCompanion",false): continue
                var card = entry.get("card",{})
                deck["library" if board == "mainboard" else board].append({"name":card.get("name"),
                    "quantity":entry.get("quantity"),"categories":[],"set":card.get("set"),"collector":card.get("cn")})
    return deck if valid(deck) else {}

func add(deck: Dictionary, bracket: int, provider := LOCAL, id := "") -> bool:
    if bracket < 1 or bracket > 5 or not valid(deck): return false
    if id == "": id = JSON.stringify(deck).sha256_text()
    for old in entries:
        if old.provider == provider and old.id == id:
            entries.erase(old)
            break
    entries.append({"deck":deck,"bracket":bracket,"provider":provider,"id":id})
    return true

func read():
    if not FileAccess.file_exists(path): return
    var data = JSON.parse_string(FileAccess.get_file_as_string(path))
    if data is Array:
        for entry in data:
            if entry is Dictionary and entry.get("deck") is Dictionary and valid(entry.deck) and entry.has_all(["provider","id","bracket"]):
                entries.append(entry)

func save() -> bool:
    var file := FileAccess.open(path,FileAccess.WRITE)
    if not file: return false
    file.store_string(JSON.stringify(entries))
    file.close()
    return true

static func compatible(deck: Dictionary, used: Array) -> bool:
    for name in leaders(deck):
        if name in used: return false
    return true

func eligible(player: Dictionary, bracket: int) -> Array:
    var used := leaders(player)
    return entries.filter(func(e): return e.bracket == bracket and compatible(e.deck,used))

static func choose(options: Array) -> Array:
    var shuffled := options.duplicate()
    shuffled.shuffle()
    return fill(shuffled, [], 0, [])

static func fill(options: Array, used: Array, start: int, result: Array) -> Array:
    if result.size() == 3: return result
    for i in range(start,options.size()):
        var entry = options[i]
        if compatible(entry.deck,used):
            var trio := fill(options, used + leaders(entry.deck), i+1, result + [entry])
            if trio: return trio
    return []

static func search_url(provider: String, bracket: int) -> String:
    if provider == ARCH:
        return ARCH_API + "v3/?deckFormat=3&size=100&edhBracket=%d&page=%d" % [bracket,randi_range(1,3)]
    return MOX_API + "search?fmt=commander&pageNumber=%d&pageSize=60" % randi_range(1,5)

static func ids(payload: Dictionary, provider: String, bracket: int) -> Array:
    var results := []
    var rows = payload.get("results" if provider == ARCH else "data",[])
    if not rows is Array: return []
    for row in rows:
        if not row is Dictionary or not matches(row,provider,bracket): continue
        var id := str(row.get("publicId","")) if provider == MOX else str(int(row.get("id",0)))
        if id != "" and id != "0" and id not in results: results.append(id)
    results.shuffle()
    return results
