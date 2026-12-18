extends Control

const ART = preload("res://rivals/portraits.png")
const NAMES = ["Kael", "Lysera", "Thorn"]
var life := [40, 40, 40]
var active := 0

func setup(manager):
    mouse_filter = MOUSE_FILTER_IGNORE
    set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    manager.turn_changed.connect(_turn_changed)
    _turn_changed(manager.current_player, manager.turn_number)

func _turn_changed(player: int, _turn: int):
    active = player
    queue_redraw()

func set_life(player: int, amount: int):
    if player >= 1 and player <= 3:
        life[player - 1] = amount
        queue_redraw()

func _draw():
    var w := ART.get_width() / 3.0
    var s := minf(size.x / 1152.0, size.y / 648.0)
    var font := ThemeDB.fallback_font
    for i in range(3):
        var selected := active == i + 1
        var x := size.x * 0.5 + (i - 1) * 209 * s
        draw_set_transform(Vector2(x, 54 * s), 0, Vector2.ONE * s)
        var rim := Color("#ffce63") if selected else Color("#3f4761")
        draw_rect(Rect2(-60,0,120,125), Color("#182037"))
        draw_texture_rect_region(ART, Rect2(-57,3,114,91),
            Rect2(i*w+1,ART.get_height()*0.08,w-2,w*0.798))
        draw_rect(Rect2(-59,1,118,123),rim,false,3 if selected else 1)
        draw_string(font,Vector2(-52,114),NAMES[i],HORIZONTAL_ALIGNMENT_LEFT,68,16,Color.WHITE)
        draw_string(font,Vector2(17,114),str(life[i]),HORIZONTAL_ALIGNMENT_RIGHT,35,16,Color("#ffbda6"))
        draw_rect(Rect2(-53,118,106,3),Color("#50283c"))
        draw_rect(Rect2(-53,118,106*clampf(life[i]/40.0,0,1),3),Color("#f27668"))
        if selected:
            draw_colored_polygon(PackedVector2Array([Vector2(-7,126),Vector2(7,126),Vector2(0,133)]),rim)
