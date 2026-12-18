extends RefCounted
## A request against one version of a match. IDs are local to seat.
enum Kind { KEEP, MULLIGAN, DRAW, MOVE, TAP, UNTAP, ADJUST_LIFE, ADVANCE_PHASE, SET_MODE, PRODUCE, PLAY_LAND, CAST }

var kind: int
var seat: int
var revision: int
var card_id: int
var destination: String
var delta: int
var payment := {}
var assisted := false

func _init(type: int, player: int, version: int, id := -1, dest := "", amount := 0):
    kind = type
    seat = player
    revision = version
    card_id = id
    destination = dest
    delta = amount
