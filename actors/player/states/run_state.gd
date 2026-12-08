## 奔跑：按输入方向水平移动并翻转朝向。
class_name PlayerRunState
extends State


func physics_update(_delta: float) -> void:
	var player: Player = machine.actor as Player
	if not player.is_on_floor():
		request(&"Fall", {"can_air_jump": true})
		return
	player.move_horizontally(player.input.move_axis)
	if player.input.jump_pressed:
		request(&"Jump")
	elif is_zero_approx(player.input.move_axis):
		request(&"Idle")
