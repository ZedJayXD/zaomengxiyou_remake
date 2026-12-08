## 待机：静止站立。可进入奔跑、跳跃，走出平台边缘时进入腾空。
class_name PlayerIdleState
extends State


func enter(_previous: StringName, _payload: Dictionary) -> void:
	var player: Player = machine.actor as Player
	player.velocity.x = 0.0


func physics_update(_delta: float) -> void:
	var player: Player = machine.actor as Player
	if not player.is_on_floor():
		request(&"Air", {"jump": false})
	elif player.input.jump_pressed:
		request(&"Air", {"jump": true})
	elif not is_zero_approx(player.input.move_axis):
		request(&"Run")
