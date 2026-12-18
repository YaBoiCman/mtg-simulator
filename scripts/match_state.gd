extends RefCounted
const PlayerState = preload("res://scripts/player_state.gd")
const Mana = preload("res://scripts/mana.gd")
const Action = preload("res://scripts/game_action.gd")
const Kind = Action.Kind
const PUBLIC_ZONES = ["command", "battlefield", "graveyard", "exile"]

# Only local card IDs reach the hand and 3D board.
signal moved(id: int, origin: String, destination: String)
signal opponent_changed(seat: int)
signal life_changed(seat: int, value: int)

signal hand_redealt
signal match_started
signal tap_changed(id: int, tapped: bool)
signal action_applied(event: Dictionary)

var turns := preload("res://scripts/turn_manager.gd").new()
var revision := 0
var _applying := false
var _players: Array[PlayerState] = []
var life := [40, 40, 40, 40]
var started := false
var assisted := false
var card_data := {}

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
        for row in player.records:
            var faces: Array = card_data.get(row.name, [])
            if not faces.is_empty():
                for key in ["type_line","mana_cost"]:
                    if faces[0].has(key): row[key] = faces[0][key]
        player.deal()
        seats.append(player)
    _players = seats
    return true

func action(kind: int, seat: int, id := -1, dest := "", delta := 0) -> Action:
    return Action.new(kind, seat, revision, id, dest, delta)

func mana_view(seat: int) -> Dictionary:
    var player := _players[seat]
    var ready := 0
    for id in player.zones.battlefield:
        if not player.tapped.has(id) and Mana.source(player.records[id]):
            ready += 1
    var floating := Mana.total(player.mana.pool)
    return {"pool":player.mana.pool.duplicate(),"floating":floating,"ready":ready,"potential":ready+floating}

func set_assisted(value: bool) -> Dictionary:
    var request := action(Kind.SET_MODE,0)
    request.assisted = value
    return submit(request)

func play_action(seat: int, id: int) -> Action:
    if not assisted:
        return action(Kind.MOVE,seat,id,"battlefield")
    var row := _players[seat].records[id]
    return action(Kind.PLAY_LAND if Mana.land(row) else Kind.CAST,seat,id)

func quote(a: Action) -> Dictionary:
    var player := _players[a.seat]
    return player.mana.plan(player.records[a.card_id].get("mana_cost",""),a.payment)

# Empty string means the request is valid. Preview never mutates the match.
func validate(a: Action) -> String:
    if not a or a.seat < 0 or a.seat >= _players.size():
        return "Invalid seat"
    if _applying:
        return "Action in progress"
    if a.revision != revision:
        return "Stale action"
    if a.kind in [Kind.KEEP, Kind.MULLIGAN]:
        return "" if not started and a.seat == 0 else "Opening hand unavailable"
    if not started:
        return "Keep a hand first"
    var player := _players[a.seat]
    match a.kind:
        Kind.DRAW:
            if player.zones.library.is_empty(): return "Empty library"
        Kind.SET_MODE:
            if a.seat != 0 or a.assisted == assisted: return "Invalid mode change"
        Kind.PLAY_LAND, Kind.CAST:
            if not assisted: return "Enable Rules-assisted mode"
            if a.card_id < 0 or a.card_id >= player.records.size(): return "Invalid card"
            if player.location[a.card_id] not in ["hand","command"]: return "Play from hand or command"
            var row := player.records[a.card_id]
            if Mana.land(row) != (a.kind == Kind.PLAY_LAND): return "Wrong play action"
            if a.kind == Kind.CAST:
                var plan := quote(a)
                if plan.has("error"): return plan.error
                if plan.flexible and a.payment.is_empty(): return "Choose generic mana"
        Kind.PRODUCE:
            if not assisted or not player.zones.battlefield.has(a.card_id): return "Unavailable source"
            if not Mana.source(player.records[a.card_id]): return "Only basic lands produce mana here."
            if player.tapped.has(a.card_id): return "Already tapped"
        Kind.MOVE:
            if assisted and a.destination == "battlefield": return "Use play or cast in Rules-assisted mode."
            if not player.can_move(a.card_id, a.destination): return "Invalid move"
        Kind.TAP, Kind.UNTAP:
            if not player.zones.battlefield.has(a.card_id): return "Card is not on battlefield"
            if assisted and a.kind == Kind.UNTAP and Mana.source(player.records[a.card_id]):
                return "Basic lands untap on your next turn."
            if player.tapped.has(a.card_id) == (a.kind == Kind.TAP): return "Already in requested state"
        Kind.ADJUST_LIFE:
            if a.delta == 0: return "No life change"
        Kind.ADVANCE_PHASE:
            if a.seat != turns.current_player: return "Wrong active seat"
        _:
            return "Unknown action"
    return ""

