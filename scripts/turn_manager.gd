extends RefCounted

signal phase_changed(phase_name: String)
signal turn_changed(player: int, turn: int)

enum Phase {
	UPKEEP,
	FIRST_MAIN,
	COMBAT,
	SECOND_MAIN,
	END_STEP
}

var current_phase = Phase.UPKEEP

var current_player = 0
var turn_number = 1
var player_count = 4

var phase_names = [
	"Upkeep",
	"First Main",
	"Combat",
	"Second Main",
    "End Step"
]

var button_names = [
	"First Main",
	"Combat",
	"Second Main",
	"End Step",
    "End Turn"
]


func _advance_phase():

	if current_phase == Phase.END_STEP:
		_end_turn()
		return

	current_phase += 1

	phase_changed.emit(get_phase_name())

	print("Current phase: ", get_phase_name())


func _end_turn():

	current_player = (current_player + 1) % player_count

	if current_player == 0:
		turn_number += 1

	current_phase = Phase.UPKEEP

	turn_changed.emit(current_player, turn_number)
	phase_changed.emit(get_phase_name())

	print("Player ", current_player + 1, "'s turn")


func get_phase_name():
	return phase_names[current_phase]


func get_button_name():
	return button_names[current_phase]


func is_player_turn():
	return current_player == 0
