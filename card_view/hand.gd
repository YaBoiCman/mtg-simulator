extends "res://scripts/hand_manager.gd"
const Viewer = preload("res://card_view/view.gd")

func show_id(id: int):
    var row = state.records[id]
    add_card_to_hand([row.name,state.tint(id).to_html()])
    var item: Control = hand.back()
    item.set_meta("id",id)
    item.set_meta("printing",row)
    item.tooltip_text = "%s  ·  #%d\nRight-click to inspect · Shift-click to move" % [row.name,id+1]
    var tex := Viewer.picture(row)
    for child in item.get_children():
        if tex:
            child.hide()
        elif child is Label:
            child.clip_text = true
            child.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
            child.text = state.tag(id) if child.text == "Sample ability" else row.name.get_slice(" // ",0)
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
