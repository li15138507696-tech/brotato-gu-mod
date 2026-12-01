# 独立杀招系统：中文开发说明

## 当前交付范围

正式库 `data/killer_moves.json` 目前收录首个“冰刃风暴（第一卷167节三蛊版本）”。新增两只蓝色辅助道具：狂风蛊、旋踵蛊；与既有冰刃武器配合。辅助蛊统一做道具，是否属于配方必需组件另外声明，不能把“辅助道具”误当作 optional_gu。研究与版本证据见 `docs/ice-path-canon-review.md`。原始框架测试中的 D 类诊断配方不进入正式包。

用户最新决定：移除角色版和武器版万我；保留方源原有春秋蝉保命特性，凡道限制用于新杀招库。方源、五种开局蛊虫、金币经济和原有其他机制保留。历史万我资源只用于反序列化，不可掉落、不可进入商店，不再实例化角色召唤管理器。旧存档恢复时清理万我武器、开局选择及锁定/普通商品；不将其换成其他武器，不删除原始存档。正式安装前备份包和存档。

## 实际接入

- 游戏进程：Steam Brotato 1.2.0.3，实际引擎 3.7 自定义版；本地回收源用于核对 API。
- ModLoader 6.3.0，保持当前已验证的手动内容注册。提示词中的 ContentLoader 没有直接安装：本机旧包依赖不齐，不能将它当作可用 API。杀招架构不依赖它。
- 扩展 `extensions/killer_move_inventory.gd` 在原版增减道具、添加武器、移除后处理、清空武器、重置方法后发送通知，保留原方法返回值。不修改游戏核心文件。
- 普通攻击的执行走现有 `gu_combat.gd`，使用 `TakeDamageArgs` 和正确玩家归属，排除魅惑友军。

## 模块职责

文件均在 `mods-unpacked/Local-Starter/systems/killer_moves/`。

| 文件 | 职责 |
|---|---|
| database.gd | 加载配方、字段校验、正式内容准入与重复标识检查 |
| combination_checker.gd | 统计实际持有的武器族/道具，匹配核心及辅助，不消耗蛊虫 |
| cooldown.gd | 独立倒计时、封印冻结、波次 reset/preserve/ready 策略 |
| executor.gd | 单体/密集区域选敌、原版伤害、场景或脚本效果创建、活动效果清理 |
| manager.gd | 装备变更重检、自动解锁、封印/恢复、独立升级、战斗调度、存档恢复 |
| ui.gd | 原版主题、中文技能栏、滚动、冷却进度/图标遮罩、等级、核心完整度、辅助缺失提示、解锁淡出提示 |

## 配方约定

每条配方必须含用户列出的全部字段：`killer_move_id`、`killer_move_name`、`required_gu`、`optional_gu`、`path`、`killer_move_type`、`unlock_condition`、`cooldown`、`effect_scene`、`effect_script`、`dao_mark_bonus`、`canon_status`、`source_chapters`。

核心数组明确表示必需蛊；辅助数组明确表示可选蛊，不由程序猜测。核心/辅助条目使用 `{gu_id, count}`，辅助还必须有 `effect_id`。武器 `gu_id` 使用原版 `weapon_id`，跨品质统一归为一种蛊；道具使用 `my_id`。重复武器按实际数量累计。

正式准入另外要求：`realm: mortal`、`recipe_verified: true`、`evidence_reviewed: true`、`canon_status: A`、`path_completeness >= 70`，且 `source_chapters` 每条都记录 `chapter`、`url`、`evidence`。这些字段是人工核实记录，校验器无法自动辨别网页是否为原著，不能靠填写 true 代替考据。

`killer_move_type` 支持 `single/area/summon/orbit/defense/counter`。攻击型无目标不消耗冷却。范围选点对密集区做有上界的采样；单体找射程内最近敌人。环绕/防御已存在效果时不重复创建；召唤允许重叠，效果独立到期。防御默认自动，设置 `trigger: on_damage` 可改为事件触发；反击监听原版 `took_damage`，排除闪避、保护及零伤害。

