extends CanvasLayer
const Viewer = preload("res://card_view/view.gd")
const DEST := {"battlefield":"Play to battlefield","hand":"Return to hand","graveyard":"Move to graveyard","exile":"Exile","command":"Return to command zone","library":"Put on top of library"}
var state
var rivals
var buttons := {}
var life_label: Label
var dialog: ColorRect
var list: VBoxContainer

func frame(accent: Color, bg: Color) -> StyleBoxFlat:
    var box := StyleBoxFlat.new()
    box.bg_color = bg
    box.set_border_width_all(1)
    box.border_color = accent
    box.set_corner_radius_all(7)
    box.set_content_margin_all(6)
    return box

func button(parent: Control, caption: String, callback: Callable, primary := false) -> Button:
    var b := Button.new()
    b.text = caption
    b.custom_minimum_size.y = 35
    b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    b.add_theme_font_size_override("font_size",15)
    b.add_theme_color_override("font_color", Color("#fbe8bf") if primary else Color("#deecee"))
    b.add_theme_stylebox_override("normal",frame(Color("#c8a565") if primary else Color("#46616c"),Color("#154953") if primary else Color("#152434f7")))
    b.add_theme_stylebox_override("hover",frame(Color("#efc678"),Color("#206271")))
    parent.add_child(b)
    b.pressed.connect(callback)
    return b

func label(parent: Control, caption: String) -> Label:
    var l := Label.new()
    l.text = caption
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    l.add_theme_color_override("font_color",Color("#ffe2aa"))
    l.add_theme_color_override("font_outline_color",Color("#0d1827"))
    l.add_theme_constant_override("outline_size",5)
    l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    parent.add_child(l)
    return l

func setup(model, portraits):
    layer = 3
    state = model
    rivals = portraits
    var left := VBoxContainer.new()
    add_child(left)
    left.position = Vector2(15,121)
    left.custom_minimum_size.x = 171
    left.add_theme_constant_override("separation",6)
    buttons.command = button(left,"",browse.bind("command"),true)
    buttons.command.custom_minimum_size.y = 61
    for zone in ["hand","graveyard","exile"]:
        buttons[zone] = button(left,"",browse.bind(zone))
    var bottom := VBoxContainer.new()
    add_child(bottom)
    bottom.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    bottom.offset_left = 15
    bottom.offset_right = 171
    bottom.offset_top = -89
    bottom.offset_bottom = -15
    var bar := HBoxContainer.new()
    bottom.add_child(bar)
    button(bar,"−",state.adjust.bind(0,-1))
    life_label = label(bar,"40")
    button(bar,"+",state.adjust.bind(0,1))
    button(bottom,"Life totals",life_dialog)
    var right := VBoxContainer.new()
    add_child(right)
    right.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
    right.offset_left = -172
    right.offset_right = -20
    right.offset_top = -48
    right.offset_bottom = -5
    buttons.library = button(right,"",state.draw,true)
    state.life_changed.connect(_life)

func _life(seat: int,value: int):
    if seat == 0:
        life_label.text = str(value)
    else:
        rivals.set_life(seat,value)

func refresh():
    var z = state.zones
    buttons.library.text = "Draw   ·   %d" % z.library.size()
    buttons.library.disabled = z.library.is_empty()
    buttons.command.text = "Command zone   ·   %d" % z.command.size()
    if not z.command.is_empty():
        buttons.command.text += "\n" + state.records[z.command.front()].name.get_slice(",",0).left(16)
    for zone in ["hand","graveyard","exile"]:
        buttons[zone].text = "%s   ·   %d" % [zone.capitalize(),z[zone].size()]

func close_panel():
    if is_instance_valid(dialog):
        dialog.hide()
        dialog.queue_free()
    dialog = null

func open_panel(title: String):
    close_panel()
    dialog = ColorRect.new()
    dialog.color = Color("#071726ba")
    add_child(dialog)
    dialog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var panel := PanelContainer.new()
    dialog.add_child(panel)
    panel.set_anchors_preset(Control.PRESET_CENTER)
    panel.offset_left = -238
    panel.offset_right = 238
    panel.offset_top = -220
    panel.offset_bottom = 220
    panel.mouse_filter = Control.MOUSE_FILTER_STOP
    panel.add_theme_stylebox_override("panel",frame(Color("#d2ae70"),Color("#0e1e30")))
    var column := VBoxContainer.new()
    panel.add_child(column)
    var heading := label(column,title)
    heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    heading.custom_minimum_size.y = 46
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    column.add_child(scroll)
    list = VBoxContainer.new()
    list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(list)
    button(column,"Close",close_panel)
    dialog.gui_input.connect(func(event):
        if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
            close_panel())

func browse(zone: String):
    var ids: Array = state.zones[zone].duplicate()
    if zone == "command" and ids.size() == 1:
        actions(ids[0])
        return
    open_panel("%s   ·   %d" % [zone.capitalize(),ids.size()])
    if ids.is_empty():
        label(list,"No cards here")
    ids.reverse()
    for id in ids:
        var row = state.records[id]
        var b := button(list, "%s   ·   #%d" % [row.name.get_slice(" // ",0),id+1], actions.bind(id,zone))
        b.clip_text = true
        b.tooltip_text = row.name

func actions(id: int, previous := ""):
    var row = state.records[id]
    var zone = state.location[id]
    open_panel("%s   ·   #%d\n%s" % [row.name.get_slice(" // ",0), id+1, zone.capitalize()])
    button(list,"Inspect",inspect.bind(id))
    if zone == "battlefield":
        button(list,"Tap / Untap",tap.bind(id))
    for dest in DEST:
        if dest == zone or (dest == "command" and not row.commander):
            continue
        var caption: String = DEST[dest]
        if zone == "hand" and dest == "graveyard":
            caption = "Discard"
        button(list,caption,send.bind(id,dest),dest=="battlefield")
    if previous != "":
        button(list,"Back to list",browse.bind(previous))

func inspect(id: int):
    close_panel()
    Viewer.inspect_card(self,state.records[id])

func tap(id: int):
    close_panel()
    for c in get_parent().board.cards:
        if c.get_meta("id") == id:
            c.toggle_tap()
            return

func send(id: int, dest: String):
    close_panel()
    state.move(id,dest)

func life_dialog():
    open_panel("Life totals")
    for i in range(4):
        var row := HBoxContainer.new()
        list.add_child(row)
        var who: String = "You" if i == 0 else rivals.NAMES[i-1]
        button(row,"−5",change.bind(i,-5))
        button(row,"−1",change.bind(i,-1))
        var l := label(row,"%s   %d" % [who,state.life[i]])
        l.custom_minimum_size.x = 125
        button(row,"+1",change.bind(i,1))
        button(row,"+5",change.bind(i,5))

func change(i: int, delta: int):
    state.adjust(i,delta)
    life_dialog()
