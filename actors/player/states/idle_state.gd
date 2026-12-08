## 待机：静止站立。可进入奔跑、一段跳，走出平台边缘时进入下落。
class_name PlayerIdleState
extends State


func enter(_previous: StringName, _payload: Dictionary) -> void:
	var player: Player = machine.actor as Player
	player.velocity.x = 0.0


func physics_update(_delta: float) -> void:
	var player: Player = machine.actor as Player
	if not player.is_on_floor():
		request(&"Fall", {"can_air_jump": true})
	elif player.input.jump_pressed:
		request(&"Jump")
	elif not is_zero_approx(player.input.move_axis):
		request(&"Run")
