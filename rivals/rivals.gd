extends Control

const ART = preload("res://rivals/portraits.png")
const NAMES = ["Kael", "Lysera", "Thorn"]
signal selected_seat(seat: int)
var state
var life: Array:
    get: return state.life.slice(1)
var hovered := -1
var active := 0

func setup(manager):
    mouse_filter = MOUSE_FILTER_STOP
    mouse_default_cursor_shape = CURSOR_POINTING_HAND
    mouse_exited.connect(_hover.bind(-1))
    set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    manager.turn_changed.connect(_turn_changed)
    _turn_changed(manager.current_player, manager.turn_number)

func _turn_changed(player: int, _turn: int):
    active = player
    queue_redraw()

func portrait_rect(i: int) -> Rect2:
    var s := minf(size.x / 1152.0, size.y / 648.0)
    var x := size.x * 0.5 + (i - 1) * 209 * s
    return Rect2(Vector2(x - 60 * s, 54 * s), Vector2(120, 125) * s)

func _portrait_at(point: Vector2) -> int:
    for i in range(NAMES.size()):
        if portrait_rect(i).has_point(point):
            return i
    return -1

# Leave the rest of the full-screen overlay transparent to board input.
func _has_point(point: Vector2) -> bool:
    return _portrait_at(point) >= 0

func _hover(i: int):
    if hovered != i:
        hovered = i
        queue_redraw()

func _gui_input(event: InputEvent):
    if event is InputEventMouseMotion:
        _hover(_portrait_at(event.position))
    elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        var i := _portrait_at(event.position)
        if i >= 0:
            accept_event()
            selected_seat.emit(i + 1)

func _draw():
    if state == null:
        return
    var totals := life
    var w := ART.get_width() / 3.0
    var font := ThemeDB.fallback_font
    for i in range(NAMES.size()):
        var selected := active == i + 1
        var rect := portrait_rect(i)
        var s := rect.size.x / 120.0
        draw_set_transform(Vector2(rect.get_center().x, rect.position.y), 0, Vector2.ONE * s)
        var rim := Color("#ffce63") if selected else Color("#3f4761")
        if hovered == i and not selected:
            rim = Color("#8ad9d3")
        draw_rect(Rect2(-60,0,120,125), Color("#182037"))
        draw_texture_rect_region(ART, Rect2(-57,3,114,91),
            Rect2(i*w+1,ART.get_height()*0.08,w-2,w*0.798))
        draw_rect(Rect2(-59,1,118,123),rim,false,3 if selected else 1)
        draw_string(font,Vector2(-52,114),NAMES[i],HORIZONTAL_ALIGNMENT_LEFT,68,16,Color.WHITE)
        draw_string(font,Vector2(17,114),str(totals[i]),HORIZONTAL_ALIGNMENT_RIGHT,35,16,Color("#ffbda6"))
        draw_rect(Rect2(-53,118,106,3),Color("#50283c"))
        draw_rect(Rect2(-53,118,106*clampf(totals[i]/40.0,0,1),3),Color("#f27668"))
        if selected:
            draw_colored_polygon(PackedVector2Array([Vector2(-7,126),Vector2(7,126),Vector2(0,133)]),rim)
