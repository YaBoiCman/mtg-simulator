extends SceneTree
const Parser = preload("res://deck_import/deck_parser.gd")

func _initialize():
    call_deferred("check")

func check():
    var scene := preload("res://pregame.tscn").instantiate()
    var path := "user://test_%s.json" % Time.get_ticks_usec()
    scene.save_path = path
    root.add_child(scene)
    await process_frame
    assert(not scene.begin.disabled)
    scene.open_file("res://deck_import/rona.txt")
    assert(scene.selected.commanders[0].printing_key == "mom:75")
    assert(scene.selected.excluded.size() == 8 and "100 cards" in scene.preview.text)
    var csv := Parser.parse('Quantity,Name,Edition Code,Collector Number,Category\n1,"Test, One",ABC,001,Commander\n99,Forest,abc,2,Land')
    assert(csv.commanders[0].name == "Test, One" and csv.library[0].quantity == 99)
    assert(Parser.parse("Commander\n1 A\n1 B\nDeck\n98 Plains").commanders.size() == 2)
    assert(Parser.parse("1 Test *CMDR*\n99999999 Plains").has("error"))
    scene.editor.text = "1 Test, Leader (ABC) 2\n1 Sol Ring (CMM) 396 *F* #Ramp\n98 Island\nSIDEBOARD:\n1 Forest"
    scene.review()
    assert(scene.begin.disabled)
    scene.commander.text = "Test, Leader"
    scene.review()
    assert(scene.selected.library[0].foil and scene.selected.library[0].categories == ["Ramp"])
    assert(scene.selected.excluded.size() == 1)
    scene.begin.pressed.emit()
    var game = scene.game
    await process_frame
    for seat in range(4):
        var view = game.state.public_view(seat)
        assert(view.command[0].name == "Test, Leader" and view.hand == 7 and view.library == 92)
    game.hand.keep_button.pressed.emit()
    assert(game.state.started)
    game.queue_free()
    var menu := preload("res://pregame.tscn").instantiate()
    menu.save_path = path
    root.add_child(menu)
    menu.restore()
    assert(menu.selected.commanders[0].name == "Test, Leader")
    DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
    menu.queue_free()
    await process_frame
    print("PASS: pregame file, CSV, pasted lists, validation, four seats and last import")
    quit()