func submit(a: Action) -> Dictionary:
    var reason := validate(a)
    if reason:
        return {"ok":false, "reason":reason, "revision":revision}
    # Signals run synchronously. Prevent callers from interleaving a second action.
    _applying = true
    revision += 1
    var player := _players[a.seat]
    var event := {"revision":revision, "kind":Kind.keys()[a.kind], "seat":a.seat}
    match a.kind:
        Kind.KEEP:
            started = true
            match_started.emit()
        Kind.MULLIGAN:
            player.deal()
            hand_redealt.emit()
        Kind.SET_MODE:
            assisted = a.assisted
            event.assisted = assisted
            for p in _players: p.mana.clear()
        Kind.DRAW, Kind.MOVE, Kind.PLAY_LAND, Kind.CAST:
            var id: int = player.zones.library.back() if a.kind == Kind.DRAW else a.card_id
            var dest := "hand" if a.kind == Kind.DRAW else a.destination
            if a.kind == Kind.PLAY_LAND:
                dest = "battlefield"
            if a.kind == Kind.CAST:
                var plan := quote(a)
                player.mana.pool = plan.after
                dest = Mana.destination(player.records[id])
            var src := player.location[id]
            player.move(id,dest)
            event.origin = src
            event.destination = dest
            if dest in PUBLIC_ZONES:
                event.card_id = id
            if a.seat == 0:
                moved.emit(id,src,dest)
            else:
                opponent_changed.emit(a.seat)
        Kind.TAP, Kind.UNTAP, Kind.PRODUCE:
            if a.kind == Kind.PRODUCE:
                event.color = Mana.source(player.records[a.card_id])
                player.mana.pool[event.color] += 1
            var tapped := a.kind != Kind.UNTAP
            if tapped:
                player.tapped[a.card_id] = true
            else:
                player.tapped.erase(a.card_id)
            event.card_id = a.card_id
            if a.seat == 0:
                tap_changed.emit(a.card_id,tapped)
            else:
                opponent_changed.emit(a.seat)
        Kind.ADJUST_LIFE:
            life[a.seat] += a.delta
            event.delta = a.delta
            life_changed.emit(a.seat,life[a.seat])
        Kind.ADVANCE_PHASE:
            if assisted:
                for p in _players: p.mana.clear()
            turns._advance_phase()
            if assisted and turns.current_player != a.seat:
                var active := _players[turns.current_player]
                for id in active.tapped.keys():
                    if Mana.source(active.records[id]):
                        active.tapped.erase(id)
                        if active.seat == 0: tap_changed.emit(id,false)
                if active.seat != 0: opponent_changed.emit(active.seat)
            event.phase = turns.get_phase_name()
            event.active = turns.current_player
            event.round = turns.turn_number
    event.make_read_only()
    action_applied.emit(event)
    _applying = false
    return {"ok":true, "event":event, "revision":revision}

# Manual sandbox shortcuts. The player can manage any seat even out of turn.
func move(id: int, dest: String) -> bool:
    return move_for(0,id,dest)

func move_for(seat: int, id: int, dest: String) -> bool:
    if assisted and dest == "battlefield" and seat >= 0 and seat < _players.size() and id >= 0 and id < _players[seat].records.size():
        return submit(play_action(seat,id)).ok
    return submit(action(Kind.MOVE,seat,id,dest)).ok

