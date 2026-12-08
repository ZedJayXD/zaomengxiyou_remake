## 腾空：上升与下落。payload 的 "jump" 为 true 时在进入瞬间起跳，否则为自然坠落。
class_name PlayerAirState
extends State


func enter(_previous: StringName, payload: Dictionary) -> void:
	if payload.get("jump", false):
		var player: Player = machine.actor as Player
		player.jump()


func physics_update(delta: float) -> void:
	var player: Player = machine.actor as Player
	player.apply_gravity(delta)
	player.move_horizontally(player.input.move_axis)
	if player.is_on_floor():
		if is_zero_approx(player.input.move_axis):
			request(&"Idle")
		else:
			request(&"Run")
