extends RefCounted
const Artwork = preload("res://card_view/artwork.gd")

static func lookup(title: String) -> Dictionary:
    var deck = JSON.parse_string(FileAccess.get_file_as_string("res://deck_import/active.json"))
    if deck is Dictionary:
        for group in ["commanders", "library"]:
            for row in deck.get(group, []):
                if row.name == title:
                    return row
    return {"name": title}

static func key(row: Dictionary, side: int) -> String:
    return Artwork.key(row, side)

static func picture(row: Dictionary, side: int = 0) -> Texture2D:
    for stem in Artwork.candidates(row, side):
        for ext in Artwork.EXTENSIONS:
            var path: String = "res://card_view/images/" + stem + "." + ext
            if ResourceLoader.exists(path):
                return load(path) as Texture2D
    return null

const DATA_PATH = "res://card_view/card_data.json"
static var _data: Dictionary = _load_data()

static func _load_data() -> Dictionary:
    if not FileAccess.file_exists(DATA_PATH):
        return {}
    var data = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
    return data if data is Dictionary else {}

static func fields(row: Dictionary, side := 0) -> Dictionary:
    var faces: Array = _data.get(row.name, [])
    return faces[side] if side < faces.size() else {}

static func summary(row: Dictionary, side := 0) -> String:
    var data := fields(row, side)
    var parts := PackedStringArray()
    for field in ["mana_cost", "type_line"]:
        if data.get(field, "") != "":
            parts.append(data[field])
    if data.has("power"):
        parts.append(data.power + "/" + data.toughness)
    for stat in ["loyalty", "defense"]:
        if data.has(stat):
            parts.append(stat.capitalize() + " " + data[stat])
    return "   ·   ".join(parts)

static func details(row: Dictionary, side: int = 0) -> String:
    var path: String = "res://card_view/images/" + key(row,side) + ".txt"
    if FileAccess.file_exists(path):
        return FileAccess.get_file_as_string(path).strip_edges()
    return fields(row,side).get("oracle_text", "")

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
    panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    panel.set_anchor_and_offset(SIDE_LEFT,0.18,0)
    panel.set_anchor_and_offset(SIDE_RIGHT,0.82,0)
    panel.set_anchor_and_offset(SIDE_TOP,0.04,0)
    panel.set_anchor_and_offset(SIDE_BOTTOM,0.96,0)
    var heading := Label.new()
    var faces := str(row.name).split(" // ")
    if _data.get(row.name, []).size() == 2:
        faces = PackedStringArray([_data[row.name][0].name, _data[row.name][1].name])
    heading.text = faces[side]
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size",22)
    panel.add_child(heading)
    var tex := picture(row,side)
    var info := details(row,side)
    var stats := Label.new()
    stats.text = summary(row,side)
    stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    stats.add_theme_color_override("font_color", Color("#ffe2aa"))
    panel.add_child(stats)
    if not tex:
        tex = Artwork.illustration(row, side)
    if tex:
        var art := face(tex)
        art.size_flags_vertical = Control.SIZE_EXPAND_FILL
        panel.add_child(art)
    if not tex and fields(row,side).is_empty():
        meta_panel(panel, row, side)
    if not info.is_empty():
        var text := RichTextLabel.new()
        var box := PanelContainer.new()
        box.size_flags_vertical = Control.SIZE_EXPAND_FILL
        var style := StyleBoxFlat.new()
        style.bg_color = Color("#162c42")
        style.set_content_margin_all(20)
        style.set_corner_radius_all(10)
        box.add_theme_stylebox_override("panel", style)
        panel.add_child(box)
        box.add_child(text)
        text.text = info
        text.selection_enabled = true
        text.add_theme_font_size_override("normal_font_size", 19)
        text.size_flags_vertical = Control.SIZE_EXPAND_FILL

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

static func meta_panel(panel: VBoxContainer, row: Dictionary, side: int):
    var box := PanelContainer.new()
    var style := StyleBoxFlat.new()
    style.bg_color = Color("#1e3946")
    style.border_color = Color("#bf9c64")
    style.set_border_width_all(2)
    style.set_corner_radius_all(12)
    style.set_content_margin_all(16)
    box.add_theme_stylebox_override("panel",style)
    panel.add_child(box)
    var labels := VBoxContainer.new()
    labels.add_theme_constant_override("separation",9)
    box.add_child(labels)
    var tags := PackedStringArray()
    for raw in row.get("categories",[]):
        tags.append(str(raw).get_slice("{",0))
    var parts := str(row.name).split(" // ")
    var meta := str(int(row.get("quantity",1)))+" in deck"
    if row.get("foil",false):
        meta += "   •   Foil"
    if parts.size() > 1:
        meta += "   •   " + ("Back" if side else "Front")
    var lines := [key(row,side).to_upper(),meta]
    if not tags.is_empty():
        lines.append("Deck tags   ·   "+", ".join(tags))
    if parts.size() > 1:
        lines.append("Other face   ·   "+parts[1-side])
    if details(row,side).is_empty():
        lines.append("No rules text imported")
    for line in lines:
        var label := Label.new()
        label.text = line
        label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        label.add_theme_font_size_override("font_size",17)
        label.add_theme_color_override("font_color",Color("#f6dc9e") if labels.get_child_count()==0 else Color("#dce8ee"))
        labels.add_child(label)
