extends Node3D

signal request_menu(id: int)
var state
const Card3D = preload("res://scripts/card_3d.gd")
var cards: Array[Node3D] = []

func play_card(card_name: String, card_color: Color):

    var card = Card3D.new()

    add_child(card)

    card.setup(card_name, card_color)

    card.position = Vector3(0, 0.35, 0.9)
    card.rotation_degrees.x = 45

    card.action_requested.connect(handle_action)

    cards.append(card)

    arrange_battlefield()


func arrange_battlefield():

    var per_row = 7
    var rows := ceili(cards.size() / 7.0)
    var factor := minf(1.0, 4.0 / maxf(rows,1.0))

    for i in range(cards.size()):

        var card = cards[i]

        var row = floori(float(i) / per_row)
        var column = i % per_row

        var row_count = mini(
            per_row,
            cards.size() - row * per_row
        )

        var center = (row_count - 1) / 2.0

        var x = (column - center) * 0.27
        var z = 0.40 - row * 0.27 * factor
        card.scale = Vector3.ONE * factor

        var target = Vector3(x, 0.008, z)

        if card.has_meta("movement"):
            var previous = card.get_meta("movement")

            if previous.is_valid():
                previous.kill()

        var tween = card.create_tween()

        card.set_meta("movement", tween)

        tween.set_parallel(true)
        tween.set_trans(Tween.TRANS_CUBIC)
        tween.set_ease(Tween.EASE_OUT)

        tween.tween_property(
            card,
            "position",
            target,
            0.4
        )

        tween.tween_property(
            card,
            "rotation_degrees",
            Vector3.ZERO,
            0.4
        )


func handle_action(card, _action):
    if cards.has(card):
        request_menu.emit(card.get_meta("id"))

func remove_id(id):
    for card in cards:
        if card.get_meta("id") == id:
            cards.erase(card)
            card.queue_free()
            arrange_battlefield()
            return
