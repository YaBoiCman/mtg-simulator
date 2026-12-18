extends VBoxContainer
const Pool = preload("res://deck_import/opponent_pool.gd")
signal changed
var pool := Pool.new()
var bracket := OptionButton.new()
var picks := []
var options := []
var player := {}
var status := Label.new()
var note := Label.new()
var search: Button
var shuffle: Button
var store: Button
var busy := false
var generation := 0
var mox_agent := OS.get_environment("SKY_GARDEN_MOXFIELD_USER_AGENT")

func setup(menu):
    pool.read()
    add_theme_constant_override("separation",9)
    menu.label(self,"Opponent decks",23,menu.GOLD)
    bracket.add_item("Practice  ·  Mirror my deck")
    for name in ["Exhibition","Core","Upgraded","Optimized","cEDH"]:
        bracket.add_item("My bracket  ·  %d   %s" % [bracket.item_count,name])
    bracket.custom_minimum_size.y = 36
    add_child(bracket)
    bracket.item_selected.connect(func(_index): reset(player))
    for name in ["Kael","Lysera","Thorn"]:
        menu.label(self,name,14,menu.MUTED)
        var pick := OptionButton.new()
        pick.fit_to_longest_item = false
        pick.clip_text = true
        add_child(pick)
        picks.append(pick)
        pick.item_selected.connect(func(_index): update())
    note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    note.add_theme_font_size_override("font_size",14)
    add_child(note)
    search = menu.button(self,"Find online & shuffle",discover,true)
    var buttons := HBoxContainer.new()
    add_child(buttons)
    shuffle = menu.button(buttons,"Shuffle saved",randomize_saved)
    store = menu.button(buttons,"Save deck",save_player)
    store.tooltip_text = "Save the reviewed deck to this bracket for use against another deck."
    status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    status.add_theme_font_size_override("font_size",14)
    status.modulate = menu.MUTED
    add_child(status)

func reset(deck: Dictionary):
    generation += 1
    player = deck
    status.text = "Choose your bracket to find opponents." if bracket.selected == 0 else "Archidekt online · Moxfield via saved exports" if mox_agent.is_empty() else "Archidekt and Moxfield online"
    randomize_saved()

func randomize_saved():
    options = pool.eligible(player,bracket.selected)
    var trio := Pool.choose(options)
    for i in picks.size():
        var pick: OptionButton = picks[i]
        pick.clear()
        pick.add_item("Your deck" if bracket.selected == 0 else "Choose a deck")
        for entry in options:
            var names := PackedStringArray()
            for row in entry.deck.commanders: names.append(row.name.get_slice(" // ",0))
            pick.add_item(" + ".join(names))
            pick.set_item_tooltip(pick.item_count-1," + ".join(names) + " · " + entry.provider + (" " + entry.id if entry.provider != Pool.LOCAL else ""))
        if trio: pick.select(options.find(trio[i])+1)
    update()

func decks() -> Array:
    var result := []
    var used := Pool.leaders(player)
    for pick in picks:
        if pick.selected <= 0: return []
        var entry = options[pick.selected-1]
        if entry.bracket != bracket.selected or not Pool.compatible(entry.deck,used): return []
        used.append_array(Pool.leaders(entry.deck))
        result.append(entry.deck)
    return result

func ready_to_deal() -> bool:
    return not player.is_empty() and (bracket.selected == 0 or (not busy and decks().size() == 3))

func update():
    var practice := bracket.selected == 0
    for pick in picks: pick.disabled = practice or busy or options.is_empty()
    search.disabled = busy or practice or player.is_empty()
    shuffle.disabled = busy or practice or options.size() < 3
    store.disabled = busy or practice or not Pool.valid(player)
    note.text = "Independent shuffled copies" if practice else "%d eligible  ·  %s" % [options.size(),"Ready" if decks() else "Need 3 distinct commanders"]
    changed.emit()

func save_player():
    if pool.add(player,bracket.selected):
        status.text = "Saved to bracket %d. Choose another deck to play against it." % bracket.selected if pool.save() else "Saved for this session only."

func request(url: String, provider: String) -> Dictionary:
    var http := HTTPRequest.new()
    http.timeout = 12
    http.max_redirects = 0
    http.body_size_limit = 12582912
    add_child(http)
    var agent := mox_agent if provider == Pool.MOX else "SkyGarden/0.1"
    var error := http.request(url, PackedStringArray(["Accept: application/json","User-Agent: " + agent]))
    var data := {}
    if error == OK:
        var response = await http.request_completed
        if response[0] == HTTPRequest.RESULT_SUCCESS and response[1] == 200:
            var parsed = JSON.parse_string(response[3].get_string_from_utf8())
            if parsed is Dictionary: data = parsed
    http.queue_free()
    return data

func discover():
    if busy or bracket.selected == 0 or player.is_empty(): return
    var token := generation
    var level := bracket.selected
    busy = true
    update()
    var messages := PackedStringArray()
    for provider in [Pool.ARCH,Pool.MOX]:
        if token != generation: break
        if provider == Pool.MOX and mox_agent.is_empty():
            messages.append("Moxfield via saved exports")
            continue
        status.text = "Searching %s…" % provider
        var payload := await request(Pool.search_url(provider,level),provider)
        if token != generation: break
        if payload.is_empty():
            messages.append(provider + " unavailable")
            continue
        var candidates := Pool.ids(payload,provider,level)
        var added := 0
        var used := Pool.leaders(player)
        for id in candidates.slice(0,7):
            if added >= 3 or token != generation: break
            await get_tree().create_timer(0.9).timeout
            if token != generation: break
            status.text = "%s  ·  Checking deck %d…" % [provider,added+1]
            var url: String = Pool.ARCH_API + id + "/" if provider == Pool.ARCH else Pool.MOX_API + id.uri_encode()
            var item := await request(url,provider)
            if token != generation: break
            if item.is_empty():
                messages.append(provider + " interrupted")
                break
            var deck := Pool.convert(item,provider,level)
            if deck and Pool.compatible(deck,used) and pool.add(deck,level,provider,id):
                used.append_array(Pool.leaders(deck))
                added += 1
        messages.append("%s %d" % [provider,added])
    busy = false
    if token == generation:
        if not pool.save(): messages.append("Session only")
        status.text = " · ".join(messages)
        randomize_saved()
    else:
        update()
