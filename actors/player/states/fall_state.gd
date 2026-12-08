## 下落：自然走出平台边缘，或跳跃后开始下落。payload 的 "can_air_jump" 为 true 时仍可使用一次二段跳。
class_name PlayerFallState
extends State

## 本次下落期间是否还允许一次空中二段跳。走出平台 / 一段跳后下落为 true；
## 二段跳用尽后转入 Fall 时为 false。调试面板与测试会读取该值。
var can_air_jump: bool = true


func enter(_previous: StringName, payload: Dictionary) -> void:
	can_air_jump = bool(payload.get("can_air_jump", true))


func physics_update(delta: float) -> void:
	var player: Player = machine.actor as Player
	player.apply_gravity(delta)
	player.move_horizontally(player.input.move_axis)
	if player.input.jump_pressed and can_air_jump:
		request(&"DoubleJump")
	elif player.is_on_floor():
		player.request_landing_state()
