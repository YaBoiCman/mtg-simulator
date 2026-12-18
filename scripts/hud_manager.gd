extends CanvasLayer

var rivals
var turn_manager

var phase_button: Button
var phase_label: Label
var turn_label: Label
var player_label: Label

var phase_indicators = []


func setup(manager):

    turn_manager = manager

    create_phase_button()
    create_turn_display()
    create_phase_tracker()
    
    rivals = preload("res://rivals/rivals.gd").new()
    add_child(rivals)
    rivals.setup(turn_manager)

    turn_manager.phase_changed.connect(update_phase)
    turn_manager.turn_changed.connect(update_turn)

    update_phase(turn_manager.get_phase_name())
    update_turn(0, 1)


func create_phase_button():

    phase_button = Button.new()

    add_child(phase_button)

    phase_button.set_anchors_preset(
        Control.PRESET_CENTER_RIGHT
    )

    phase_button.size = Vector2(170, 58)
    phase_button.position = Vector2(
        get_viewport().get_visible_rect().size.x - 190,
        get_viewport().get_visible_rect().size.y * 0.62
    )

    phase_button.add_theme_font_size_override(
        "font_size", 20
    )

    var normal = StyleBoxFlat.new()

    normal.bg_color = Color("#174c50")
    normal.border_color = Color("#dbb76c")

    normal.set_border_width_all(2)
    normal.set_corner_radius_all(10)

    normal.shadow_size = 5
    normal.shadow_color = Color(0, 0, 0, 0.4)

    var hover = normal.duplicate()
    hover.bg_color = Color("#287c7b")

    var pressed = normal.duplicate()
    pressed.bg_color = Color("#103638")

    phase_button.add_theme_stylebox_override(
        "normal", normal
    )

    phase_button.add_theme_stylebox_override(
        "hover", hover
    )

    phase_button.add_theme_stylebox_override(
        "pressed", pressed
    )

    phase_button.add_theme_color_override(
        "font_color", Color("#fff0cc")
    )

    phase_button.pressed.connect(on_phase_pressed)


func create_turn_display():

    var panel = Panel.new()

    panel.position = Vector2(15, 15)
    panel.size = Vector2(180, 95)

    var style = StyleBoxFlat.new()

    style.bg_color = Color("#152131e8")
    style.border_color = Color("#b89b62")

    style.set_border_width_all(2)
    style.set_corner_radius_all(8)

    panel.add_theme_stylebox_override("panel", style)

    add_child(panel)

    turn_label = Label.new()
    turn_label.position = Vector2(15, 8)
    turn_label.add_theme_font_size_override("font_size", 20)

    panel.add_child(turn_label)

    phase_label = Label.new()
    phase_label.position = Vector2(15, 36)

    phase_label.add_theme_color_override(
        "font_color", Color("#f5ce77")
    )

    panel.add_child(phase_label)

    player_label = Label.new()
    player_label.position = Vector2(15, 62)

    panel.add_child(player_label)


func create_phase_tracker():

    var container = HBoxContainer.new()

    add_child(container)

    container.set_anchors_preset(
        Control.PRESET_CENTER_TOP
    )

    container.position = Vector2(
        get_viewport().get_visible_rect().size.x / 2 - 210,
        15
    )

    container.add_theme_constant_override(
        "separation", 5
    )

    var names = [
        "Upkeep",
        "Main I",
        "Combat",
        "Main II",
        "End"
    ]

    for phase_name in names:

        var label = Label.new()

        label.text = phase_name
        label.custom_minimum_size = Vector2(80, 32)

        label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

        label.add_theme_font_size_override("font_size", 15)
        label.add_theme_constant_override("outline_size", 5)
        label.add_theme_color_override("font_outline_color", Color("#14202d"))

        container.add_child(label)

        phase_indicators.append(label)


func update_phase(phase_name):

    phase_label.text = phase_name

    phase_button.text = turn_manager.get_button_name() + "  →"

    for i in range(phase_indicators.size()):

        var label = phase_indicators[i]

        if i == turn_manager.current_phase:

            label.add_theme_color_override(
                "font_color", Color("#ffda72")
            )

        else:

            label.add_theme_color_override(
                "font_color", Color("#cccccc")
            )


func update_turn(player, turn):

    turn_label.text = "Round " + str(turn)

    if player == 0:
        player_label.text = "Your Turn"

    else:
        player_label.text = rivals.NAMES[player-1] + "’s turn"


func on_phase_pressed():

    turn_manager.advance_phase()