`wave_cooldown` 默认为 reset，另支持 preserve 和 ready。封印保留解锁、等级、剩余冷却；暂停时停止计时。进入下一战斗时按该策略初始化。

## 自定义效果接口

配置 `effect_scene` 或 `effect_script` 时，生成的 Node 必须实现 `configure_killer_move(context)`。接口在加入当前战斗场景前调用。context 包含 `player_index/player/scene/recipe/target/level/aux/modifiers/native_damage/event`。

效果必须自行管理持续时间及重复命中间隔，使用 context.aux 中的标识决定辅助效果，不能默认所有辅助生效。原版伤害通过 `gu_combat.gd`；创建新的友军/实体必须使用实际生成接口，不能把场景中的敌人直接改成武器。组合改变时管理器销毁旧效果，下一次发动使用新配置。出战斗、重新开始、游戏结束时清理本管理器创建的效果。

暂未编写任何冒充原著的专用视觉/召唤效果。诊断脚本仅验证接口及生命周期，不代表正式内容。

## 属性和升级

八道保持独立。`dao_mark_bonus` 只读取显式列出的流派，支持 damage/range/duration；例如只配置 strength 就不会读取 ice。`stat_scaling` 可配置原版伤害属性系数。读取原版属性时先减去方源已应用的共享道痕贡献，再按该杀招的显式道痕规则强化，避免其他元素道痕经 Elemental Damage 间接混入。全局原版伤害百分比正常参与。

等级 I—IV 独立保存，不跟随武器品质。`level_rules.dao_path/thresholds` 对应道痕升级；`level_rules.combinations` 可列 `{required_gu, level}` 特殊组合。炼道推演保留原有最多三个随机选项，并额外列出全部已解锁、组合完整且未到Ⅳ级的杀招，玩家选择其中一招提升一级。选项显示当前与下一等级及具体收益。原有选项在存档后保留，杀招选项每次展示按当前状态刷新，确认时重检等级与配方。道痕突破只在其目标等级高于当前等级时提升。`level_bonuses` 按升到 II/III/IV 的顺序配置额外伤害、范围、持续时间系数；特殊效果由效果脚本读取 level 实现。

## 存档和性能

每位玩家本局状态存入原版 effects 的 `ri_killer_moves_v1`，按列表保存 id/level/remaining/sealed/aux。恢复兼容原版对嵌套字典键的哈希处理。场景切换重新绑定已解锁数据，不把成长变成跨局属性。新开局使用原版新 effects。

方源修行结算从当前玩家本局 effects 读取已解锁杀招及最终等级，并根据当前背包组合标记封印状态。旧档的字符串键和哈希键均可读取；结算只查看数据，不触发解锁、改变等级或写入额外计数。

配方只在装备变更、进入商店/战斗、显式注册时重检。已解锁冷却统一更新，发动判定每0.1秒一次；UI每0.1秒刷新，行控件复用。没有每帧扫描全部配方，没有真元，没有占用武器槽或强制购买/手动合成。

## 复现检查

运行 `tools/build-killer-moves.ps1` 打正式包。加 `-Diagnostic -OutputFolder dist/diag-killer-moves-<新编号>` 打诊断包。启动前复制**有有效进行中局**的 JSON 到新 APPDATA；已结束的空 run_state 不能直接调用原版继续接口。每次诊断用独立目录，保留错误日志，防止原版 CrashReporter 因旧错误禁用模组。不要用诊断包覆盖正式目录。

自动检查入口 `tools/killer_probe.gd`，逐项写入隔离目录的 `Brotato/killer-trace.txt`；最终汇总在 `Brotato/logs/godot.log`。诊断图 `Brotato/killer-bar.png`。手动确认完整一局和其他 Mod 组合仍需单独执行。
