extends SceneTree
const Model = preload("res://scripts/match_state.gd")
const Kind = Model.Kind
var events := []

func _initialize():
    call_deferred("check")

func choose_kind(model, seat: int, kind: int, id := -1) -> Dictionary:
    var view = model.decision(seat)
    for index in view.choices.size():
        var option = view.choices[index]
        assert(model.validate(option) == "")
        if option.kind == kind and option.card_id == id:
            return model.choose(seat,view.revision,index)
    assert(false, "Expected choice missing")
    return {}

func check():
    var model := Model.new()
    assert(not model.submit(null).ok)
    var deck := {"commanders":[{"name":"Leader","quantity":1}],
        "library":[{"name":"Secret","quantity":8,"categories":["Private"]}]}
    assert(model.load_deck(deck))
    model.action_applied.connect(events.append)
    assert(model.decision(-1).is_empty())
    assert(not model.draw_for(0))
    assert(not model.submit(model.action(999,0)).ok)
    assert(not model.submit(model.action(Kind.KEEP,1)).ok)
    assert(events.is_empty() and model.revision == 0)
    assert(choose_kind(model,0,Kind.MULLIGAN).ok)
    assert(choose_kind(model,0,Kind.KEEP).ok)
    assert(not model.submit(model.action(Kind.MULLIGAN,0)).ok)
    var before := model.decision(0)
    var stale := model.action(Kind.DRAW,0)
    assert(not model.submit(model.action(Kind.ADVANCE_PHASE,1)).ok)
    assert(not model.choose(1,model.revision,0).ok)
    assert(not model.choose(0,model.revision,-1).ok)
    assert(not model.move(-1,"hand") and not model.move(1,"command"))
    assert(not model.submit(model.action(Kind.TAP,0,0)).ok)
    assert(model.revision == before.revision and events.size() == 2)
    for i in 5:
        assert(choose_kind(model,0,Kind.ADVANCE_PHASE).ok)
    assert(model.turns.current_player == 1)
    assert(not model.submit(stale).ok and not model.choose(0,before.revision,0).ok)
    var view := model.decision(1)
    assert(view.active == 1 and view.hand.size() == 7)
    assert(not str(view.seats).contains("Secret"))
    assert(view.seats[2].hand == 7 and view.seats[2].library == 1)
    view.hand[0].categories.clear()
    view.seats[0].command[0].name = "Changed"
    assert(model.decision(1).hand[0].categories == ["Private"])
    assert(model.records[0].name == "Leader")
    # The returned object isn't trusted. Only the original index is executed.
    assert(view.choices[0].kind == Kind.DRAW)
    view.choices[0].kind = Kind.ADJUST_LIFE
    view.choices[0].delta = 99
    assert(model.choose(1,view.revision,0).ok)
    assert(model.life[1] == 40 and model.public_view(1).hand == 8)
    assert(not events.back().has("card_id") and events.back().kind == "DRAW")
    assert(not model.draw_for(1))
    assert(choose_kind(model,1,Kind.MOVE,0).ok)
    assert(choose_kind(model,1,Kind.TAP,0).ok)
    assert(model.public_view(1).battlefield[0].tapped)
    assert(not model.submit(model.action(Kind.TAP,1,0)).ok)
    assert(choose_kind(model,1,Kind.UNTAP,0).ok)
    assert(choose_kind(model,1,Kind.TAP,0).ok)
    assert(model.move_for(1,0,"command") and model.move_for(1,0,"battlefield"))
    assert(not model.public_view(1).battlefield[0].tapped)
    assert(model.zones.command == [0] and model.zones.hand.size() == 7)
    model.adjust(2,-4)
    assert(model.life == [40,40,36,40] and events.size() == model.revision)
    for i in events.size(): assert(events[i].revision == i+1)

    var game = load("res://main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    var state = game.state
    state.deal()
    assert(game.hand.hand.size() == 7)
    state.keep()
    assert(game.hud.visible and not game.hand.keep_button.visible)
    assert(state.move(0,"battlefield"))
    var card = game.board.cards[0]
    var click := InputEventMouseButton.new()
    click.button_index = MOUSE_BUTTON_LEFT
    click.pressed = true
    click.double_click = true
    card.on_input(null,click,Vector3.ZERO,Vector3.ZERO,0)
    assert(card.tapped and state.public_view(0).battlefield[0].tapped)
    game.rail.tap(0)
    assert(not card.tapped and not state.public_view(0).battlefield[0].tapped)
    game.queue_free()
    await process_frame
    print("PASS: action validation, private choices, stale decisions, events, seat isolation and tap controls")
    quit()
