extends RefCounted
## IDs are local to this seat. Each instance owns its arrays and card metadata.
var mana := preload("res://scripts/mana.gd").new()
var seat: int
var tapped := {}
var zones := {"library": [], "hand": [], "battlefield": [], "graveyard": [], "exile": [], "command": []}
var records: Array[Dictionary] = []
var location: Array[String] = []

func _init(index: int):
    seat = index

func load_deck(deck: Dictionary) -> bool:
    if not records.is_empty() or not deck.get("library") is Array:
        return false
    for group in ["commanders","library"]:
        if not deck.get(group, []) is Array:
            return false
        for row in deck.get(group, []):
            if not row is Dictionary or not row.get("name") is String:
                return false
            var qty = row.get("quantity")
            if not (qty is int or qty is float) or qty <= 0 or qty != int(qty):
                return false
            var zone := "command" if group == "commanders" else "library"
            for i in range(int(row.quantity)):
                var item: Dictionary = row.duplicate(true)
                item.id = records.size()
                item.seat = seat
                item.commander = zone == "command"
                records.append(item)
                location.append(zone)
                zones[zone].append(item.id)
    return not records.is_empty()

func can_move(id: int, dest: String) -> bool:
    if id < 0 or id >= records.size() or not zones.has(dest):
        return false
    var src := location[id]
    if src == dest or (dest == "command" and not records[id].commander):
        return false
    return true

func move(id: int, dest: String) -> bool:
    if not can_move(id, dest):
        return false
    var src := location[id]
    tapped.erase(id)
    zones[src].erase(id)
    zones[dest].append(id)
    location[id] = dest
    return true

func deal():
    for id in zones.hand:
        location[id] = "library"
    zones.library.append_array(zones.hand)
    zones.hand.clear()
    zones.library.shuffle()
    for i in range(mini(7,zones.library.size())):
        move(zones.library.back(), "hand")
