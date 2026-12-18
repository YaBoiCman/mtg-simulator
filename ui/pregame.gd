extends Control

const Parser = preload("res://deck_import/deck_parser.gd")
const Viewer = preload("res://card_view/view.gd")
const GOLD = Color("#ffda91")
const MUTED = Color("#b2cbd4")
var save_path := "user://last_deck.json"
var editor := TextEdit.new()
var commander := LineEdit.new()
var preview := Label.new()
var feedback := Label.new()
var begin: Button
var rules := CheckBox.new()
var picker := FileDialog.new()
var selected := {}
var game
var rivals := preload("res://ui/opponents.gd").new()
var last_button: Button
var fetch: Button
var fetching := false
var cached_rules := {}
var cache_path := "user://deck_rules.json"

func box(color: Color, border: Color, margin: int) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.border_color = border
    style.set_border_width_all(1)
    style.set_corner_radius_all(10)
    style.set_content_margin_all(margin)
    return style

func label(parent: Control, title: String, size: int, color := Color.WHITE) -> Label:
    var l := Label.new()
    l.text = title
    l.add_theme_font_size_override("font_size", size)
    l.add_theme_color_override("font_color", color)
    parent.add_child(l)
    return l

func button(parent: Control, title: String, action: Callable, primary := false) -> Button:
    var b := Button.new()
    b.text = title
    b.custom_minimum_size.y = 40
    b.size_flags_horizontal = SIZE_EXPAND_FILL
    b.add_theme_stylebox_override("normal", box(Color("#116360") if primary else Color("#19374c"), GOLD if primary else Color("#426175"), 7))
    b.add_theme_stylebox_override("hover", box(Color("#236366"), GOLD, 7))
    b.add_theme_color_override("font_color", GOLD if primary else Color.WHITE)
    b.pressed.connect(action)
    parent.add_child(b)
    return b

func column(parent: Control, width: int) -> VBoxContainer:
    var panel := PanelContainer.new()
    panel.add_theme_stylebox_override("panel",box(Color("#0d2034f7"),Color("#b89b62"),22))
    panel.custom_minimum_size.x = width
    parent.add_child(panel)
    var content := VBoxContainer.new()
    content.add_theme_constant_override("separation",10)
    panel.add_child(content)
    return content

func _ready():
    var art := TextureRect.new()
    art.texture = preload("res://sky_garden/valley.png")
    art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    add_child(art)
    art.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    var scroll := ScrollContainer.new()
    add_child(scroll)
    scroll.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    var center := CenterContainer.new()
    center.size_flags_horizontal = SIZE_EXPAND_FILL
    center.size_flags_vertical = SIZE_EXPAND_FILL
    scroll.add_child(center)
    var columns := HBoxContainer.new()
    columns.add_theme_constant_override("separation",16)
    center.add_child(columns)
    var left := column(columns,446)
    label(left,"Import a deck",25,GOLD)
    label(left,"Paste an Archidekt or Moxfield export.",16,MUTED)
    editor.placeholder_text = "1x Your commander [Commander]\n1 Sol Ring\n…"
    editor.custom_minimum_size.y = 180
    editor.size_flags_vertical = SIZE_EXPAND_FILL
    editor.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
    editor.add_theme_stylebox_override("normal",box(Color("#081827"),Color("#355269"),10))
    left.add_child(editor)
    label(left,"Commander if unmarked  ·  Separate partners with ;",15,MUTED)
    commander.placeholder_text = "Exact card name from the list"
    commander.custom_minimum_size.y = 36
    left.add_child(commander)
    var actions := HBoxContainer.new()
    left.add_child(actions)
    button(actions,"Open TXT or CSV",func(): picker.popup_centered_ratio(0.8))
    button(actions,"Review deck",review,true)
    picker.access = FileDialog.ACCESS_FILESYSTEM
    picker.file_mode = FileDialog.FILE_MODE_OPEN_FILE
    picker.filters = PackedStringArray(["*.txt,*.csv,*.dek,*.dec ; Deck exports","* ; All files"])
    picker.use_native_dialog = true
    picker.file_selected.connect(open_file)
    add_child(picker)
    var right := column(columns,330)
    label(right,"SKY GARDEN",15,GOLD)
    label(right,"New playtest",30)
    var choices := HBoxContainer.new()
    right.add_child(choices)
    button(choices,"Project deck",project_deck)
    last_button = button(choices,"Last import",restore)
    last_button.disabled = not FileAccess.file_exists(save_path)
    right.add_child(HSeparator.new())
    preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    preview.custom_minimum_size.y = 98
    preview.add_theme_font_size_override("font_size",18)
    right.add_child(preview)
    feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    feedback.custom_minimum_size.y = 58
    feedback.size_flags_vertical = SIZE_EXPAND_FILL
    right.add_child(feedback)
    fetch = button(right,"Load missing rules from Scryfall",load_rules)
    fetch.tooltip_text = "Send missing card names to Scryfall and save gameplay data locally."
    if FileAccess.file_exists(cache_path):
        var cached = JSON.parse_string(FileAccess.get_file_as_string(cache_path))
        if cached is Dictionary:
            cached_rules = cached
            Viewer._data.merge(cached)
    column(columns,294).add_child(rivals)
    rivals.setup(self)
    rivals.changed.connect(refresh_deal)
    rules.text = "Rules-assisted mana"
    rules.button_pressed = true
    rules.tooltip_text = "Double-click basic lands for mana. Pay printed costs manually. Switch modes at the table."
    right.add_child(rules)
    begin = button(right,"Deal opening hands  →",launch,true)
    editor.text_changed.connect(invalidate)
    commander.text_changed.connect(func(_value): invalidate())
    project_deck()

