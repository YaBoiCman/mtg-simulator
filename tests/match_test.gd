extends SceneTree
var game
func _initialize():
    call_deferred("check")

func audit():
    var model = game.state
    var seen := {}
    for zone in model.zones:
        for id in model.zones[zone]:
            assert(not seen.has(id))
            assert(model.location[id] == zone)
            seen[id] = true
    assert(seen.size()==100)
    assert(game.hand.hand.size()==model.zones.hand.size())
    assert(game.board.cards.size()==model.zones.battlefield.size())

func check():
    root.size = Vector2i(1152,648)
    game = load("res://main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    var model=game.state
    var rail=game.rail
    var z=model.zones
    assert(z.library.size()==92 and z.hand.size()==7 and z.command.size()==1)
    var rona=z.command.front()
    assert(model.records[rona].name.begins_with("Rona,"))
    assert(not model.move(rona,"battlefield"))
    for i in range(4):
        game.hand.mulligan_button.pressed.emit()
        await process_frame
        audit()
    game.hand.keep_button.pressed.emit()
    await process_frame
    assert(rail.visible and game.hud.visible and model.started)
    rail.buttons.command.pressed.emit()
    await process_frame
    assert(rail.list.get_child(1).text=="Play to battlefield")
    rail.list.get_child(1).pressed.emit()
    assert(z.battlefield.has(rona))
    game.board.cards[0].action_requested.emit(game.board.cards[0],"menu")
    rail.list.get_child(1).pressed.emit()
    assert(game.board.cards[0].tapped)
    for d in ["graveyard","exile","command"]:
        rail.send(rona,d)
        audit()
        assert(z[d].has(rona))
    assert(not model.move(z.hand[0],"command"))
    var evt=InputEventMouseButton.new()
    evt.button_index=MOUSE_BUTTON_LEFT
    evt.pressed=true
    var id=z.hand[0]
    game.hand.hand[0].gui_input.emit(evt)
    assert(z.battlefield.has(id))
    rail.send(id,"hand")
    assert(game.hand.hand.back().get_meta("id")==id)
    rail.send(id,"library")
    rail.buttons.library.pressed.emit()
    assert(z.hand.back()==id)
    audit()
    rail.life_dialog()
    rail.list.get_child(0).get_child(1).pressed.emit()
    rail.list.get_child(2).get_child(4).pressed.emit()
    assert(model.life==[39,40,45,40])
    assert(game.hud.rivals.life[1]==45)
    rail.close_panel()
    for i in range(20):
        game.hud.phase_button.pressed.emit()
    assert(game.turns.current_player==0 and game.turns.turn_number==2)
    await process_frame
    print("Layout ",root.get_visible_rect()," ",rail.buttons.command.get_global_rect()," ",rail.buttons.library.get_global_rect()," ",rail.life_label.get_global_rect())
    while not z.library.is_empty():
        model.draw()
    assert(z.hand.size()==99 and rail.buttons.library.disabled)
    var islands=[]
    for n in z.hand:
        if model.records[n].name=="Island":
            islands.append(n)
    assert(islands.size()==10)
    model.move(islands[0],"graveyard")
    model.move(islands[1],"exile")
    assert(z.graveyard==[islands[0]] and z.exile==[islands[1]])
    audit()
    rail.browse("graveyard")
    await process_frame
    rail.list.get_child(0).pressed.emit()
    rail.list.get_child(0).pressed.emit()
    await process_frame
    for j in range(30):
        model.move(z.hand[0],"battlefield")
    audit()
    await create_timer(0.5).timeout
    print("PASS: IDs, deal, mulligan, controls, zones, life, turn cycling, duplicate Islands, depletion, layout")
    game.queue_free()
    await process_frame
    quit()
