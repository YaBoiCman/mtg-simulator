extends "res://scripts/battlefield.gd"
const Viewer = preload("res://card_view/view.gd")

func show_id(id: int):
    var row = state.records[id]
    play_card(row.name, state.tint(id))
    cards.back().set_meta("id",id)
    var tex := Viewer.picture(row)
    var full_face := tex != null
    if not full_face:
        tex = Viewer.Artwork.illustration(row)
    var played = cards.back()
    for child in played.pivot.get_children():
        if child is Label3D:
            child.visible = not full_face
            child.text = row.name.get_slice(" // ", 0).left(18)
            child.font_size = 24
    if not tex:
        var cost := Label3D.new()
        var source := preload("res://scripts/mana.gd").source(row)
        cost.text = source if source else Viewer.fields(row).get("mana_cost", "")
        cost.font_size = 136 if source else 30
        if source:
            cost.modulate = Color(state.Mana.TINTS[state.Mana.COLORS.find(source)])
        cost.pixel_size = 0.00058
        cost.rotation_degrees.x = -90
        cost.position.y = 0.005
        played.pivot.add_child(cost)
        return
    var plane := MeshInstance3D.new()
    var shape := PlaneMesh.new()
    shape.size = Vector2(0.17,0.238)
    if not full_face:
        var ratio := float(tex.get_width()) / tex.get_height()
        shape.size = Vector2(minf(0.16,0.15 * ratio), minf(0.15,0.16 / ratio))
        plane.position.z = 0.019
    plane.mesh = shape
    var mat := StandardMaterial3D.new()
    mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.albedo_texture = tex
    plane.material_override = mat
    plane.position.y = 0.0055
    played.pivot.add_child(plane)
