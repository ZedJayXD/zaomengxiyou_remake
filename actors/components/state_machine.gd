## 有限状态机。子节点里所有 State 会自动注册，节点名即状态 id。
## 切换在 physics_update() 期间被申请时会排队，等本次状态更新结束后再执行，
## 避免在某个状态的 physics_update() 执行到一半时切换状态。
class_name StateMachine
extends Node

## 当前状态发生变化。
signal state_changed(previous: StringName, current: StringName)

## 进入场景后默认进入的状态。
@export var initial_state: StringName = &"Idle"
## 宿主角色（如 Player）的路径；各状态通过 machine.actor 访问宿主。
@export var actor_path: NodePath

## 宿主角色，在 _ready() 中由 actor_path 解析得到。
var actor: Node = null
## 当前状态的 id；尚未进入任何状态时为空。
var current_state_name: StringName = &""

var _states: Dictionary[StringName, State] = {}
var _current: State = null
var _queue: Array[Array] = []
var _is_updating: bool = false


func _ready() -> void:
	actor = get_node_or_null(actor_path)
	assert(actor != null, "StateMachine: actor_path 未指向有效节点。")
	for child: Node in get_children():
		var state: State = child as State
		if state == null:
			continue
		state.machine = self
		state.transition_requested.connect(_on_transition_requested)
		_states[state.name] = state
	assert(_states.has(initial_state), "StateMachine: 找不到初始状态 %s。" % initial_state)
	_transition(initial_state, {})


## 外部直接切换状态（如受击、死亡）。在状态更新过程中调用会排队。
func transition_to(next_state: StringName, payload: Dictionary = {}) -> void:
	assert(_states.has(next_state), "StateMachine: 找不到状态 %s。" % next_state)
	if _is_updating:
		_queue.append([next_state, payload])
	else:
		_transition(next_state, payload)


## 每个物理帧由宿主调用一次。
func physics_update(delta: float) -> void:
	if _current == null:
		return
	_is_updating = true
	_current.physics_update(delta)
	_is_updating = false
	while not _queue.is_empty():
		var request: Array = _queue.pop_front()
		_transition(request[0], request[1])


func _on_transition_requested(next_state: StringName, payload: Dictionary) -> void:
	transition_to(next_state, payload)


func _transition(next_state: StringName, payload: Dictionary) -> void:
	var previous: StringName = current_state_name
	if _current != null:
		_current.exit()
	_current = _states[next_state]
	current_state_name = next_state
	_current.enter(previous, payload)
	state_changed.emit(previous, next_state)
