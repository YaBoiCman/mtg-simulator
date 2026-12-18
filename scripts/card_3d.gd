extends Node3D

signal action_requested(card, action)

var card_name: String
var card_color: Color

var tapped = false
var hovered = false

var body: MeshInstance3D
var border: MeshInstance3D
var pivot: Node3D

var rotation_tween: Tween

const WIDTH = 0.17
const HEIGHT = 0.238


func setup(title: String, color: Color):
	card_name = title
	card_color = color

	pivot = Node3D.new()
	add_child(pivot)

	create_body()
	create_title()
	create_collision()


func create_body():

	# Gold outer frame
	border = MeshInstance3D.new()

	var border_mesh = BoxMesh.new()

	border_mesh.size = Vector3(
		WIDTH + 0.008,
		0.004,
		HEIGHT + 0.008
	)

	var border_material = StandardMaterial3D.new()

	border_material.albedo_color = Color("#d5af58")
	border_material.metallic = 0.4
	border_material.roughness = 0.3

	border.mesh = border_mesh
	border.material_override = border_material

	pivot.add_child(border)

	# Card face
	body = MeshInstance3D.new()

	var mesh = BoxMesh.new()
	mesh.size = Vector3(WIDTH, 0.004, HEIGHT)

	var material = StandardMaterial3D.new()

	material.albedo_color = card_color
	material.roughness = 0.5

	body.mesh = mesh
	body.material_override = material
	body.position.y = 0.002

	pivot.add_child(body)


func create_title():

	var title = Label3D.new()

	title.text = card_name
	title.font_size = 32
	title.pixel_size = 0.00058

	title.rotation_degrees.x = -90
	title.position = Vector3(0, 0.005, -0.085)

	title.outline_size = 8
	title.modulate = Color.WHITE

	pivot.add_child(title)


func create_collision():

	var area = Area3D.new()
	var collision = CollisionShape3D.new()
	var shape = BoxShape3D.new()

	shape.size = Vector3(
		WIDTH,
		0.02,
		HEIGHT
	)

	collision.shape = shape

	area.add_child(collision)
	pivot.add_child(area)

	area.input_ray_pickable = true

	area.mouse_entered.connect(on_hover)
	area.mouse_exited.connect(on_exit)
	area.input_event.connect(on_input)


func on_hover():

	hovered = true

	var material = border.material_override as StandardMaterial3D

	material.emission_enabled = true
	material.emission = Color("#ffcf45")
	material.emission_energy_multiplier = 2.0


func on_exit():

	hovered = false

	var material = border.material_override as StandardMaterial3D

	material.emission_enabled = false


func on_input(
	_camera,
	event,
	_position,
	_normal,
	_shape_index
):

	if event is InputEventMouseButton:

		if not event.pressed:
			return

		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.double_click:
				action_requested.emit(self, "tap")

		elif event.button_index == MOUSE_BUTTON_RIGHT:
			action_requested.emit(self, "menu")


func set_tapped(value: bool):

	tapped = value

	if rotation_tween != null and rotation_tween.is_valid():
		rotation_tween.kill()

	rotation_tween = create_tween()

	rotation_tween.set_trans(Tween.TRANS_CUBIC)
	rotation_tween.set_ease(Tween.EASE_OUT)

	var target_angle = -90.0 if tapped else 0.0

	rotation_tween.tween_property(
		pivot,
		"rotation_degrees:y",
		target_angle,
		0.25
	)
