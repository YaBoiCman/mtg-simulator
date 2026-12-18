extends "res://scripts/hand_manager.gd"
const Viewer = preload("res://card_view/view.gd")

func show_id(id: int):
    var row = state.records[id]
    add_card_to_hand([row.name,state.tint(id).to_html()])
    var item: Control = hand.back()
    item.set_meta("id",id)
    item.set_meta("printing",row)
    item.tooltip_text = "%s  ·  #%d\nRight-click to inspect · Shift-click to move" % [row.name,id+1]
    var info := Viewer.details(row)
    var stats := Viewer.summary(row)
    if not stats.is_empty():
        item.tooltip_text += "\n" + stats + "\n" + info
    var tex := Viewer.picture(row)
    for child in item.get_children():
        if tex:
            child.hide()
        elif child is ColorRect:
            child.position.y = 54
            var illustration := Viewer.Artwork.illustration(row)
            if not illustration:
                var preview := Label.new()
                preview.text = info if info else stats
                preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
                preview.clip_text = true
                preview.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
                preview.add_theme_font_size_override("font_size", 11)
                preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
                child.add_child(preview)
                preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
                continue
            var art := Viewer.face(illustration)
            child.add_child(art)
            art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
            art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
        elif child is Label:
            child.clip_text = true
            child.size.x = 120
            child.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
            var cost: String = Viewer.fields(row).get("mana_cost", "")
            if child.text == "Sample ability":
                child.position.y = 25
                child.size.y = 25
                child.text = cost if cost else state.tag(id)
            else:
                child.text = row.name.get_slice(" // ",0)
    if tex:
        var art := Viewer.face(tex)
        item.add_child(art)
        art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func remove_id(id: int):
    for item in hand:
        if item.get_meta("id") == id:
            hand.erase(item)
            item.queue_free()
            arrange_hand()
            return
