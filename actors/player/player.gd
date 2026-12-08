## 玩家角色。本步只含移动、跳跃、朝向；状态机与战斗组件会在后续步骤作为子节点挂入。
## 美术约定（沿用八荒）：原始贴图朝左，向右时用 scale.x = -1 翻转。
class_name Player
extends CharacterBody2D

## 单帧输入快照。后续的 InputProvider 会生成同样的结构，使本地输入与远程输入走同一条路径。
class PlayerInput extends RefCounted:
	var move_axis: float = 0.0
	var jump_pressed: bool = false

## 行走速度（像素/秒），取自八荒 BaseObject.walk_speed。
const WALK_SPEED: float = 240.0
## 起跳初速度（像素/秒，向上为负），取自八荒 BaseObject.jump_power。
const JUMP_VELOCITY: float = -540.0
## 重力加速度（像素/秒²）。
const GRAVITY: float = 980.0

var _input: PlayerInput = PlayerInput.new()

@onready var _visual: Node2D = $Visual


func _physics_process(delta: float) -> void:
	_read_local_input()
	_apply_gravity(delta)
	_apply_jump()
	_apply_horizontal_move()
	_update_facing()
	move_and_slide()


func _read_local_input() -> void:
	_input.move_axis = Input.get_axis("move_left", "move_right")
	_input.jump_pressed = Input.is_action_just_pressed("jump")


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y += GRAVITY * delta


func _apply_jump() -> void:
	if _input.jump_pressed and is_on_floor():
		velocity.y = JUMP_VELOCITY


func _apply_horizontal_move() -> void:
	velocity.x = _input.move_axis * WALK_SPEED


func _update_facing() -> void:
	if is_zero_approx(_input.move_axis):
		return
	_visual.scale.x = -1.0 if _input.move_axis > 0.0 else 1.0
