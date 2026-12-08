## 角色属性块。每个角色实例各自持有一份，取代八荒里全局唯一的 RoleProp。
## 注意：导出的 Resource 默认会被所有实例共享，因此宿主必须在运行时 duplicate() 或 new()。
## 伤害公式不在这里，留给 combat/DamageResolver 统一结算。
class_name StatsBlock
extends Resource

## 任意属性或当前生命/法力发生变化。（Resource 自带 changed 信号，故此处命名为 stats_changed。）
signal stats_changed
## 当前法力变化。[param current] 已裁剪到 [0, max_mp]。
signal mp_changed(current: int, maximum: int)
## 当前生命变化。[param current] 已裁剪到 [0, max_hp]。
signal health_changed(current: int, maximum: int)
## 生命归零时发出一次。
signal died

@export_group("基础属性")
@export var max_hp: int = 100
@export var max_mp: int = 50
@export var attack: int = 10
@export var defense: int = 0
@export var magic_defense: int = 0
## 暴击与闪避为“点数”，按八荒公式 crit / (crit + 100)、miss / (miss + 70) 换算为概率。
@export var crit: float = 0.0
@export var miss: float = 0.0
@export var level: int = 1

@export_group("移动")
## 行走速度（像素/秒），取自八荒 BaseObject.walk_speed。
@export var move_speed: float = 240.0
## 起跳初速度（像素/秒，向上为负），取自八荒 BaseObject.jump_power。
@export var jump_velocity: float = -540.0
## 二段跳初速度相对一段跳的倍率。
@export var double_jump_scale: float = 0.9

var current_hp: int = 0
var current_mp: int = 0

var _bonus: Dictionary[StringName, float] = {}


func _init() -> void:
	current_hp = max_hp
	current_mp = max_mp


## 取最终属性：基础值 + 全部修正之和。
func get_stat(stat_name: StringName) -> float:
	var base: float = get(stat_name)
	return base + _bonus.get(stat_name, 0.0)


## 叠加一项修正（装备、buff）。之后可按来源扩展为带标签的修正。
func add_bonus(stat_name: StringName, value: float) -> void:
	_bonus[stat_name] = _bonus.get(stat_name, 0.0) + value
	_clamp_vitals()


## 清空全部修正。
func clear_bonuses() -> void:
	_bonus.clear()
	_clamp_vitals()


## 扣除生命，返回实际扣除量；生命为 0 时不生效。
func take_damage(amount: int) -> int:
	if is_dead():
		return 0
	var applied: int = mini(maxi(amount, 0), current_hp)
	current_hp -= applied
	health_changed.emit(current_hp, int(get_stat(&"max_hp")))
	stats_changed.emit()
	if current_hp == 0:
		died.emit()
	return applied


## 恢复生命，返回实际恢复量。
func heal(amount: int) -> int:
	var maximum: int = int(get_stat(&"max_hp"))
	var restored: int = clampi(amount, 0, maximum - current_hp)
	if restored > 0:
		current_hp += restored
		health_changed.emit(current_hp, maximum)
		stats_changed.emit()
	return restored


## 消耗法力；不足时不消耗并返回 false。
func spend_mp(amount: int) -> bool:
	if amount > current_mp:
		return false
	current_mp -= amount
	mp_changed.emit(current_mp, int(get_stat(&"max_mp")))
	stats_changed.emit()
	return true


## 属性修正变化后，把当前生命/法力裁剪到新的上限。
func _clamp_vitals() -> void:
	var max_hp_final: int = maxi(int(get_stat(&"max_hp")), 1)
	var max_mp_final: int = maxi(int(get_stat(&"max_mp")), 0)
	if current_hp > max_hp_final:
		current_hp = max_hp_final
		health_changed.emit(current_hp, max_hp_final)
	if current_mp > max_mp_final:
		current_mp = max_mp_final
		mp_changed.emit(current_mp, max_mp_final)
	stats_changed.emit()


func is_dead() -> bool:
	return current_hp == 0
