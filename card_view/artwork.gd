extends RefCounted
## Full scans and standalone illustrations have different layout requirements.
const EXTENSIONS = ["png", "jpg", "jpeg", "webp"]
static var _recent := {}

static func key(row: Dictionary, side: int) -> String:
    var base := str(row.name)
    if row.get("set") and row.get("collector"):
        base = str(row.set).to_lower() + "-" + str(row.collector)
    return base.validate_filename() + ("-back" if side else "")

static func candidates(row: Dictionary, side: int) -> Array:
    var keys := [key(row, side)]
    var name := str(row.name).get_slice(" // ", side).validate_filename()
    if not name.is_empty() and name not in keys:
        keys.append(name)
    return keys

static func loose(path: String) -> Texture2D:
    if _recent.has(path):
        return _recent[path]
    if not FileAccess.file_exists(path):
        return null
    var image := Image.new()
    if image.load(path) != OK or image.is_empty():
        return null
    var longest := maxi(image.get_width(), image.get_height())
    if longest > 1024:
        var size := Vector2(image.get_size()) * (1024.0 / longest)
        image.resize(maxi(1,roundi(size.x)), maxi(1,roundi(size.y)), Image.INTERPOLATE_LANCZOS)
    # Limit retained textures. Visible cards keep their own reference.
    if _recent.size() >= 16:
        _recent.erase(_recent.keys()[0])
    var texture := ImageTexture.create_from_image(image)
    _recent[path] = texture
    return texture

static func illustration(row: Dictionary, side := 0, folder := "res://card_library/art") -> Texture2D:
    for stem in candidates(row, side):
        for ext in EXTENSIONS:
            var texture := loose(folder.path_join(stem + "." + ext))
            if texture:
                return texture
    return null
