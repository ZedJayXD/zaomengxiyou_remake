## 跨场景事件总线（Autoload）。
## 生命周期：随 SceneTree 常驻；本脚本只声明信号，不保存状态、不写玩法逻辑。
## 约定：信号名用 snake_case 且为过去时；参数全部类型化；跨网络的事件只传 id，不传 Node 引用。
extends Node

## 某个玩家死亡。
signal player_died(peer_id: int)

## 某个玩家在指定出生点重生。
signal player_respawned(peer_id: int, spawn_point: Vector2)

## 某只怪物死亡。
signal monster_died(monster_id: int, def_id: StringName)

## Host 完成一次伤害结算并广播结果。
signal damage_resolved(target_id: int, amount: int, kind: StringName, is_crit: bool)

## 关卡推进到新的波次。
signal stage_changed(stage_index: int)

## Host 为某个玩家独立掉落了物品（只发给该玩家）。
signal loot_awarded(peer_id: int, item_id: StringName, count: int)

## 房间内玩家列表发生变化。
signal room_peer_list_changed(peer_ids: PackedInt32Array)
