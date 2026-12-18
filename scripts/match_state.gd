extends RefCounted
const PlayerState = preload("res://scripts/player_state.gd")
const PUBLIC_ZONES = ["command", "battlefield", "graveyard", "exile"]

# Only local card IDs reach the hand and 3D board.
signal moved(id: int, origin: String, destination: String)
signal opponent_changed(seat: int)
signal life_changed(seat: int, value: int)

var _players: Array[PlayerState] = []
var life := [40, 40, 40, 40]
var started := false

# Existing player controls always operate on seat zero.
var zones: Dictionary:
    get: return _players[0].zones
var records: Array[Dictionary]:
    get: return _players[0].records
var location: Array[String]:
    get: return _players[0].location

func load_deck(deck: Dictionary) -> bool:
    return load_decks([deck, deck, deck, deck])

func load_decks(decks: Array) -> bool:
    if not _players.is_empty() or decks.size() != life.size():
        return false
    var seats: Array[PlayerState] = []
    for seat in range(decks.size()):
        var player := PlayerState.new(seat)
        if not decks[seat] is Dictionary or not player.load_deck(decks[seat]):
            return false
        player.deal()
        seats.append(player)
    _players = seats
    return true

func move(id: int, dest: String) -> bool:
    return move_for(0, id, dest)

func move_for(seat: int, id: int, dest: String) -> bool:
    if not started or seat < 0 or seat >= _players.size():
        return false
    var player := _players[seat]
    if id < 0 or id >= player.records.size():
        return false
    var src := player.location[id]
    if not player.move(id, dest):
        return false
    if seat == 0:
        moved.emit(id, src, dest)
    else:
        opponent_changed.emit(seat)
    return true

func deal():
    if not started:
        _players[0].deal()

func draw():
    draw_for(0)

func draw_for(seat: int) -> bool:
    if seat < 0 or seat >= _players.size():
        return false
    var library: Array = _players[seat].zones.library
    return not library.is_empty() and move_for(seat, library.back(), "hand")

# Public views contain no private IDs, draw order or references to live records.
func public_view(seat: int) -> Dictionary:
    if seat < 0 or seat >= _players.size():
        return {}
    var player := _players[seat]
    var view := {"life": life[seat], "hand": player.zones.hand.size(),
        "library": player.zones.library.size()}
    for zone in PUBLIC_ZONES:
        view[zone] = []
        for id in player.zones[zone]:
            view[zone].append(player.records[id].duplicate(true))
    return view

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
