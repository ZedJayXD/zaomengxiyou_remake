## 状态基类。每个具体状态是 StateMachine 下的一个子节点，节点名即状态 id。
## 状态只通过 transition_requested 信号向状态机申请切换，不向上访问任何节点。
class_name State
extends Node

## 请求切换到 [param next_state]；[param payload] 会原样传给下一个状态的 enter()。
signal transition_requested(next_state: StringName, payload: Dictionary)

## 由 StateMachine 在 _ready() 时注入，不要手动设置。
var machine: StateMachine


## 进入状态时调用一次。[param payload] 由发起切换的状态提供。
func enter(_previous: StringName, _payload: Dictionary) -> void:
	pass


## 离开状态时调用一次。
func exit() -> void:
	pass


## 每个物理帧由状态机调用一次。
func physics_update(_delta: float) -> void:
	pass


## 申请切换状态的快捷方法。
func request(next_state: StringName, payload: Dictionary = {}) -> void:
	transition_requested.emit(next_state, payload)
