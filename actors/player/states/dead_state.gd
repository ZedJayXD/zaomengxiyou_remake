## 死亡：停止移动，落到地面后保持不动。由 Player 监听 StatsBlock.died 后切入。
## 重生流程留给关卡系统处理，本状态不自行退出。
class_name PlayerDeadState
extends State


func enter(_previous: StringName, _payload: Dictionary) -> void:
	var player: Player = machine.actor as Player
	player.velocity = Vector2.ZERO


func physics_update(delta: float) -> void:
	var player: Player = machine.actor as Player
	player.apply_gravity(delta)
	player.velocity.x = 0.0