func deal():
    submit(action(Kind.MULLIGAN,0))

func keep():
    submit(action(Kind.KEEP,0))

func draw():
    draw_for(0)

func draw_for(seat: int) -> bool:
    return submit(action(Kind.DRAW,seat)).ok

func adjust(seat: int, delta: int):
    submit(action(Kind.ADJUST_LIFE,seat,-1,"",delta))

func is_tapped(seat: int, id: int) -> bool:
    return _players[seat].tapped.has(id)

func toggle_tap(id: int):
    var kind := Kind.UNTAP if _players[0].tapped.has(id) else Kind.TAP
    if assisted and Mana.source(records[id]): kind = Kind.PRODUCE
    return submit(action(kind,0,id))

func advance_phase():
    submit(action(Kind.ADVANCE_PHASE,turns.current_player))

# Public views contain no private IDs, draw order or references to live records.
func public_view(seat: int) -> Dictionary:
    if seat < 0 or seat >= _players.size():
        return {}
    var player := _players[seat]
    var view := {"life": life[seat], "hand": player.zones.hand.size(),
        "library": player.zones.library.size()}
    view.mana = mana_view(seat)
    for zone in PUBLIC_ZONES:
        view[zone] = []
        for id in player.zones[zone]:
            var row := player.records[id].duplicate(true)
            if zone == "battlefield":
                row.tapped = player.tapped.has(id)
            view[zone].append(row)
    return view

# A controller receives a snapshot and returns a choice index. Rebuild the
# choices on submission so modified snapshots cannot grant extra permissions.
func decision(seat: int) -> Dictionary:
    if seat < 0 or seat >= _players.size(): return {}
    var seats := []
    for i in _players.size():
        seats.append(public_view(i))
    var hand := []
    for id in _players[seat].zones.hand:
        hand.append(_players[seat].records[id].duplicate(true))
    return {"seat":seat, "revision":revision, "active":turns.current_player,
        "phase":turns.get_phase_name(), "round":turns.turn_number,
        "seats":seats, "hand":hand, "choices":_choices(seat)}

func _choices(seat: int) -> Array[Action]:
    var choices: Array[Action] = []
    if seat < 0 or seat >= _players.size(): return choices
    if not started:
        if seat == 0:
            choices.append(action(Kind.KEEP,seat))
            choices.append(action(Kind.MULLIGAN,seat))
        return choices
    if seat != turns.current_player: return choices
    var player := _players[seat]
    if not player.zones.library.is_empty():
        choices.append(action(Kind.DRAW,seat))
    for zone in ["hand","command"]:
        for id in player.zones[zone]:
            var play := play_action(seat,id)
            if play.kind == Kind.CAST:
                var plan := quote(play)
                if plan.get("flexible",false): play.payment = plan.extra
            if validate(play).is_empty(): choices.append(play)
    for id in player.zones.battlefield:
        if assisted and Mana.source(player.records[id]):
            if not player.tapped.has(id): choices.append(action(Kind.PRODUCE,seat,id))
        else:
            choices.append(action(Kind.UNTAP if player.tapped.has(id) else Kind.TAP,seat,id))
    choices.append(action(Kind.ADVANCE_PHASE,seat))
    return choices

func choose(seat: int, version: int, index: int) -> Dictionary:
    if version != revision:
        return {"ok":false,"reason":"Stale decision","revision":revision}
    var choices := _choices(seat)
    if index < 0 or index >= choices.size():
        return {"ok":false,"reason":"Unavailable choice","revision":revision}
    return submit(choices[index])

func tag(id: int) -> String:
    var tags = records[id].get("categories",[])
    return str(tags[0]).get_slice("{",0) if tags else "Card"

func tint(id: int) -> Color:
    var colors := {"Land":"#245c66","Draw":"#34458a","Removal":"#783949","Ramp":"#287150","Tutor":"#70488c","Commander":"#654295"}
    return Color(colors.get(tag(id),"#414363"))
