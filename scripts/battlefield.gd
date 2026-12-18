extends Node3D

var cards: Array[Node3D] = []

const CARD_WIDTH = 0.14
const CARD_HEIGHT = 0.196
const CARD_THICKNESS = 0.004
const CARD_SPACING = 0.18


func play_card(card_name: String, card_color: Color):

	var card = Node3D.new()
	card.name = card_name

	add_child(card)

	# Card body
	var body = MeshInstance3D.new()
	var mesh = BoxMesh.new()

	mesh.size = Vector3(
		CARD_WIDTH,
		CARD_THICKNESS,
		CARD_HEIGHT
	)

	var material = StandardMaterial3D.new()

	material.albedo_color = card_color
	material.roughness = 0.5

	body.mesh = mesh
	body.material_override = material

	card.add_child(body)

	# Gold border underneath
	var border = MeshInstance3D.new()
	var border_mesh = BoxMesh.new()

	border_mesh.size = Vector3(
		CARD_WIDTH + 0.008,
		0.003,
		CARD_HEIGHT + 0.008
	)

	var border_material = StandardMaterial3D.new()

	border_material.albedo_color = Color("#e6c477")
	border_material.metallic = 0.5

	border.mesh = border_mesh
	border.material_override = border_material
	border.position.y = -0.002

	card.add_child(border)

	# Card title
	var title = Label3D.new()

	title.text = card_name
	title.font_size = 32
	title.pixel_size = 0.00048

	title.rotation_degrees.x = -90
	title.position = Vector3(0, 0.003, -0.065)

	title.modulate = Color.WHITE
	title.outline_size = 6

	card.add_child(title)

	# Starting position near the player
	card.position = Vector3(0, 0.35, 0.9)
	card.rotation_degrees.x = 45

	cards.append(card)

	arrange_battlefield()


func arrange_battlefield():

	var cards_per_row = 10

	for i in range(cards.size()):

		var card = cards[i]

		var row = floori(float(i) / cards_per_row)
		var column = i % cards_per_row

		var row_count = mini(
			cards_per_row,
			cards.size() - row * cards_per_row
		)

		var center = (row_count - 1) / 2.0

		var x = (column - center) * CARD_SPACING
		var z = 0.42 - row * 0.24

		var target = Vector3(x, 0.006, z)

		if card.has_meta("movement"):
			var previous = card.get_meta("movement")

			if previous.is_valid():
				previous.kill()

		var tween = create_tween()
		card.set_meta("movement", tween)

		tween.set_parallel(true)
		tween.set_trans(Tween.TRANS_CUBIC)
		tween.set_ease(Tween.EASE_OUT)

		tween.tween_property(
			card, "position", target, 0.4
		)

		tween.tween_property(
			card, "rotation_degrees", Vector3.ZERO, 0.4
		)
