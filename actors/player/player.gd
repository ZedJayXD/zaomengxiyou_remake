## 玩家角色。移动/受击/死亡的具体行为在 StateMachine 的各状态子节点里；攻击状态在战斗模块接入时添加。
## 美术约定（沿用八荒）：原始贴图朝左，向右时用 scale.x = -1 翻转。
class_name Player
extends CharacterBody2D

## 单帧输入快照。后续的 InputProvider 会生成同样的结构，使本地输入与远程输入走同一条路径。
class PlayerInput extends RefCounted:
	var move_axis: float = 0.0
	var jump_pressed: bool = false
	var attack_pressed: bool = false

## 重力加速度（像素/秒²）。
const GRAVITY: float = 980.0
## 单机模式下的本地玩家 id；接入 NetworkManager 后由它提供真实 peer id。
const LOCAL_PEER_ID: int = 1
## 各状态的占位着色，便于肉眼确认状态切换；接入动画后删除。
const STATE_COLORS: Dictionary[StringName, Color] = {
	&"Idle": Color(1.0, 1.0, 1.0),
	&"Run": Color(1.0, 0.95, 0.6),
	&"Air": Color(0.6, 0.8, 1.0),
	&"Hurt": Color(1.0, 0.5, 0.5),
	&"Dead": Color(0.45, 0.45, 0.45),
}

## 属性模板（可选）。留空则使用 StatsBlock 默认值。
## 导出的 Resource 会被所有实例共享，所以运行时会 duplicate() 一份独立副本。
@export var base_stats: StatsBlock

## 本实例的属性块，每个角色实例各自一份。
var stats: StatsBlock = null
var input: PlayerInput = PlayerInput.new()

@onready var state_machine: StateMachine = $StateMachine
@onready var _visual: Node2D = $Visual


func _ready() -> void:
	stats = base_stats.duplicate() as StatsBlock if base_stats != null else StatsBlock.new()
	stats.died.connect(_on_died)
	state_machine.state_changed.connect(_on_state_changed)


func _physics_process(delta: float) -> void:
	_read_local_input()
	state_machine.physics_update(delta)
	move_and_slide()


## 施加重力，供需要腾空的状态调用。
func apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y += GRAVITY * delta


## 按输入方向水平移动并翻转朝向。
func move_horizontally(axis: float) -> void:
	velocity.x = axis * stats.move_speed
	if not is_zero_approx(axis):
		_visual.scale.x = -1.0 if axis > 0.0 else 1.0


func jump() -> void:
	velocity.y = stats.jump_velocity


## 被击中：进入受击状态。已死亡时忽略。
func apply_hit(knockback: Vector2, stun_duration: float = 0.3) -> void:
	if stats.is_dead():
		return
	state_machine.transition_to(&"Hurt", {"knockback": knockback, "duration": stun_duration})


func _read_local_input() -> void:
	input.move_axis = Input.get_axis("move_left", "move_right")
	input.jump_pressed = Input.is_action_just_pressed("jump")
	input.attack_pressed = Input.is_action_just_pressed("attack")


func _on_died() -> void:
	state_machine.transition_to(&"Dead")
	EventBus.player_died.emit(LOCAL_PEER_ID)


func _on_state_changed(_previous: StringName, current: StringName) -> void:
	var color: Color = STATE_COLORS.get(current, Color.WHITE)
	_visual.modulate = color
