extends Node3D

signal card_returned(card_name: String, card_color: Color)

const Card3D = preload("res://scripts/card_3d.gd")

var cards: Array[Node3D] = []

var selected_card
var menu: PopupMenu
var interface: CanvasLayer


func _ready():

	interface = CanvasLayer.new()
	interface.layer = 5

	add_child(interface)

	menu = PopupMenu.new()

	interface.add_child(menu)

	menu.id_pressed.connect(menu_action)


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

	var per_row = 8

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
		var z = 0.43 - row * 0.27

		var target = Vector3(x, 0.008, z)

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


func handle_action(card, action):

	selected_card = card

	if action == "menu":

		menu.clear()

		menu.add_item("Inspect", 0)

		if card.tapped:
			menu.add_item("Untap", 1)
		else:
			menu.add_item("Tap", 1)

		menu.add_separator()

		menu.add_item("Return to Hand", 2)
		menu.add_item("Remove", 3)

		menu.reset_size()

		menu.position = Vector2i(
			get_viewport().get_mouse_position()
		)

		menu.popup()


func menu_action(id):

	if not is_instance_valid(selected_card):
		return

	match id:

		0:
			inspect_card(selected_card)

		1:
			selected_card.toggle_tap()

		2:
			card_returned.emit(
				selected_card.card_name,
				selected_card.card_color
			)

			remove_card(selected_card)

		3:
			remove_card(selected_card)


func remove_card(card):

	cards.erase(card)
	card.queue_free()

	selected_card = null

	arrange_battlefield()


func inspect_card(card):

	var overlay = ColorRect.new()

	overlay.color = Color(0, 0, 0, 0.75)
	overlay.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	interface.add_child(overlay)

	var preview = Panel.new()

	preview.size = Vector2(320, 448)

	preview.position = (
		get_viewport().get_visible_rect().size
		- preview.size
	) / 2.0

	var style = StyleBoxFlat.new()

	style.bg_color = card.card_color
	style.border_color = Color("#e6c477")

	style.set_border_width_all(5)
	style.set_corner_radius_all(16)

	preview.add_theme_stylebox_override("panel", style)

	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE

	overlay.add_child(preview)

	var title = Label.new()

	title.text = card.card_name
	title.position = Vector2(10, 20)
	title.size = Vector2(300, 40)

	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 25)

	title.mouse_filter = Control.MOUSE_FILTER_IGNORE

	preview.add_child(title)

	var artwork = ColorRect.new()

	artwork.position = Vector2(20, 75)
	artwork.size = Vector2(280, 210)
	artwork.color = card.card_color.lightened(0.3)

	artwork.mouse_filter = Control.MOUSE_FILTER_IGNORE

	preview.add_child(artwork)

	var description = Label.new()

	description.text = "Sample ability"
	description.position = Vector2(20, 310)
	description.size = Vector2(280, 80)

	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	description.add_theme_font_size_override("font_size", 20)
	description.mouse_filter = Control.MOUSE_FILTER_IGNORE

	preview.add_child(description)

	overlay.gui_input.connect(
		func(event):
			if event is InputEventMouseButton and event.pressed:
				overlay.queue_free()
	)
	
	
	
