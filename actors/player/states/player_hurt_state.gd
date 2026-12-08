## 受击：被击退并短暂硬直，期间不接受移动输入。落地且硬直时间结束后回到待机。
## payload: "knockback" (Vector2) 击退初速度；"duration" (float) 硬直秒数。
class_name PlayerHurtState
extends State

const FRICTION: float = 600.0

var _remaining: float = 0.0


func enter(_previous: StringName, payload: Dictionary) -> void:
	var player: Player = machine.actor as Player
	_remaining = float(payload.get("duration", 0.3))
	var knockback: Vector2 = payload.get("knockback", Vector2.ZERO)
	player.velocity = knockback


func physics_update(delta: float) -> void:
	var player: Player = machine.actor as Player
	player.apply_gravity(delta)
	player.velocity.x = move_toward(player.velocity.x, 0.0, FRICTION * delta)
	_remaining -= delta
	if _remaining <= 0.0 and player.is_on_floor():
		request(&"Idle")
