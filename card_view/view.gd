extends RefCounted

static func lookup(title: String) -> Dictionary:
    var deck = JSON.parse_string(FileAccess.get_file_as_string("res://deck_import/active.json"))
    if deck is Dictionary:
        for group in ["commanders", "library"]:
            for row in deck.get(group, []):
                if row.name == title:
                    return row
    return {"name": title}

static func key(row: Dictionary, side: int) -> String:
    var base := str(row.name).validate_filename()
    if row.get("set") and row.get("collector"):
        base = (str(row.set).to_lower()+"-"+str(row.collector)).validate_filename()
    return base + ("-back" if side else "")

static func picture(row: Dictionary, side: int = 0) -> Texture2D:
    for ext in ["png","jpg","jpeg","webp"]:
        var path: String = "res://card_view/images/" + key(row,side) + "." + ext
        if ResourceLoader.exists(path):
            return load(path) as Texture2D
    return null

static func details(row: Dictionary, side: int = 0) -> String:
    var path: String = "res://card_view/images/" + key(row,side) + ".txt"
    if FileAccess.file_exists(path):
        return FileAccess.get_file_as_string(path).strip_edges()
    return ""

static func face(tex: Texture2D) -> TextureRect:
    var art := TextureRect.new()
    art.texture = tex
    art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    art.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return art

static func inspect_card(host: Node, row: Dictionary, side: int = 0):
    var layer := CanvasLayer.new()
    layer.layer = 50
    host.add_child(layer)
    var shade := ColorRect.new()
    shade.color = Color("#101523ed")
    layer.add_child(shade)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var panel := VBoxContainer.new()
    shade.add_child(panel)
    panel.set_anchor_and_offset(SIDE_LEFT,0.18,0)
    panel.set_anchor_and_offset(SIDE_RIGHT,0.82,0)
    panel.set_anchor_and_offset(SIDE_TOP,0.04,0)
    panel.set_anchor_and_offset(SIDE_BOTTOM,0.96,0)
    var heading := Label.new()
    var faces := str(row.name).split(" // ")
    heading.text = faces[side]
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size",22)
    panel.add_child(heading)
    var tex := picture(row,side)
    var info := details(row,side)
    if tex:
        var art := face(tex)
        art.size_flags_vertical = Control.SIZE_EXPAND_FILL
        panel.add_child(art)
    if not info.is_empty() or not tex:
        var text := RichTextLabel.new()
        text.text = info if info else "No local image or text yet.\nAdd card_view/images/" + key(row,side) + ".png or .txt"
        text.size_flags_vertical = Control.SIZE_EXPAND_FILL
        text.size_flags_stretch_ratio = 0.32 if tex else 1.0
        panel.add_child(text)
    var actions := HBoxContainer.new()
    actions.alignment = BoxContainer.ALIGNMENT_CENTER
    panel.add_child(actions)
    if faces.size() == 2:
        var flip := Button.new()
        flip.text = "Show front" if side else "Show back"
        actions.add_child(flip)
        flip.pressed.connect(func():
            layer.queue_free()
            inspect_card(host,row,1-side))
    var close := Button.new()
    close.text = "Close"
    actions.add_child(close)
    close.pressed.connect(layer.queue_free)
    close.grab_focus()
    shade.gui_input.connect(func(event):
        if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
            layer.queue_free())
