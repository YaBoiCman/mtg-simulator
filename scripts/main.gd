extends Node3D

var state = preload("res://scripts/match_state.gd").new()
var board = preload("res://card_view/board.gd").new()
var hand = preload("res://card_view/hand.gd").new()
var turns = preload("res://scripts/turn_manager.gd").new()
var hud = preload("res://scripts/hud_manager.gd").new()
var rail = preload("res://ui/zones.gd").new()

func _ready():
    create_table()
    create_camera()
    create_lighting()
    add_child(preload("res://sky_garden/garden.gd").new())
    var deck = JSON.parse_string(FileAccess.get_file_as_string("res://deck_import/active.json"))
    if not deck is Dictionary or not state.load_deck(deck):
        push_error("Check deck_import/active.json")
        return
    board.state = state
    hand.state = state
    state.moved.connect(_on_move)
    add_child(board)
    add_child(turns)
    add_child(hud)
    hud.setup(turns)
    hud.hide()
    add_child(rail)
    rail.setup(state,hud.rivals)
    rail.hide()
    add_child(hand)
    hand.keep_button.pressed.connect(_start)
    hand.request_menu.connect(rail.actions)
    board.request_menu.connect(rail.actions)

func _start():
    state.started = true
    hud.show()
    rail.show()
    rail.refresh()

func _on_move(id: int, src: String, dest: String):
    if src == "hand":
        hand.remove_id(id)
    if src == "battlefield":
        board.remove_id(id)
    if dest == "hand":
        hand.show_id(id)
    if dest == "battlefield":
        board.show_id(id)
    rail.refresh()


func create_box(
    object_name: String,
    dimensions: Vector3,
    location: Vector3,
    color: Color,
    roughness: float = 0.6,
    metallic: float = 0.0
):
    var object = MeshInstance3D.new()
    var mesh = BoxMesh.new()
    var material = StandardMaterial3D.new()

    object.name = object_name
    mesh.size = dimensions

    material.albedo_color = color
    material.roughness = roughness
    material.metallic = metallic

    object.mesh = mesh
    object.material_override = material
    object.position = location

    add_child(object)

    return object


func create_table():

    var walnut = Color("#513477")
    var dark_wood = Color("#271c46")
    var felt = Color("#155568")
    var gold = Color("#f5c451")

    # Main wooden foundation
    create_box(
        "TableBody",
        Vector3(2.6, 0.12, 1.8),
        Vector3(0, -0.09, 0),
        dark_wood
    )

    # Gold decorative border
    create_box(
        "GoldTrim",
        Vector3(2.38, 0.025, 1.58),
        Vector3(0, -0.0175, 0),
        gold, 0.25, 0.75
    )

    # Felt playing surface
    create_box(
        "PlayingSurface",
        Vector3(2.36, 0.03, 1.56),
        Vector3(0, -0.015, 0),
        felt, 0.95
    )

    # Front and back wooden rails
    for z in [-0.845, 0.845]:
        create_box(
            "WoodenRail",
            Vector3(2.6, 0.07, 0.11),
            Vector3(0, 0.005, z),
            walnut, 0.35
        )

    # Left and right wooden rails
    for x in [-1.245, 1.245]:
        create_box(
            "SideRail",
            Vector3(0.11, 0.07, 1.58),
            Vector3(x, 0.005, 0),
            walnut, 0.35
        )

    # Table legs
    for x in [-1.15, 1.15]:
        for z in [-0.75, 0.75]:
            create_box(
                "TableLeg",
                Vector3(0.12, 0.65, 0.12),
                Vector3(x, -0.475, z),
                dark_wood
            )

    ## Floor
    #create_box(
    #   "Floor",
    #   Vector3(20, 0.1, 20),
    #   Vector3(0, -0.85, 0),
    #   Color("#30241e"), 0.8
    #)


func create_camera():
    var camera = Camera3D.new()
    camera.name = "PlayerCamera"

    add_child(camera)

    camera.position = Vector3(0, 1.2, 1.7)

    camera.look_at(
        Vector3(0, 0, 0.12),
        Vector3.UP
    )

    camera.fov = 60
    camera.near = 0.01
    camera.far = 500.0
    camera.current = true


func create_lighting():

    # Main sunlight
    var sun = DirectionalLight3D.new()
    sun.name = "Sun"

    sun.rotation_degrees = Vector3(-48, -35, 0)
    sun.light_energy = 1.2
    sun.light_color = Color("#fff2d6")
    sun.shadow_enabled = true

    add_child(sun)

    # Fantasy sky
    var sky_material = ProceduralSkyMaterial.new()

    sky_material.sky_top_color = Color("#4361df")
    sky_material.sky_horizon_color = Color("#90dcff")

    sky_material.ground_bottom_color = Color("#6751ac")
    sky_material.ground_horizon_color = Color("#e4bcff")

    sky_material.sun_angle_max = 15.0

    var sky = Sky.new()
    sky.sky_material = sky_material

    # World environment
    var world = WorldEnvironment.new()
    var environment = Environment.new()

    environment.background_mode = Environment.BG_SKY
    environment.sky = sky

    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color("#d8dcff")
    environment.ambient_light_energy = 0.55

    # Cinematic lighting
    environment.tonemap_mode = Environment.TONE_MAPPER_ACES

    # Magical glow
    environment.glow_enabled = true
    environment.glow_intensity = 0.8
    environment.glow_bloom = 0.08

    # Ambient shadows
    environment.ssao_enabled = true

    # Atmospheric fog
    environment.fog_enabled = true
    environment.fog_light_color = Color("#b5caff")
    environment.fog_density = 0.005

    world.environment = environment

    add_child(world)
