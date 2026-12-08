## 玩家状态机调试面板（可视化状态显示）。
## debug 构建下由 Player 在 _ready() 中自动创建；按 F3 开关显示。
## 面板内容：
##   1. 全部状态一览，当前状态高亮加 ▶ 前缀；
##   2. 当前状态滞留帧数、速度、落地、空中跳可用性等关键信息；
##   3. 垂直速度指示条（上升 / 下落一目了然）；
##   4. 最近的状态切换历史（带时间戳），用于排查“某次转换没发生”这类问题。
class_name PlayerDebugStateDisplay
extends CanvasLayer

## 各状态的调试配色。
const STATE_COLORS: Dictionary[StringName, Color] = {
	&"Idle": Color(0.72, 0.72, 0.72),
	&"Run": Color(0.45, 0.75, 1.0),
	&"Jump": Color(0.45, 1.0, 0.55),
	&"DoubleJump": Color(1.0, 0.9, 0.3),
	&"Fall": Color(1.0, 0.55, 0.2),
	&"Hurt": Color(1.0, 0.35, 0.35),
	&"Dead": Color(0.75, 0.15, 0.15),
}
## 历史记录最多保留条数。
const HISTORY_MAX: int = 10
## 速度指示条量程（像素/秒），取一段跳初速度绝对值加少量余量。
const VELOCITY_GAUGE_RANGE: float = 560.0

var _player: Player = null
var _state_labels: Dictionary[StringName, Label] = {}
var _current_state: StringName = &""
var _frames_in_state: int = 0
## 历史条目：{"time": String, "previous": StringName, "current": StringName}。
var _history: Array[Dictionary] = []

var _panel: PanelContainer
var _info_label: Label
var _speed_label: Label
var _speed_bar: ProgressBar
var _history_label: RichTextLabel


func _ready() -> void:
	layer = 100
	_build_ui()
	visible = false


## 绑定宿主玩家并开始记录状态切换。由 Player 在 _ready() 中调用。
func bind_player(player: Player) -> void:
	_player = player
	_current_state = player.state_machine.current_state_name
	player.state_machine.state_changed.connect(_on_state_changed)


func _process(_delta: float) -> void:
	if _player == null or not visible:
		return
	_frames_in_state += 1
	_update_state_list()
	_update_info()
	_update_speed()
	_update_history()


func _input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_F3:
		visible = not visible


func _on_state_changed(previous: StringName, current: StringName) -> void:
	_frames_in_state = 0
	_current_state = current
	var elapsed: String = Time.get_time_string_from_system().substr(0, 8)
	_history.append({"time": elapsed, "previous": previous, "current": current})
	while _history.size() > HISTORY_MAX:
		_history.pop_front()


func _build_ui() -> void:
	_panel = PanelContainer.new()
	_panel.name = &"DebugPanel"
	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 8)
	_panel.add_child(margin)
	var vbox: VBoxContainer = VBoxContainer.new()
	margin.add_child(vbox)

	var title: Label = Label.new()
	title.text = "状态机调试（F3 开关）"
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	vbox.add_child(title)

	var body: HBoxContainer = HBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	vbox.add_child(body)

	# 左列：状态一览 + 信息。
	var left: VBoxContainer = VBoxContainer.new()
	left.add_theme_constant_override("separation", 2)
	body.add_child(left)
	for child: Node in _player.state_machine.get_children():
		var state: State = child as State
		if state == null:
			continue
		var label: Label = Label.new()
		label.text = "  %s" % state.name
		label.add_theme_font_size_override("font_size", 13)
		label.add_theme_color_override("font_color", STATE_COLORS.get(state.name, Color.WHITE))
		_state_labels[state.name] = label
		left.add_child(label)

	_info_label = Label.new()
	_info_label.text = ""
	_info_label.add_theme_font_size_override("font_size", 12)
	left.add_child(_info_label)

	# 右列：垂直速度指示。
	var right: VBoxContainer = VBoxContainer.new()
	right.add_theme_constant_override("separation", 2)
	body.add_child(right)
	_speed_label = Label.new()
	_speed_label.text = "—"
	_speed_label.add_theme_font_size_override("font_size", 12)
	right.add_child(_speed_label)
	_speed_bar = ProgressBar.new()
	_speed_bar.min_value = 0.0
	_speed_bar.max_value = VELOCITY_GAUGE_RANGE
	_speed_bar.show_percentage = false
	_speed_bar.custom_minimum_size = Vector2(90, 14)
	right.add_child(_speed_bar)

	# 历史。
	var history_title: Label = Label.new()
	history_title.text = "最近切换"
	history_title.add_theme_font_size_override("font_size", 13)
	history_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	vbox.add_child(history_title)
	_history_label = RichTextLabel.new()
	_history_label.bbcode_enabled = true
	_history_label.fit_content = true
	_history_label.scroll_active = false
	_history_label.custom_minimum_size = Vector2(250, 0)
	_history_label.add_theme_font_size_override("normal_font_size", 12)
	vbox.add_child(_history_label)

	add_child(_panel)


func _update_state_list() -> void:
	for state_name: StringName in _state_labels:
		var label: Label = _state_labels[state_name]
		if state_name == _current_state:
			label.text = "▶ %s" % state_name
		else:
			label.text = "  %s" % state_name


func _update_info() -> void:
	var fall_state: Node = _player.state_machine.get_node_or_null("Fall")
	var can_air_jump: bool = fall_state != null and fall_state.get("can_air_jump") \
			and _current_state == &"Fall"
	_info_label.text = "滞留: %d 帧\n落地: %s\n空中跳可用: %s\n位置: (%.0f, %.0f)" % [
		_frames_in_state,
		"是" if _player.is_on_floor() else "否",
		"是" if can_air_jump else "否",
		_player.position.x, _player.position.y,
	]


func _update_speed() -> void:
	var vy: float = _player.velocity.y
	if absf(vy) < 5.0:
		_speed_label.text = "— 悬停"
		_speed_label.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	elif vy < 0.0:
		_speed_label.text = "↑ 上升 %.0f px/s" % -vy
		_speed_label.add_theme_color_override("font_color", Color(0.45, 1.0, 0.55))
	else:
		_speed_label.text = "↓ 下落 %.0f px/s" % vy
		_speed_label.add_theme_color_override("font_color", Color(1.0, 0.55, 0.2))
	_speed_bar.value = minf(absf(vy), VELOCITY_GAUGE_RANGE)


func _update_history() -> void:
	var lines: PackedStringArray = []
	for entry: Dictionary in _history:
		var previous: StringName = entry["previous"]
		var current: StringName = entry["current"]
		lines.append("%s  %s → %s" % [
			entry["time"],
			_state_bb(previous),
			_state_bb(current),
		])
	_history_label.text = "\n".join(lines) if not lines.is_empty() else "（暂无切换）"


func _state_bb(state_name: StringName) -> String:
	if state_name == &"":
		return "[color=#aaaaaa](初始)[/color]"
	var color: Color = STATE_COLORS.get(state_name, Color.WHITE)
	var hex: String = color.to_html(false)
	var marker: String = "▶" if state_name == _current_state else ""
	return "[color=#%s]%s%s[/color]" % [hex, marker, state_name]
