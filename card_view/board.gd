extends "res://scripts/battlefield.gd"
const Viewer = preload("res://card_view/view.gd")

func inspect_card(card):
    Viewer.inspect_card(self,Viewer.lookup(card.card_name))

func play_card(card_name: String, card_color: Color):
    super(card_name,card_color)
    var tex := Viewer.picture(Viewer.lookup(card_name))
    if not tex:
        return
    var played = cards.back()
    for child in played.pivot.get_children():
        if child is Label3D:
            child.hide()
    var plane := MeshInstance3D.new()
    var shape := PlaneMesh.new()
    shape.size = Vector2(0.17,0.238)
    plane.mesh = shape
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.albedo_texture = tex
    plane.material_override = mat
    plane.position.y = 0.0055
    played.pivot.add_child(plane)
