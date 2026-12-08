## 一段跳：从地面起跳后的上升阶段。空中再按跳跃进入二段跳；开始下落时进入 Fall。
class_name PlayerJumpState
extends State


func enter(_previous: StringName, _payload: Dictionary) -> void:
	var player: Player = machine.actor as Player
	player.jump()


func physics_update(delta: float) -> void:
	var player: Player = machine.actor as Player
	player.apply_gravity(delta)
	player.move_horizontally(player.input.move_axis)
	if player.input.jump_pressed:
		request(&"DoubleJump")
	elif player.is_on_floor():
		player.request_landing_state()
	elif player.velocity.y >= 0.0:
		request(&"Fall", {"can_air_jump": true})
