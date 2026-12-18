extends RefCounted
## One immutable print record per physical card. Zone lists contain IDs only.
signal moved(id: int, origin: String, destination: String)
signal life_changed(seat: int, value: int)

var zones := {"library": [], "hand": [], "battlefield": [], "graveyard": [], "exile": [], "command": []}
var records: Array[Dictionary] = []
var location: Array[String] = []
var life := [40, 40, 40, 40]
var started := false

func load_deck(deck: Dictionary) -> bool:
    if not records.is_empty() or not deck.get("library") is Array:
        return false
    for group in ["commanders","library"]:
        for row in deck.get(group, []):
            var zone := "command" if group == "commanders" else "library"
            for i in range(int(row.quantity)):
                var item: Dictionary = row.duplicate(true)
                item.id = records.size()
                item.commander = zone == "command"
                records.append(item)
                location.append(zone)
                zones[zone].append(item.id)
    return not records.is_empty()

func move(id: int, dest: String) -> bool:
    if id < 0 or id >= records.size() or not zones.has(dest):
        return false
    var src := location[id]
    if src == dest or (dest == "command" and not records[id].commander):
        return false
    if not started and not (src == "library" and dest == "hand"):
        return false
    zones[src].erase(id)
    zones[dest].append(id)
    location[id] = dest
    moved.emit(id, src, dest)
    return true

func deal():
    if started:
        return
    for id in zones.hand:
        location[id] = "library"
    zones.library.append_array(zones.hand)
    zones.hand.clear()
    zones.library.shuffle()
    for i in range(mini(7,zones.library.size())):
        draw()

func draw():
    if not zones.library.is_empty():
        move(zones.library.back(),"hand")

func adjust(seat: int, delta: int):
    if seat >= 0 and seat < life.size():
        life[seat] += delta
        life_changed.emit(seat,life[seat])

func tag(id: int) -> String:
    var tags = records[id].get("categories",[])
    return str(tags[0]).get_slice("{",0) if tags else "Card"

func tint(id: int) -> Color:
    var colors := {"Land":"#245c66","Draw":"#34458a","Removal":"#783949","Ramp":"#287150","Tutor":"#70488c","Commander":"#654295"}
    return Color(colors.get(tag(id),"#414363"))
