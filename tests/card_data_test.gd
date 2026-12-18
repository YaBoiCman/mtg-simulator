extends SceneTree
const Viewer = preload("res://card_view/view.gd")

func _initialize():
    var deck = JSON.parse_string(FileAccess.get_file_as_string("res://deck_import/active.json"))
    if not FileAccess.file_exists(Viewer.DATA_PATH):
        assert(Viewer.fields(deck.commanders[0]).is_empty())
        assert(Viewer.summary(deck.commanders[0]).is_empty())
        print("PASS: offline fallback without optional card data")
        quit()
        return
    var count := 0
    for row in deck.commanders + deck.library:
        for side in range(row.name.split(" // ").size()):
            var face := Viewer.fields(row,side)
            assert(face.name == row.name.get_slice(" // ",side))
            assert(not face.type_line.is_empty() and not face.oracle_text.is_empty())
            assert(not Viewer.details(row,side).is_empty())
            count += 1
    assert(count == 91)
    assert(Viewer.summary(deck.commanders[0]).contains("{1}{U}"))
    assert(Viewer.summary(deck.commanders[0],1).contains("5/5"))
    print("PASS: Rona fixture gameplay data, 91 faces and reverse stats")
    quit()
