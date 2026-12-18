extends Node

func _ready():
    var backdrop := CanvasLayer.new()
    backdrop.layer = -10
    add_child(backdrop)
    var art := TextureRect.new()
    art.texture = preload("res://sky_garden/valley.png")
    art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    art.mouse_filter = Control.MOUSE_FILTER_IGNORE
    backdrop.add_child(art)
    art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    for item in get_parent().get_children():
        if item is WorldEnvironment and item.environment:
            var env: Environment = item.environment.duplicate()
            env.background_mode = Environment.BG_CANVAS
            env.background_canvas_max_layer = -10
            env.fog_enabled = false
            env.glow_enabled = false
            env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
            item.environment = env
        elif item is MeshInstance3D and item.mesh is BoxMesh:
            var dims: Vector3 = item.mesh.size
            if item.name == &"PlayingSurface":
                var felt := ShaderMaterial.new()
                felt.shader = preload("res://sky_garden/slate.gdshader")
                item.material_override = felt
            elif item.name == &"Floor" or dims.is_equal_approx(Vector3(0.12, 0.65, 0.12)):
                item.hide()
            elif item.name in [&"TableBody", &"GoldTrim"] or is_equal_approx(dims.y, 0.07):
                var trim := StandardMaterial3D.new()
                trim.roughness = 0.78
                trim.albedo_color = Color("#d4a966") if item.name == &"GoldTrim" else Color("#24344c")
                item.material_override = trim
