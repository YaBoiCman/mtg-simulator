extends "res://scripts/hand_manager.gd"

var pile: Array = []
var commander_names: Array[String] = []

func deal_hand():
    var path := "res://deck_import/active.json"
    var data = JSON.parse_string(FileAccess.get_file_as_string(path))
    if not data is Dictionary or not data.has("library"):
        push_error("Missing or invalid deck_import/active.json")
        return
    pile.clear()
    commander_names.clear()
    for row in data.commanders:
        commander_names.append(row.name)
    for row in data.library:
        for i in range(int(row.quantity)):
            pile.append(row)
    pile.shuffle()
    print("Commander: ", ", ".join(commander_names), " | Library: ", pile.size())
    for i in range(mini(7, pile.size())):
        draw_card()

func draw_card():
    if pile.is_empty():
        return
    var row: Dictionary = pile.pop_back()
    var palette := {"Land":"#245c66", "Draw":"#34458a", "Removal":"#783949", "Ramp":"#287150", "Tutor":"#70488c"}
    var category: String = "Card"
    if not row.categories.is_empty():
        category = row.categories[0].get_slice("{", 0)
    add_card_to_hand([row.name, palette.get(category,"#414363")])
    var card := hand.back() as Control
    card.set_meta("printing", row)
    card.tooltip_text = row.name
    for child in card.get_children():
        if child is Label:
            if child.text == "Sample ability":
                child.text = category
            else:
                child.text = row.name.get_slice(" // ",0)
                child.clip_text = true
                child.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    draw_button.text = "Draw (%d)" % pile.size()
    draw_button.disabled = pile.is_empty()
