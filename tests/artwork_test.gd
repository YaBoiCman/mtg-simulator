extends SceneTree
const Art = preload("res://card_view/artwork.gd")

func _initialize():
    var row := {"name":"First // Second", "set":"SET", "collector":"012a"}
    assert(Art.candidates(row,0) == ["set-012a", "First"])
    assert(Art.candidates(row,1) == ["set-012a-back", "Second"])
    var folder := OS.get_environment("TMPDIR")
    if folder.is_empty():
        folder = OS.get_user_data_dir()
    folder = folder.path_join("sky-test-" + str(Time.get_ticks_usec()))
    assert(DirAccess.make_dir_recursive_absolute(folder) == OK)
    var image := Image.create(1200,600,false,Image.FORMAT_RGB8)
    var by_name := folder.path_join("First.png")
    var exact := folder.path_join("set-012a.png")
    var back := folder.path_join("Second.png")
    image.fill(Color.RED)
    assert(image.save_png(by_name) == OK)
    var generic := Art.illustration(row,0,folder)
    assert(generic.get_size() == Vector2(1024,512))
    image.fill(Color.BLUE)
    assert(image.save_png(exact) == OK)
    var specific := Art.illustration(row,0,folder)
    assert(specific != generic and specific == Art.illustration(row,0,folder))
    assert(Art.illustration(row,1,folder) == null)
    assert(image.save_png(back) == OK)
    assert(Art.illustration(row,1,folder) != null)
    for file in [by_name, exact, back, folder]:
        assert(DirAccess.remove_absolute(file) == OK)
    print("PASS: illustration selection, reverse faces, shared textures, size limit and fallback")
    quit()
