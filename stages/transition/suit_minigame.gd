extends Control

signal finished(lost: bool)

const WINS_NEEDED := 2
const MOVES := ["Batu", "Gunting", "Kertas"]

@onready var score: Label = %Score
@onready var message: Label = %Message
@onready var choices: HBoxContainer = %Choices
@onready var continue_button: Button = %Continue

var player_wins := 0
var rival_wins := 0

func _ready() -> void:
	for index in range(MOVES.size()):
		var button := choices.get_child(index) as Button
		button.pressed.connect(_play_round.bind(index))
	continue_button.pressed.connect(_finish)
	choices.get_child(0).grab_focus()

func _play_round(player_move: int) -> void:
	if player_wins == WINS_NEEDED or rival_wins == WINS_NEEDED:
		return
	var rival_move := randi_range(0, MOVES.size() - 1)
	var outcome := posmod(rival_move - player_move, MOVES.size())
	var result := "Seri"
	if outcome == 1:
		player_wins += 1
		result = "Kamu menang ronde ini"
	elif outcome == 2:
		rival_wins += 1
		result = "Lawan menang ronde ini"
	score.text = "Kamu %d  |  Lawan %d" % [player_wins, rival_wins]
	message.text = "%s lawan %s · %s" % [MOVES[player_move], MOVES[rival_move], result]

	if player_wins == WINS_NEEDED or rival_wins == WINS_NEEDED:
		choices.hide()
		message.text += "\nGerak dan dash berkurang 15% di fase berikutnya." if rival_wins == WINS_NEEDED else "\nKamu lanjut dengan kecepatan normal."
		continue_button.show()
		continue_button.grab_focus()

func _finish() -> void:
	continue_button.disabled = true
	finished.emit(rival_wins == WINS_NEEDED)
