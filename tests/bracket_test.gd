extends SceneTree
const Pool = preload("res://deck_import/opponent_pool.gd")

func _initialize():
    call_deferred("check")

func deck(name: String, partner := "") -> Dictionary:
    var leaders := [{"name":name,"quantity":1}]
    if partner: leaders.append({"name":partner,"quantity":1})
    return {"commanders":leaders,"library":[{"name":"Island","quantity":100-leaders.size()}],"excluded":[]}

func check():
    var item := {"id":1,"deckFormat":3,"edhBracket":3,"private":false,
        "categories":[{"isPremier":true,"name":"Leader"},{"name":"Bench","includedInDeck":false}],
        "cards":[{"card":{"oracleCard":{"name":"A"}},"categories":["Leader"],"quantity":1},
        {"card":{"oracleCard":{"name":"Island"}},"quantity":99},
        {"categories":["Bench"],"quantity":5}]}
    assert(Pool.convert(item,Pool.ARCH,3).commanders[0].name == "A")
    assert(Pool.convert(item,Pool.ARCH,4).is_empty())
    item.private = true
    assert(Pool.ids({"results":[item]},Pool.ARCH,3).is_empty())
    var mox := {"format":"commander","visibility":"public","bracket":3,"boards":{
        "commanders":{"cards":{"one":{"quantity":1,"card":{"name":"B"}}}},
        "mainboard":{"cards":{"two":{"quantity":99,"card":{"name":"Mountain"}}}}}}
    assert(Pool.convert(mox,Pool.MOX,3).library[0].name == "Mountain")
    mox.userBracket = 4
    assert(Pool.convert(mox,Pool.MOX,3).is_empty())
    mox.boards.mainboard.cards.two.quantity = 98
    assert(Pool.convert(mox,Pool.MOX,4).is_empty())
    var menu = preload("res://pregame.tscn").instantiate()
    var r = menu.rivals
    var path := "user://pool_%s.json" % Time.get_ticks_usec()
    r.pool.path = path
    root.add_child(menu)
    r.bracket.select(3)
    r.reset(menu.selected)
    assert(menu.begin.disabled)
    assert(r.pool.add(deck("A","Shared"),3))
    assert(r.pool.add(deck("B","Shared"),3))
    assert(r.pool.add(deck("C"),3))
    assert(r.pool.add(deck("D"),4))
    assert(r.pool.add(deck("Rona, Herald of Invasion"),3))
    r.randomize_saved()
    assert(menu.begin.disabled and r.options.size() == 3)
    assert(r.pool.add(deck("E"),3))
    assert(r.pool.save())
    var saved := Pool.new()
    saved.path = path
    saved.read()
    assert(saved.entries.size() == 6)
    DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
    r.randomize_saved()
    assert(not menu.begin.disabled)
    r.picks[0].select(1)
    r.picks[1].select(2)
    r.update()
    assert(menu.begin.disabled)
    r.randomize_saved()
    var expected = r.decks()
    menu.launch()
    var game = menu.game
    await process_frame
    for i in range(3):
        var view = game.state.public_view(i+1)
        assert(view.command[0].name == expected[i].commanders[0].name)
        assert(view.hand == 7 and view.library == 93 - view.command.size())
    game.queue_free()
    await process_frame
    print("PASS: bracket filters, site adapters, partner exclusion, offline pool, seat assignment")
    quit()
