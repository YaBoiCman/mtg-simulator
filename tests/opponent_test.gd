extends SceneTree

func _initialize():
    call_deferred("check")

func audit(model):
    for seat in range(4):
        var player = model._players[seat]
        var seen := {}
        for zone in player.zones:
            for id in player.zones[zone]:
                assert(not seen.has(id))
                assert(player.location[id] == zone)
                assert(player.records[id].seat == seat and player.records[id].id == id)
                seen[id] = true
        assert(seen.size() == player.records.size())

func click(point: Vector2):
    for pressed in [true, false]:
        var event := InputEventMouseButton.new()
        event.position = point
        event.button_index = MOUSE_BUTTON_LEFT
        event.pressed = pressed
        root.push_input(event, true)
    await process_frame

func check():
    var model = preload("res://scripts/match_state.gd").new()
    var small := {"library":[{"name":"Private", "quantity":8}]}
    var other := {"library":[{"name":"Different", "quantity":2}]}
    assert(not model.load_decks([small, other, {}, small]))
    assert(model.load_decks([small, other, small, small]))
    assert(model.public_view(1).hand == 2 and model.public_view(1).library == 0)
    assert(model._players[1].records[0].name == "Different")
    assert(not str(model.public_view(2)).contains("Private"))
    model.started = true
    assert(not model.draw_for(1) and not model.draw_for(-1))
    assert(model.draw_for(2) and not model.draw_for(2))
    assert(model.public_view(3).library == 1)
    audit(model)

    root.size = Vector2i(1152,648)
    var game = load("res://main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    model = game.state
    var rail = game.rail
    var portraits = game.hud.rivals
    var before := []
    for player in model._players:
        assert(player.zones.hand.size() == 7 and player.zones.library.size() == 92)
        assert(player.zones.command == [0] and player.records.size() == 100)
        assert(player.zones not in before)
        before.append(player.zones.duplicate(true))
    game.hand.mulligan_button.pressed.emit()
    await process_frame
    for seat in range(1,4):
        assert(model._players[seat].zones == before[seat])
    game.hand.keep_button.pressed.emit()
    await process_frame
    var local = model.zones.duplicate(true)
    assert(model.draw_for(1))
    assert(model.public_view(1).hand == 8 and model.public_view(1).library == 91)
    assert(model._players[2].zones == before[2])
    assert(model.move_for(2, 0, "battlefield"))
    assert(model.public_view(2).battlefield[0].seat == 2)
    assert(model._players[3].zones == before[3])
    assert(model.zones == local and game.hand.hand.size() == 7 and game.board.cards.is_empty())
    var snapshot = model.public_view(1)
    snapshot.command[0].name = "Changed"
    assert(model.records[0].name == model.public_view(1).command[0].name)
    audit(model)

    for dimensions in [Vector2i(1152,648), Vector2i(1440,900)]:
        root.size = dimensions
        await process_frame
        await process_frame
        assert(not portraits._has_point(portraits.size * 0.5))
        for i in range(3):
            await click(portraits.portrait_rect(i).get_center())
            assert(rail.opponent == i + 1)
            assert(rail.list.get_child(0) is Label)
            assert(rail.list.get_child_count() == 5)
            rail.show_opponent(i+1, "hand")
            assert(rail.public_zone == "")
            rail.close_panel()
            await process_frame
    portraits.selected_seat.emit(1)
    model.adjust(1,-3)
    assert(portraits.life[0] == 37)
    rail.list.get_child(1).pressed.emit()
    assert(rail.public_zone == "command")
    var count = rail.get_child_count()
    rail.list.get_child(1).pressed.emit()
    assert(rail.get_child_count() == count + 1 and rail.get_child(-1).layer == 50)
    rail.get_child(-1).queue_free()
    assert(model.move_for(1,0,"exile"))
    assert(rail.list.get_child(1).text == "No cards here")
    assert(model.zones == local)
    audit(model)
    game.queue_free()
    await process_frame
    print("PASS: seat isolation, separate decks, privacy, portrait input, resizing and public inspection")
    quit()
