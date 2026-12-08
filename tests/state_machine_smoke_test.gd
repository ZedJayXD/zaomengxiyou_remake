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
	Input.action_release("move_right")
	await _frames(3)

	# 一段跳：记录最高点。
	var ground_y: float = player.position.y
	await _tap_jump(3)
	_check("按跳跃进入 Jump", _state(player), &"Jump")
	_check("Jump 播放 jump 动画", _animation(player), &"jump")
	var single_jump_peak: float = await _peak_y(player, 80)
	_check_near("一段跳高度约 153px", ground_y - single_jump_peak, 153.0, 3.0)
	await _frames(3)
	_check("落地回到 Idle", _state(player), &"Idle")

	# 一段跳 + 二段跳。
	await _tap_jump(12)
	_check("再次起跳进入 Jump", _state(player), &"Jump")
	await _tap_jump(3)
	_check("空中再按跳跃进入 DoubleJump", _state(player), &"DoubleJump")
	_check("DoubleJump 播放 double_jump 动画", _animation(player), &"double_jump")
	var y_before_second: float = player.position.y
	await _frames(3)
	_check("二段跳后继续上升", player.position.y < y_before_second, true)
	await _tap_jump(3)
	_check("第三次按跳跃无效", _state(player), &"DoubleJump")
	var fall_reached: bool = await _wait_state(player, &"Fall", 90)
	_check("二段跳越过顶点后进入 Fall", fall_reached, true)
	_check("Fall 播放 fall 动画", _animation(player), &"fall")
	_check("二段跳用尽后 Fall 不可空中跳", _fall_can_air_jump(player), false)
	await _tap_jump(3)
	_check("空中跳用尽后按跳跃无效", _state(player), &"Fall")
	var double_jump_peak: float = await _peak_y(player, 120)
	_check("二段跳总高度高于一段跳", double_jump_peak < single_jump_peak - 30.0, true)
	await _frames(3)
	_check("落地回到 Idle", _state(player), &"Idle")

	# 走出平台：进入 Fall，仍可二段跳一次。
	player.position.y -= 200.0
	await _frames(3)
	_check("悬空进入 Fall", _state(player), &"Fall")
	_check("Fall 播放 fall 动画", _animation(player), &"fall")
	await _tap_jump(3)
	_check("下落中按跳跃进入 DoubleJump", _state(player), &"DoubleJump")
	await _frames(120)

	# 受击。
	player.apply_hit(Vector2(-200, -300), 0.4)
	_check("受击进入 Hurt", _state(player), &"Hurt")
	_check("Hurt 播放 hurt 动画", _animation(player), &"hurt")
	await _frames(60)
	_check("硬直结束后回到 Idle", _state(player), &"Idle")

	# 属性块。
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
	_check("Dead 播放 dead 动画", _animation(player), &"dead")
	_check("died 只发出一次", died_count[0], 1)
	player.apply_hit(Vector2.ZERO, 0.1)
	_check("死亡后忽略受击", _state(player), &"Dead")

	print("STATE_SEQUENCE %s" % str(seen))
	print("SMOKE_FAILS %d" % _fails)


func _state(player: Player) -> StringName:
	return player.state_machine.current_state_name


func _animation(player: Player) -> StringName:
	return player.animation_player.current_animation


## 等待进入指定状态，最多 [param max_frames] 帧。返回是否等到。
func _wait_state(player: Player, state: StringName, max_frames: int) -> bool:
	for i: int in range(max_frames):
		await get_tree().physics_frame
		if _state(player) == state:
			return true
	return false


## 读取 Fall 状态的空中跳可用标记。
func _fall_can_air_jump(player: Player) -> bool:
	return player.state_machine.get_node("Fall").can_air_jump


## 按一下跳跃键并等待 [count] 帧。
func _tap_jump(count: int) -> void:
	Input.action_press("jump")
	await _frames(1)
	Input.action_release("jump")
	await _frames(count - 1)


## 等待落地，返回期间到达的最低 y 值（最小值即最高点）。
func _peak_y(player: Player, max_frames: int) -> float:
	var peak: float = player.position.y
	for i: int in range(max_frames):
		await get_tree().physics_frame
		peak = minf(peak, player.position.y)
		if i > 3 and player.is_on_floor():
			break
	return peak


func _check(label: String, actual: Variant, expected: Variant) -> void:
	var ok: bool = actual == expected
	if not ok:
		_fails += 1
	print("%s %s: 实际=%s 期望=%s" % ["通过" if ok else "失败", label, str(actual), str(expected)])


func _check_near(label: String, actual: float, expected: float, tolerance: float) -> void:
	var ok: bool = absf(actual - expected) <= tolerance
	if not ok:
		_fails += 1
	print("%s %s: 实际=%.1f 期望=%.1f±%.1f" % ["通过" if ok else "失败", label, actual, expected, tolerance])


func _frames(count: int) -> void:
	for i: int in range(count):
		await get_tree().physics_frame
