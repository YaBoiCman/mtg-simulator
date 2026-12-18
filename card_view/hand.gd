extends "res://deck_import/imported_hand.gd"
const Viewer = preload("res://card_view/view.gd")

func _ready():
    super()
    for i in range(commander_names.size()):
        var row := Viewer.lookup(commander_names[i])
        var button := Button.new()
        add_child(button)
        button.set_anchors_preset(Control.PRESET_TOP_LEFT)
        button.position = Vector2(16,116+i*132)
        button.size = Vector2(166,124)
        button.text = "COMMANDER\n" + str(row.name).get_slice(" // ",0).replace(", ",",\n") + "\nInspect"
        button.add_theme_font_size_override("font_size",14)
        button.add_theme_color_override("font_color",Color("#ffe29f"))
        button.tooltip_text = row.name
        button.pressed.connect(Viewer.inspect_card.bind(self,row,0))
        var tex := Viewer.picture(row)
        if tex:
            button.text = "Commander"
            button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
            button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
            button.expand_icon = true
            button.icon = tex

func add_card_to_hand(data):
    super(data)
    var item: Control = hand.back()
    var row := Viewer.lookup(data[0])
    var tex := Viewer.picture(row)
    if tex:
        for child in item.get_children():
            if child is Control:
                child.hide()
        var art := Viewer.face(tex)
        item.add_child(art)
        art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    item.gui_input.connect(func(event):
        if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
            Viewer.inspect_card(self,row))