func invalidate(message := "Review the edited list before dealing."):
    selected = {}
    rivals.reset(selected)
    begin.disabled = true
    fetch.disabled = true
    preview.text = "No deck selected"
    feedback.modulate = Color("#ffbd96")
    feedback.text = message

func project_deck():
    editor.text = ""
    commander.text = ""
    var deck = JSON.parse_string(FileAccess.get_file_as_string("res://deck_import/active.json"))
    if deck is Dictionary and deck.has("library") and deck.has("commanders"):
        select_deck(deck)
    else:
        invalidate("Project deck unavailable. Import a list.")

func open_file(path: String):
    var file := FileAccess.open(path,FileAccess.READ)
    if not file or file.get_length() > 1048576:
        invalidate("Choose a readable deck file up to 1 MB.")
        return
    editor.text = file.get_as_text()
    commander.text = ""
    review()

func review():
    var deck := Parser.parse(editor.text, commander.text)
    if deck.has("error"):
        invalidate(deck.error)
    else:
        select_deck(deck)

func select_deck(deck: Dictionary):
    selected = deck
    rivals.reset(deck)

func refresh_deal():
    begin.disabled = not rivals.ready_to_deal()
    if selected.is_empty(): return
    var deck := selected
    var names := PackedStringArray()
    var total := 0
    var excluded := 0
    var covered := 0
    for row in deck.commanders:
        names.append(row.name.get_slice(" // ",0))
    for row in deck.commanders + deck.library:
        total += int(row.quantity)
        if not Viewer.fields(row).is_empty():
            covered += int(row.quantity)
    for row in deck.get("excluded", []):
        excluded += int(row.quantity)
    var own_count := total
    for opponent in rivals.decks():
        for row in opponent.commanders + opponent.library:
            total += int(row.quantity)
            if not Viewer.fields(row).is_empty(): covered += int(row.quantity)
    fetch.disabled = fetching or covered == total
    preview.text = "%s\n\n%d cards   ·   %d excluded" % [" + ".join(names),own_count,excluded]
    feedback.modulate = MUTED if own_count == 100 else GOLD
    feedback.text = ("Expected 100 cards.\n" if own_count != 100 else "") + "Local card data for %d of %d cards." % [covered,total]

func restore():
    var saved = JSON.parse_string(FileAccess.get_file_as_string(save_path))
    if not saved is Dictionary or not saved.get("source") is String:
        invalidate("Could not read the last import.")
        return
    editor.text = saved.source
    commander.text = saved.get("commander","")
    review()

func launch():
    if not rivals.ready_to_deal() or game != null: return
    if not editor.text.is_empty():
        var file := FileAccess.open(save_path,FileAccess.WRITE)
        if file:
            file.store_string(JSON.stringify({"source":editor.text,"commander":commander.text}))
            file.close()
    game = preload("res://main.tscn").instantiate()
    game.start_assisted = rules.button_pressed
    game.selected_deck = selected
    game.opponent_decks = rivals.decks()
    hide()
    get_parent().add_child(game)
    if get_tree().current_scene == self:
        get_tree().current_scene = game
    queue_free()

# Match names instead of response order. A player can change decks during a request.
func apply_cards(cards: Array, requested: Dictionary) -> Dictionary:
    var added := {}
    for card in cards:
        var faces: Array = card.get("card_faces", [card])
        if faces.is_empty(): continue
        for title in [card.name, faces[0].name]:
            var key: String = title.to_lower().replace("’","'")
            if not requested.has(key): continue
            var entries := []
            for item in faces:
                var data := {}
                for field in ["name","mana_cost","type_line","oracle_text","power","toughness","loyalty","defense"]:
                    if item.has(field): data[field] = item[field]
                entries.append(data)
            added[requested[key]] = entries
    return added

func load_rules():
    if fetching or selected.is_empty(): return
    var deck := selected
    var missing := {}
    var rows: Array = deck.commanders + deck.library
    for opponent in rivals.decks(): rows += opponent.commanders + opponent.library
    for row in rows:
        if Viewer.fields(row).is_empty():
            missing[row.name.to_lower().replace("’","'")] = row.name
    if missing.is_empty(): return
    fetching = true
    fetch.disabled = true
    fetch.text = "Loading card data…"
    var http := HTTPRequest.new()
    http.timeout = 20
    http.body_size_limit = 8388608
    add_child(http)
    var headers := PackedStringArray(["User-Agent: SkyGarden/0.1 (local deck viewer)", "Accept: application/json", "Content-Type: application/json"])
    var added := {}
    for offset in range(0,missing.size(),75):
        if offset: await get_tree().create_timer(0.25).timeout
        var ids := []
        for name in missing.values().slice(offset,offset+75):
            ids.append({"name":name.get_slice(" // ",0)})
        var err := http.request("https://api.scryfall.com/cards/collection", headers, HTTPClient.METHOD_POST, JSON.stringify({"identifiers":ids}))
        if err != OK: break
        var response = await http.request_completed
        if response[0] != HTTPRequest.RESULT_SUCCESS or response[1] != 200: break
        var payload = JSON.parse_string(response[3].get_string_from_utf8())
        if not payload is Dictionary or not payload.get("data") is Array: break
        added.merge(apply_cards(payload.data, missing))
    http.queue_free()
    Viewer._data.merge(added)
    if not added.is_empty():
        cached_rules.merge(added)
        var file := FileAccess.open(cache_path, FileAccess.WRITE)
        if file: file.store_string(JSON.stringify(cached_rules))
    fetching = false
    fetch.text = "Load missing rules from Scryfall"
    if not selected.is_empty():
        refresh_deal()
        if deck == selected and added.size() < missing.size():
            feedback.text += "\nSome rules unavailable. You can still play."
