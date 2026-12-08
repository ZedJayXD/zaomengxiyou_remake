## 二段跳：空中唯一的一次额外跳跃，踩筋斗云向上；之后只能等落地。
class_name PlayerDoubleJumpState
extends State


func enter(_previous: StringName, _payload: Dictionary) -> void:
	var player: Player = machine.actor as Player
	player.jump(player.stats.double_jump_scale)


func physics_update(delta: float) -> void:
	var player: Player = machine.actor as Player
	player.apply_gravity(delta)
	player.move_horizontally(player.input.move_axis)
	if player.is_on_floor():
		player.request_landing_state()
	elif player.velocity.y >= 0.0:
		# 空中跳已经用掉，转入下落后不允许再来一次二段跳。
		request(&"Fall", {"can_air_jump": false})
