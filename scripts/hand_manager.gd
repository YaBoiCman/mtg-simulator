extends CanvasLayer
signal request_menu(id: int)
var state
var game_started = false

var hand: Array[Control] = []

const CARD_WIDTH = 130
const CARD_HEIGHT = 180
const CARD_SPACING = 100

var keep_button: Button
var mulligan_button: Button
var draw_button: Button


func _ready():
    create_buttons()
    deal_hand()
    get_viewport().size_changed.connect(arrange_hand)


func deal_hand():
    state.deal()

func draw_card():
    state.draw()

func add_card_to_hand(data):

    var card = Panel.new()
    card.set_meta("card_name", data[0])
    card.set_meta("card_color", Color(data[1]))
    card.size = Vector2(CARD_WIDTH, CARD_HEIGHT)
    card.pivot_offset = card.size / 2.0

    var style = StyleBoxFlat.new()

    style.bg_color = Color(data[1])
    style.border_color = Color("#e6c477")
    style.set_border_width_all(3)
    style.set_corner_radius_all(9)

    style.shadow_color = Color(0, 0, 0, 0.5)
    style.shadow_size = 8

    card.add_theme_stylebox_override("panel", style)

    add_child(card)

    # Card name
    var title = Label.new()

    title.text = data[0]
    title.position = Vector2(5, 10)
    title.size = Vector2(120, 25)

    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 13)
    title.mouse_filter = Control.MOUSE_FILTER_IGNORE

    card.add_child(title)

    # Placeholder artwork area
    var artwork = ColorRect.new()

    artwork.position = Vector2(10, 38)
    artwork.size = Vector2(110, 78)
    artwork.color = Color(data[1]).lightened(0.3)
    artwork.mouse_filter = Control.MOUSE_FILTER_IGNORE

    card.add_child(artwork)

    # Card description
    var description = Label.new()

    description.text = "Sample ability"
    description.position = Vector2(8, 125)
    description.size = Vector2(114, 35)

    description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    description.add_theme_font_size_override("font_size", 12)
    description.mouse_filter = Control.MOUSE_FILTER_IGNORE

    card.add_child(description)

    # Hover detection
    card.mouse_entered.connect(hover_card.bind(card))
    card.mouse_exited.connect(unhover_card.bind(card))
    card.gui_input.connect(card_input.bind(card))

    # Starting position for draw animation
    card.position = Vector2(
        get_viewport().get_visible_rect().size.x,
        350
    )

    hand.append(card)
    arrange_hand()


func arrange_hand():
    var screen = get_viewport().get_visible_rect().size
    var count = hand.size()

    if count == 0:
        return

    var spacing = minf(
        CARD_SPACING,
        (screen.x - 488.0) / maxf(count - 1, 1)
    )

    spacing = maxf(spacing, 1.0)

    var center = (count - 1) / 2.0

    for i in range(count):
        var card = hand[i]
        var card_offset = i - center

        var x = screen.x / 2.0
        x += card_offset * spacing
        x -= CARD_WIDTH / 2.0

        var y = screen.y - CARD_HEIGHT + 25
        var bend = card_offset * minf(1.0, 3.5 / maxf(center, 1.0))
        y += bend * bend * 3.0

        var angle = bend * 4.0

        card.set_meta("base_position", Vector2(x, y))
        card.set_meta("base_angle", angle)

        card.z_index = i

        animate_card(
            card,
            Vector2(x, y),
            angle,
            Vector2.ONE
        )


func animate_card(card, target, angle, target_scale):

    if card.has_meta("tween"):
        var previous = card.get_meta("tween")

        if previous != null and previous.is_valid():
            previous.kill()
    var tween = card.create_tween()
    card.set_meta("tween", tween)

    tween.set_parallel(true)
    tween.set_trans(Tween.TRANS_QUAD)
    tween.set_ease(Tween.EASE_OUT)

    tween.tween_property(
        card, "position", target, 0.18
    )

    tween.tween_property(
        card, "rotation_degrees", angle, 0.18
    )

    tween.tween_property(
card, "scale", target_scale, 0.18
)


func hover_card(card):
    var base = card.get_meta("base_position")

    card.z_index = 100

    animate_card(
        card,
        base - Vector2(0, 85),
        0.0,
        Vector2(1.4, 1.4)
    )


func unhover_card(card):
    if not hand.has(card):
        return

    card.z_index = hand.find(card)

    animate_card(
        card,
        card.get_meta("base_position"),
        card.get_meta("base_angle"),
        Vector2.ONE
    )


func create_buttons():
    var container = VBoxContainer.new()

    add_child(container)

    container.set_anchors_preset(
        Control.PRESET_CENTER_RIGHT
    )

    container.position = Vector2(
        get_viewport().get_visible_rect().size.x - 155,
        get_viewport().get_visible_rect().size.y / 2 - 50
    )

    container.add_theme_constant_override("separation", 10)

    keep_button = Button.new()
    keep_button.text = "Keep Hand"
    keep_button.custom_minimum_size = Vector2(130, 45)
    keep_button.pressed.connect(keep_hand)

    container.add_child(keep_button)

    mulligan_button = Button.new()
    mulligan_button.text = "Mulligan"
    mulligan_button.custom_minimum_size = Vector2(130, 45)
    mulligan_button.pressed.connect(mulligan)

    container.add_child(mulligan_button)

    draw_button = Button.new()
    draw_button.text = "Draw Card"
    draw_button.custom_minimum_size = Vector2(130, 45)
    draw_button.pressed.connect(draw_card)

    draw_button.hide()

    container.add_child(draw_button)


func keep_hand():
    game_started = true
    keep_button.hide()
    mulligan_button.hide()
    draw_button.hide()

func mulligan():
    if game_started:
        return
    for card in hand:
        card.queue_free()

    hand.clear()
    deal_hand()

func card_input(event, card):
    if not hand.has(card) or not event is InputEventMouseButton or not event.pressed:
        return
    var id = card.get_meta("id")
    if event.button_index == MOUSE_BUTTON_RIGHT:
        preload("res://card_view/view.gd").inspect_card(self,state.records[id])
    elif game_started and event.button_index == MOUSE_BUTTON_LEFT:
        if event.shift_pressed:
            request_menu.emit(id)
        else:
            state.move(id,"battlefield")
