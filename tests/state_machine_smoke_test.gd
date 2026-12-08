## 状态机 + 属性块冒烟测试。用如下命令运行，全部通过时退出码为 0：
##   godot --headless --path . res://tests/state_machine_smoke_test.tscn
extends Node

var _fails: int = 0


func _ready() -> void:
	await _run()
	if _fails > 0:
		push_error("状态机冒烟测试失败 %d 项。" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)


func _run() -> void:
	var level: Node = (load("res://levels/dev/dev_level.tscn") as PackedScene).instantiate()
	add_child(level)
	var player: Player = level.get_node("Player")
	var stats: StatsBlock = player.stats
	var died_count: Array[int] = [0]
	stats.died.connect(func() -> void: died_count[0] += 1)
	var seen: Array[StringName] = []
	player.state_machine.state_changed.connect(func(_previous: StringName, current: StringName) -> void: seen.append(current))

	await _frames(90)
	_check("落地后进入 Idle", _state(player), &"Idle")

	Input.action_press("move_right")
	await _frames(3)
	_check("按右键进入 Run", _state(player), &"Run")
	_check("向右时 Visual 翻转", player.get_node("Visual").scale.x, -1.0)
	var x0: float = player.position.x
	await _frames(30)
	_check("移速 240px/s（30 帧 = 120px）", snappedf(player.position.x - x0, 0.01), 120.0)

	Input.action_press("jump")
	await _frames(3)
	Input.action_release("jump")
	_check("跳跃进入 Air", _state(player), &"Air")
	await _frames(90)
	_check("移动中落地回到 Run", _state(player), &"Run")

	Input.action_release("move_right")
	await _frames(3)
	_check("松开方向键回到 Idle", _state(player), &"Idle")

	player.apply_hit(Vector2(-200, -300), 0.4)
	_check("受击进入 Hurt", _state(player), &"Hurt")
	await _frames(60)
	_check("硬直结束后回到 Idle", _state(player), &"Idle")

	stats.add_bonus(&"max_hp", 50)
	_check("属性修正叠加", stats.get_stat(&"max_hp"), 150.0)
	stats.clear_bonuses()
	_check("移除修正后生命被裁剪", stats.current_hp, 100)
	_check("满血治疗返回 0", stats.heal(10), 0)
	_check("扣血返回实际值", stats.take_damage(30), 30)
	_check("治疗返回实际值", stats.heal(5), 5)
	_check("法力不足拒绝消耗", stats.spend_mp(999), false)
	_check("法力消耗成功", stats.spend_mp(10), true)
	_check("致死伤害被裁剪", stats.take_damage(9999), 75)
	_check("死亡后进入 Dead", _state(player), &"Dead")
	_check("died 只发出一次", died_count[0], 1)
	player.apply_hit(Vector2.ZERO, 0.1)
	_check("死亡后忽略受击", _state(player), &"Dead")

	print("STATE_SEQUENCE %s" % str(seen))
	print("SMOKE_FAILS %d" % _fails)


func _state(player: Player) -> StringName:
	return player.state_machine.current_state_name


func _check(label: String, actual: Variant, expected: Variant) -> void:
	var ok: bool = actual == expected
	if not ok:
		_fails += 1
	print("%s %s: 实际=%s 期望=%s" % ["通过" if ok else "失败", label, str(actual), str(expected)])


func _frames(count: int) -> void:
	for i: int in range(count):
		await get_tree().physics_frame
