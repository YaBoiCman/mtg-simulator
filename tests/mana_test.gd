extends SceneTree
const Model = preload("res://scripts/match_state.gd")
const Kind = Model.Kind
const Mana = Model.Mana

func _initialize():
    call_deferred("check")

func fixture() -> Dictionary:
    return {"commanders":[{"name":"Leader","quantity":1,"mana_cost":"{1}{U}","type_line":"Creature"}],
        "library":[{"name":"Island","quantity":2},{"name":"Swamp","quantity":2},{"name":"Wastes","quantity":1},
        {"name":"Three","quantity":1,"mana_cost":"{2}{U}","type_line":"Creature"},
        {"name":"Flash","quantity":1,"mana_cost":"{B}","type_line":"Instant"}]}

func check():
    var mana := Mana.new()
    assert(mana.plan("{0}").after == mana.pool)
    for cost in ["","{X}","{U/B}","{B/P}","{1}","{-1}","{U"]:
        assert(mana.plan(cost).has("error"))
    mana.pool.U = 2
    mana.pool.B = 1
    assert(mana.plan("{C}").has("error"))
    assert(mana.plan("{B}{B}").has("error"))
    assert(mana.plan("{U}{U}{1}").after.B == 0)
    assert(mana.plan("{U}{1}").flexible)
    assert(mana.plan("{U}{1}",{"B":1}).after.U == 1)
    for bad in [{"B":2},{"R":1},{"U":-1},{"Q":1},{"B":1.0},{"U":0}]:
        assert(mana.plan("{U}{1}",bad).has("error"))
    mana.pool.C = 1
    assert(mana.plan("{C}{U}").after.C == 0)
    assert(mana.pool.C == 1 and mana.pool.U == 2)
    var m := Model.new()
    assert(m.load_deck(fixture()))
    m.keep()
    assert(m.set_assisted(true).ok)
    for id in range(1,6):
        assert(m.move(id,"battlefield"))
    assert(m.mana_view(0).ready == 5 and m.mana_view(0).floating == 0)
    assert(m.toggle_tap(1).ok and m.toggle_tap(3).ok)
    assert(m.mana_view(0).ready == 3 and m.mana_view(0).floating == 2)
    assert(m.mana_view(0).potential == 5 and m.mana_view(1).floating == 0)
    var version := m.revision
    assert(not m.toggle_tap(1).ok)
    assert(not m.submit(m.action(Kind.UNTAP,0,1)).ok)
    assert(not m.submit(m.action(Kind.MOVE,0,6,"battlefield")).ok)
    assert(not m.move(6,"battlefield"))
    assert(not m.decision(0).choices.any(func(a): return a.kind == Kind.CAST and a.card_id == 6))
    assert(m.location[6] == "hand" and m.revision == version and m.mana_view(0).floating == 2)
    assert(m.toggle_tap(5).ok)
    assert(m.move(6,"battlefield"))
    assert(m.mana_view(0).potential == 2 and m.mana_view(0).floating == 0)
    assert(m.toggle_tap(2).ok)
    assert(not m.move(7,"battlefield"))
    assert(m.mana_view(0).pool.U == 1)
    assert(m.toggle_tap(4).ok and m.move(7,"battlefield"))
    assert(m.location[7] == "graveyard" and m.mana_view(0).pool.U == 1)
    m.advance_phase()
    assert(m.mana_view(0).floating == 0 and m.mana_view(0).ready == 0)
    for i in 4: m.advance_phase()
    assert(m.move_for(1,1,"battlefield"))
    var snapshot := m.decision(1)
    var idx: int = snapshot.choices.find_custom(func(a): return a.kind == Kind.PRODUCE)
    assert(m.choose(1,snapshot.revision,idx).ok)
    assert(m.mana_view(1).pool.U == 1 and m.mana_view(0).floating == 0)
    assert(m.set_assisted(false).ok and m.mana_view(1).floating == 0)
    assert(m.move(0,"battlefield"))
    assert(m.set_assisted(true).ok)
    for i in 15: m.advance_phase()
    assert(m.mana_view(0).ready == 5)
    var game = load("res://main.tscn").instantiate()
    game.selected_deck = fixture()
    root.add_child(game)
    await process_frame
    game.hand.keep_button.pressed.emit()
    var rail = game.rail
    rail.mode.pressed.emit()
    assert(game.state.assisted)
    for id in [1,2,3]:
        rail.play(id)
        game.board.cards.back().action_requested.emit(game.board.cards.back(),"tap")
    assert(rail.amounts.U.text == "U 2")
    rail.play(0)
    assert(rail.list.get_child(-1).disabled)
    rail.close_panel()
    assert(game.state.mana_view(0).floating == 3)
    rail.play(0)
    rail.list.get_child(3).get_child(3).pressed.emit()
    assert(not rail.list.get_child(-1).disabled)
    rail.list.get_child(-1).pressed.emit()
    assert(game.state.location[0] == "battlefield" and game.state.mana_view(0).pool.U == 1)
    rail.play(6)
    assert(rail.dialog.visible and game.state.location[6] == "hand")
    rail.close_panel()
    rail.mode.pressed.emit()
    assert(not game.state.assisted and game.state.mana_view(0).floating == 0)
    rail.play(6)
    assert(game.state.location[6] == "battlefield")
    game.queue_free()
    await process_frame
    print("PASS: manual mana, five sources, exact costs, generic picker, phase reset, AI, HUD and modes")
    quit()
