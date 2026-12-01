# 《蛊真人》38 流派道痕扩展实施计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.
> **执行约定（已由用户指定）**：按本计划由 Antigravity 统筹校验、本地 Codex CLI（`codex.exe exec`）分批编写实现，并在每批后运行真机回归与端到端探针。

**Goal:** 将《蛊真人》模组流派道痕由 `11` 道扩展至 `38` 道原著核心凡道，实装阵道及全部 `27` 条新增流派的独特机制、`25/50/75/100` 质变与长线 `1000` 痕缩放，并与四支柱（主动主修、无武器自涨熟练度、变化/天/阵互斥调和、炼蛊台/酒虫/经济联动）及分组网格界面全面打通。

**Architecture:** 在 `systems/gu_master/` 拆分出 `path_catalog.gd` 集中管辖 `38` 道元数据与分组；在 `systems/dao_traits/` 下按职责拆出 `state_sync.gd`、`fx.gd`、`runtime.gd` 及三组流派处理器（`group_laws.gd` / `group_elements.gd` / `group_craft.gd`），通过 `extensions/run_data.gd` 钩住 `combine_weapon` 而不触碰 `weapon.gd`/`player.gd`；将商店进店一次性结算统一收敛至 `FangYuanController._on_shop_opened()` 并升级 `ShopApertureUI` 为四大分组网格界面。

**Tech Stack:** Godot 3.7 (GDScript 3.x)、Brotato Mod Loader 6.3.0、PowerShell 隔离真机自动化探针 (`Brotato.exe`)、本地 Codex CLI。

**Spec:** [2026-11-29-canon-dao-paths-expansion-design.md](file:///d:/daima/steam/docs/superpowers/specs/2026-11-29-canon-dao-paths-expansion-design.md)

## Global Constraints

- 严格遵守 Godot 3.7 GDScript 规范：禁止 Godot 4 语法；禁止在 `-> int` 函数内直接 `return max/min/clamp/round/floor/ceil(...)`；禁止内置全局函数名（`ease`、`lerp`、`clamp`、`sign`、`abs`、`min`、`max`、`round`、`floor`、`ceil`、`stepify`、`wrapf`、`range`、`str`、`len`、`sin`、`cos`、`sqrt`、`pow`）作局部或成员变量名。
- 仅对经 `STATE.is_gu_master(player_index)` 判定的角色生效；非方源及原版土豆角色零干扰。
- 严禁使用 `ModLoaderMod.install_script_extension` 挂载 `res://weapons/weapon.gd` 或 `res://entities/units/player/player.gd`。
- 保留 `EXTREME_BODIES` 编号 `1..10` 与对应 `tizhi_path` 不变；保留 `PATHS` 前 `11` 位顺序不变；保留 `compute_multiplier_from_marks(marks, path, conflict_mitigation, grandmaster_boost)` 四参默认语义不变。
- 所有 `RunData.add_stat` 差额写入键必须属于 `player_run_data.gd` `init_stats()` 已验证有效键；非 `stat` 键（`bonus_crit_damage`、`free_rerolls`）直接差额写入 `RunData.get_player_effects(player_index)`。
- 炼道与偷道折价仅写入 `items_price`（禁止双写 `weapons_price`），且合并钳制为 `-30`（`marks.refinement >= 100` 时 `-40`）；保持现行丁等无商店折扣。
- **真元边界**：保留既有武器与正式杀招的现行真元消耗、恢复、枯竭减伤与杀招门槛；新增 27 道与阵道被动特性本身不消耗真元。
- **启修与 1~24 痕熟练度**：无武器流派自第 1 波战后首次进入商店起启修；任何流派经商店刻痕/归流/参悟获痕时同步沉淀 `获痕数 × 0.8` 熟练度，且每次过波结算为所有 `marks >= 1` 的已修流派自动温养 `+4.0` 熟练度。
- **无武器回调伤害隔离**：`DaoTraitsRuntime` 造成的 A/B/C 类特性伤害一律走独立 `deal_trait_damage(...)`（`TakeDamageArgs.new(player_index, null)` 直调 `enemy.take_damage`，禁止复用带武器 Hitbox 的 `GU_COMBAT.hit_enemy`），A 类 `real_dmg` 取不含过量溢出的有效扣血。
- 测试脚本与探针只放在 `tests/integration/dao_paths/`，严禁放进 `mods-unpacked/Local-Starter/`。

## Review Focus

- **旧 11 道存档及波内读档重进商店不重复发奖/加属性**：旧档补齐 38 道及 `applied_stats` / `applied_effects` / `insight_offers` 反哈希后绝不重加属性，读档重进商店不重复触发炼 100 利息、人 50、免费刷新或待发返金（见 Task 1、Task 5 测试）。
- **宝箱、机械零件、残血吃果补满血与波末吸果不误触食/木满血收益**：战斗进行中严格扣除宝箱（`crates_collected_hash`）与机械零件/变异果（`_displayed_consumables_picked_up`）增量且使用吃前一帧血量 `_prev_full_hp` 判定，模组自愈走内部隔离回血（见 Task 4 测试）。
- **共享 `player._hit_protection` 优先队列与波末安全剥离**：按 `luck -> shadow -> bone -> phantom -> 原版` 顺序消费并触发对应单一流派效应，波末/死亡精确剥离未消耗的流派护壁层数而不误扣原版护壁（见 Task 4 测试）。
- **梦道 `DreamStasis` 兼容 `RigidBody2D` 对象池绝不生成僵死幽灵怪**：停滞时同步清零 `_integrate_forces_velocity` / `linear_velocity` / `sleeping = true` 并在定时到期、死亡、离树及清场时无条件恢复原状态（见 Task 4 测试）。
- **单通道 `items_price` 折价钳制与免费刷新即时生效并落盘**：炼+偷总折价严格限制在 `-30 / -40`，进店当下 `shop._free_rerolls` 与刷新按钮立即变免费且存档往返不丢失（见 Task 2、Task 5 测试）。

---

### File Structure 规划

| 文件路径 | 职责 |
| --- | --- |
| `mods-unpacked/Local-Starter/systems/gu_master/path_catalog.gd` (New) | 38 道常数、4 大分组 `PATH_GROUPS`、`ELEMENT_PATHS`、`ALL_STAT_KEYS`、`ALL_EFFECT_KEYS`、基础属性系数与全量双语 `BREAKTHROUGH_EFFECTS`。 |
| `mods-unpacked/Local-Starter/systems/gu_master/state.gd` (Modify) | 接管 38 道 `PATHS`、全量序列化与反哈希迁移、变化/天/阵调和倍率、`trait_power`、`get_runtime_cooldown_rate`、`generate_insight_offers`、`set_main_path`。 |
| `mods-unpacked/Local-Starter/systems/fang_yuan_state.gd` (Modify) | 转发 `GU_STATE` 新增静态接口与 `PATH_CATALOG` 常量。 |
| `mods-unpacked/Local-Starter/systems/cultivation/state.gd` (Modify) | 新增 `main_path_locked` 字段恢复、`add_proficiency(..., allow_auto_main)`、`sync_auto_main_path(cult)`。 |
| `mods-unpacked/Local-Starter/systems/dao_traits/state_sync.gd` (New) | 38 道基础属性与效应差额同步、`items_price` 单通道钳制、`pickup_range` 实时刷新、变化道 `forms` 属性计算。 |
| `mods-unpacked/Local-Starter/systems/killer_moves/database.gd`, `manager.gd`, `parameters.gd` (Modify) | 支持 38 道、`get_path_multiplier_breakdown()` 统一调和、`wisdom 100` 波前 3 次杀招 `× 1.25` 与冷却流速接入。 |
| `mods-unpacked/Local-Starter/paths/water/armor_runtime.gd`, `paths/earth/runtime.gd`, `paths/lightning/runtime.gd` (Modify) | 冷却倒计时乘以 `FANG_STATE.get_runtime_cooldown_rate(player_index)`。 |
| `mods-unpacked/Local-Starter/extensions/run_data.gd` (New) | 扩展 `combine_weapon`，为 `refinement >= 50` 登记升炼返 15 元石（店中即发、战中累计 `pending_combine_refund`）。 |
| `mods-unpacked/Local-Starter/systems/cultivation/refinement.gd`, `refinement_service.gd`, `runtime.gd` (Modify) | 炼道 `marks` 成功率、`>= 1501` 宗师下限 `0.30`、拆解 `+1` 同档材、炼成加炼/食道痕与 `40%` 炼道熟练度、`record_trait_proficiency`、食/偷/宙/宗师战斗联动。 |
| `mods-unpacked/Local-Starter/systems/dao_traits/fx.gd` (New) | 纯 `Node2D._draw()` 轻量矢量 VFX 池（上限 `48`）。 |
| `mods-unpacked/Local-Starter/systems/dao_traits/group_laws.gd`, `group_elements.gd`, `group_craft.gd`, `runtime.gd` (New) | 28 条非武器流派战斗特性运行器、`_protection_queue`、果实/宝箱过滤、`_heal_player_trait()`、`_in_trait_proc`、`DreamStasis`、`EnemyProjectile.stop(true)`、青铜战奴。 |
| `mods-unpacked/Local-Starter/mod_main.gd` (Modify) | `_init()` 安装 `extensions/run_data.gd`；`_ready()` 挂载 `DaoTraitsRuntime`。 |
| `mods-unpacked/Local-Starter/systems/fang_yuan_controller.gd` (Modify) | 收敛商店进店一次性结算（利息、待发返金、人50、梦50/100、天100、食75/100、免费刷新、3 席 `insight_offers`、落盘）。 |
| `mods-unpacked/Local-Starter/systems/cultivation/shop_aperture_ui.gd`, `content/characters/fang_yuan_character_data.gd`, `systems/fang_yuan_run_summary.gd`, `systems/fang_yuan_localization.gd` (Modify) | 四组网格「道痕脉络」、主修切换、3 席机缘参悟、折价显示、保留旧探针兼容成员、角色卡折叠汇总、结算细节、双语字典。 |
| `tests/integration/dao_paths/run.ps1`, `probe.gd` (New) | 隔离实机全量 E2E 验证脚手架与探针。 |

---

### Task 1: 38 道目录、状态持久化与原著调和公式引擎

**Files:**
- Create: `mods-unpacked/Local-Starter/systems/gu_master/path_catalog.gd`
- Modify: `mods-unpacked/Local-Starter/systems/gu_master/state.gd:1-495`
- Modify: `mods-unpacked/Local-Starter/systems/fang_yuan_state.gd:1-116`
- Modify: `mods-unpacked/Local-Starter/systems/cultivation/state.gd:80-165, 378-392`
- Test: `tests/integration/dao_paths/run.ps1`, `tests/integration/dao_paths/probe.gd`

**Interfaces:**
- Consumes: `CultivationState` (`EXTREME_BODIES`, `PROFICIENCY_STAGES`, `compute_xiulian_target`), `Keys.generate_hash`
- Produces:
  - `PathCatalog.PATHS` (`Array` of 38 strings), `PathCatalog.ELEMENT_PATHS` (`11` strings), `PathCatalog.PATH_GROUPS` (`Dictionary`), `PathCatalog.ALL_STAT_KEYS` (`Array`), `PathCatalog.ALL_EFFECT_KEYS` (`Array`), `PathCatalog.BREAKTHROUGH_EFFECTS` (`Dictionary`)
  - `GuMasterState.trait_power(marks: int) -> float`
  - `GuMasterState.get_runtime_cooldown_rate(player_index: int) -> float`
  - `GuMasterState.get_diverse_path_count(player_index: int, state: Dictionary) -> int`
  - `GuMasterState.get_path_harmony_info(player_index: int, path: String, state: Dictionary = {}) -> Dictionary`
  - `GuMasterState.compute_multiplier_from_marks(marks: Dictionary, path: String, conflict_mitigation: float = 0.0, grandmaster_boost: bool = false, harmony_info: Dictionary = {}) -> Dictionary`
  - `GuMasterState.set_main_path(player_index: int, path: String, locked: bool = true) -> bool`
  - `GuMasterState.generate_insight_offers(player_index: int, state: Dictionary) -> Array`
  - `CultivationState.add_proficiency(cult: Dictionary, path: String, amount: float, allow_auto_main: bool = true) -> float`
  - `CultivationState.sync_auto_main_path(cult: Dictionary) -> String`

- [ ] **Step 1: 创建隔离测试脚手架 `tests/integration/dao_paths/run.ps1` 与 Task 1 失败探针 `tests/integration/dao_paths/probe.gd`**

照 `tests/integration/cultivation/run.ps1` 写法建立 `tests/integration/dao_paths/run.ps1`（注入 `probe.gd` 至 `mods-unpacked/Local-Starter/dao-paths-test/probe.gd`，输出 `user://dao-paths-integration.txt`，校验 `godot.log` 无报错、`RESULT failures=0` 与 `MASTER_MUTED True`）。在 `probe.gd` 先写入 Task 1 断言：
- `PATHS.size() == 38` 且前 11 位与原顺序完全一致、`PATH_GROUPS` 4 组覆满 38 道无遗漏重复；
- `compute_multiplier_from_marks({"sword": 250}, "sword").multiplier == 2.0` 与 `compute_multiplier_from_marks({"sword": 100, "flame": 350}, "sword", 0.0, false).multiplier == 0.50` 恒等；
- 变化道模拟（`{"sword": 100, "flame": 150, "transformation": 80}`，传 `harmony_info`）：`net_same` 仍为 `0`（不凭空增伤），`other` 扣减 `min(80, 120) = 80`，`net_other` 降为 `70`；变化道 100 借用主修/最高参照道 `30%` 仅减 `other`；
- 天 50/100（`+0.10/+0.22`）与阵 75/100（`diverse_count >= 3/4` `+0.10/+0.18`，并集含 `formation` 自身）；
- `trait_power(100) == 1.0`, `trait_power(500) == 1.6`, `trait_power(1000) == 2.35`；
- 11 道旧哈希存档序列化/反序列化（含 `insight_offers` 被 `convert_to_hash_array` 转成整型 hash 后还原为字符串数组、`main_path_locked` 保留及取消锁定立即切换至最高熟练度流派、`applied_stats` 全键基线不丢）。

- [ ] **Step 2: 运行测试验证当前失败**

Run: `powershell -ExecutionPolicy Bypass -File tests/integration/dao_paths/run.ps1`
Expected: FAIL（缺少 `path_catalog.gd`、仅 11 道、无新接口）。

- [ ] **Step 3: 实现 `mods-unpacked/Local-Starter/systems/gu_master/path_catalog.gd`**

交由 Codex 按以下契约实现：
- 声明 `PATHS`（38 道，前 11 位锁定原顺序）、`ELEMENT_PATHS`（原 8 道 + `star`, `light`, `moon` 共 11 道）、`PATH_GROUPS`（`combat_weapons` 12、`supreme_laws` 7、`nature_mystic` 13、`craft_command` 6）、`GROUP_NAMES` / `GROUP_NAMES_EN`、`ALL_STAT_KEYS`（全部 21 个已核实 `init_stats()` 键）、`ALL_EFFECT_KEYS`（`["bonus_crit_damage", "free_rerolls"]`）、`BREAKTHROUGH_EFFECTS`（合并既有 10 道及阵道+27 道完整中英双语 25/50/75/100 质变文案）。

- [ ] **Step 4: 更新 `cultivation/state.gd`、`gu_master/state.gd` 与 `fang_yuan_state.gd`**

交由 Codex 按 Spec §3.1、§4.2、§4.3、§4.4、§4.5 实现：
- `cultivation/state.gd`：新增 `main_path_locked: false` 于 `new_cultivation` 及 `restore_cultivation`；`add_proficiency(cult, path, amount, allow_auto_main = true)` 在锁定或 `not allow_auto_main` 时不改 `cult.main_path`；新增 `sync_auto_main_path(cult) -> String`。
- `gu_master/state.gd`：迁移 `PATHS` / `ELEMENT_PATHS` 引用 `PathCatalog`；`_new_state()` 新增 `applied_effects`（含 `ALL_EFFECT_KEYS` 默认 `0`）、`insight_offers: []`、`insight_used_wave: false`、`theft_boss_stolen_wave: -1`、扩展 `applied_stats` 默认全键、`food_kill_counter: 0`、`food_wave_marks: 0`；`_restore_saved_state()` 兼容恢复 `applied_stats`（遍历 `ALL_STAT_KEYS`）、`applied_effects`、`insight_offers`（每项经 `CULTIVATION._known_id(entry, PATHS)` 还原被原版转整型的元素）及前述新增标量字段；更新 `compute_multiplier_from_marks` 接受第 5 参 `harmony_info` 实现变化模拟仅减 `net_other` 及变化 100 借用仅豁免 `other`，新增 `get_diverse_path_count`、`get_path_harmony_info`、`get_runtime_cooldown_rate`（`time>=50 -> +0.12`, `wisdom>=75 -> +0.15`）、`trait_power`（`1.0 + max(0.0, float(marks - 100)) * 0.0015`）、`set_main_path` 与 `generate_insight_offers`（主修、次修/同组、0 痕新道三槽去重）。
- `fang_yuan_state.gd`：补齐全部新增静态转发接口。

- [ ] **Step 5: 运行 `dao_paths` 探针与既有 `cultivation` 回归验证通过**

Run:
- `powershell -ExecutionPolicy Bypass -File tests/integration/dao_paths/run.ps1`
- `powershell -ExecutionPolicy Bypass -File tests/integration/cultivation/run.ps1`
Expected: 均输出 `RESULT failures=0`，`godot.log` 零 `SCRIPT ERROR`。

- [ ] **Step 6: Commit**

```bash
git add mods-unpacked/Local-Starter/systems/gu_master/path_catalog.gd mods-unpacked/Local-Starter/systems/gu_master/state.gd mods-unpacked/Local-Starter/systems/fang_yuan_state.gd mods-unpacked/Local-Starter/systems/cultivation/state.gd tests/integration/dao_paths/
git commit -m "feat: expand dao mark catalog to 38 canon paths with harmony multipliers"
```

---

### Task 2: 38 道基础属性差额同步、杀招统一调和与现有运行时冷却接入

**Files:**
- Create: `mods-unpacked/Local-Starter/systems/dao_traits/state_sync.gd`
- Modify: `mods-unpacked/Local-Starter/systems/gu_master/state.gd` (`_sync_attributes`)
- Modify: `mods-unpacked/Local-Starter/systems/killer_moves/database.gd:4`
- Modify: `mods-unpacked/Local-Starter/systems/killer_moves/manager.gd:206-236`
- Modify: `mods-unpacked/Local-Starter/systems/killer_moves/parameters.gd:13-34`
- Modify: `mods-unpacked/Local-Starter/paths/water/armor_runtime.gd`, `paths/earth/runtime.gd`, `paths/lightning/runtime.gd`
- Test: `tests/integration/dao_paths/probe.gd`

**Interfaces:**
- Consumes: `PathCatalog`, `GuMasterState` (`get_state`, `get_path_multiplier_breakdown`, `get_runtime_cooldown_rate`, `get_diverse_path_count`)
- Produces:
  - `DaoTraitsStateSync.sync_all(player_index: int, state: Dictionary) -> void`
  - `DaoTraitsStateSync.compute_wanted_stats(state: Dictionary) -> Dictionary`
  - `DaoTraitsStateSync.compute_wanted_effects(state: Dictionary) -> Dictionary`
  - `DaoTraitsStateSync.apply_live_pickup_range(player_index: int) -> void`
  - `KillerMoveParameters.calculate(recipe: Dictionary, level: int, marks: Dictionary, stats: Dictionary, dao_attributes: Dictionary, conflict_mitigation: float = 0.0, grandmaster_boost: bool = false, harmony_info: Dictionary = {}) -> Dictionary`

- [ ] **Step 1: 在 `tests/integration/dao_paths/probe.gd` 追加 Task 2 失败断言**

追加断言检查：
- 38 道基础属性差额换算（如 `space 100 -> stat_range +58, pickup_range +50`, `metal 100 -> stat_armor +16, stat_melee_damage +5`, `dark 50 -> bonus_crit_damage +25`, `wisdom 25 -> bonus_crit_damage +15`, `transformation 50` 含 `>=4` 流派时 `max_hp +4, speed +4, melee/ranged/elemental +2`）；
- 单通道 `items_price` 钳制（`refinement 90 + theft 100` 计算：`refinement` `-6 - 6 = -12`，`theft 100` `-8`，共 `-20`；堆到超出上限时严格钳制在 `-30`，`refinement >= 100` 时放宽至 `-40`；且 `weapons_price == 0` 绝不双写）；
- 重复调用 `_sync_attributes` 与模拟读档后调用 `_sync_attributes`，`RunData` 属性及 `bonus_crit_damage` / `free_rerolls` 差额绝不双加；
- `KillerMoveParameters.calculate` 传入变化道/天道 `harmony_info` 后杀招伤害提升；`wisdom 100` 波内前 3 次杀招输出 `× 1.25`，第 4 次恢复 `× 1.0`；
- `get_runtime_cooldown_rate` 在 `time == 50` 返回 `1.12`，在 `time == 50, wisdom == 75` 返回 `1.27`；水/土/雷三运行时仅在 `rate > 1.0` 时加速倒计时。

- [ ] **Step 2: 运行测试验证失败**

Run: `powershell -ExecutionPolicy Bypass -File tests/integration/dao_paths/run.ps1`
Expected: FAIL（缺少 `DaoTraitsStateSync`、未钳制折价、杀招未接入 `harmony_info` 与 `wisdom 100`）。

- [ ] **Step 3: 实现 `mods-unpacked/Local-Starter/systems/dao_traits/state_sync.gd` 并接入 `gu_master/state.gd`**

交由 Codex 按 Spec §3.2、§5 实现：
- `compute_wanted_stats(state)` 与 `compute_wanted_effects(state)` 精确计算 38 道基础属性及 25/50/75/100 永久阶位属性增量（包含炼+偷单通道 `items_price` `-30 / -40` 钳制、变化 25/50 `forms` 属性）；
- `sync_all(player_index, state)` 按 `wanted - previous` 差额调用 `RunData.add_stat`（写 `applied_stats`）与直接增减 `RunData.get_player_effects(player_index)`（写 `applied_effects` 含 `bonus_crit_damage` 与 `free_rerolls`）；若 `pickup_range` 发生变化且在 `Main`，立即调用 `apply_live_pickup_range(player_index)` 遍历存活玩家更新 `_item_attract_area.apply_pickup_range_effect(...)`；
- 在 `gu_master/state.gd._sync_attributes` 委托 `DaoTraitsStateSync.sync_all(player_index, state)`。

- [ ] **Step 4: 更新 `systems/killer_moves/` 与 `paths/water|earth|lightning/`**

交由 Codex 实现：
- `killer_moves/database.gd`：`const GU_STATE` 指向 `gu_master/state.gd`，开放 38 道校验；
- `killer_moves/parameters.gd`：`calculate()` 新增第 8 可选参 `harmony_info: Dictionary = {}` 传给 `GU_STATE.compute_multiplier_from_marks`；
- `killer_moves/manager.gd`：`_parameters()` 构造 `harmony_info = GU_STATE.get_path_harmony_info(index, path)` 并传入；在波内记录 `_wave_casts[index]`，当 `GU_STATE.get_marks(index, "wisdom") >= 100` 且本波第 `1..3` 次释放成功时将杀招最终伤害（`context.native_damage` 或最终参数）按 `× 1.25` 乘法放大；冷却倒计时与 `start()` 应用 `GU_STATE.get_runtime_cooldown_rate(index)`；
- `paths/water/armor_runtime.gd`、`paths/earth/runtime.gd`、`paths/lightning/runtime.gd`：每帧倒计时按 `delta * FANG_STATE.get_runtime_cooldown_rate(index)` 推进。

- [ ] **Step 5: 运行探针与水/土/雷现有回归测试**

Run:
- `powershell -ExecutionPolicy Bypass -File tests/integration/dao_paths/run.ps1`
- `powershell -ExecutionPolicy Bypass -File tests/integration/water/run.ps1`
- `powershell -ExecutionPolicy Bypass -File tests/integration/sword/run.ps1`
- `powershell -ExecutionPolicy Bypass -File tests/integration/lightning/run.ps1`
Expected: 全部 `RESULT failures=0`。

- [ ] **Step 6: Commit**

```bash
git add mods-unpacked/Local-Starter/systems/dao_traits/state_sync.gd mods-unpacked/Local-Starter/systems/gu_master/state.gd mods-unpacked/Local-Starter/systems/killer_moves/ mods-unpacked/Local-Starter/paths/water/armor_runtime.gd mods-unpacked/Local-Starter/paths/earth/runtime.gd mods-unpacked/Local-Starter/paths/lightning/runtime.gd tests/integration/dao_paths/probe.gd
git commit -m "feat: add 38-path attribute sync, killer move harmony, and cooldown acceleration"
```

---

### Task 3: 炼道、食道、偷道、宙道与四支柱修炼/炼蛊深度耦合

**Files:**
- Create: `mods-unpacked/Local-Starter/extensions/run_data.gd`
- Modify: `mods-unpacked/Local-Starter/mod_main.gd:29-32`
- Modify: `mods-unpacked/Local-Starter/systems/cultivation/refinement.gd:51-175, 204-219`
- Modify: `mods-unpacked/Local-Starter/systems/cultivation/refinement_service.gd:52-182`
- Modify: `mods-unpacked/Local-Starter/systems/cultivation/runtime.gd:155-182, 370-405`
- Test: `tests/integration/dao_paths/probe.gd`

**Interfaces:**
- Consumes: `GuMasterState` (`add_marks`, `get_marks`, `get_state`, `is_gu_master`), `CultivationState.add_proficiency`
- Produces:
  - `extensions/run_data.gd`: 继承 `"res://singletons/run_data.gd"`，重写 `combine_weapon(weapon_data, other_weapon, player_index)` 在 `is_gu_master` 且 `marks.refinement >= 50` 时发放或累计 `pending_combine_refund += 15`
  - `CultivationRefinement.compute_success_chance(ref: Dictionary, base_rate: float, luck_stat: int = 0, extra_dao_marks: int = 0) -> float`
  - `CultivationRefinement.get_dismantle_yield(gu_rank: int, refinement_marks: int = 0) -> Dictionary`
  - `CultivationRefinement.get_dao_action_gold(base_gold: int, refinement_marks: int) -> int`
  - `CultivationRefinement.DAO_INSIGHT_RECIPE` (`{"gold": 10, "materials": {"mortal": 1}, "gain": 12, "first_bonus": 8, "first_proficiency": 15.0}`)
  - `CultivationRuntime.record_trait_proficiency(player_index: int, path: String, amount: float, bypass_wave_cap: bool = false) -> float`

- [ ] **Step 1: 在 `tests/integration/dao_paths/probe.gd` 追加 Task 3 失败断言**

追加断言检查：
- 炼道成功率加成：`marks.refinement == 100` 提供 `+0.08`；`marks.refinement >= 75` 且 `cult.refinement.proficiency >= 1501`（宗师）再 `+0.05` 且最低保底下限为 `0.30`（非 `0.25`）；
- 炼道 `75` 拆解 `DISMANTLE_YIELDS`：`< 75` 时 1 转返 `{mortal:1}`，`>= 75` 时 1 转返 `{mortal:2}`、3 转返 `{spirit:3}`、4 转返 `{rare:3}`；
- 炼道 `50` 升炼返 15 元石：商店调用 `RunData.combine_weapon` 立即 `+15` 金；战中调用 `RunData.combine_weapon` 累计 `pending_combine_refund == 15`；炼蛊台 `4→5` 紫晶升炼立即 `+15` 金（`1→4` 不重复发放）；
- 炼蛊台成功加 `+2`（`refinement>=50` 时 `+3`）炼道痕、失败加 `+1` 炼道痕，并按 `40%` 转化增加 `cult.proficiency.refinement`（不改变 `main_path`）；炼成/升炼酒虫额外 `+3` 食道痕；
- 食 `25` 持有酒虫回元增速 `+15%`、宙 `50` 枯竭恢复速度 `+20%`、食 `50` 杀精英/首领额外掉 `+1 mortal` / `+1 spirit`、偷 `100` 杀精英/首领必劫掠 `+18` / `+45` 金且每波首次窃得 `+2` / `+4` 痕；
- `record_trait_proficiency` 受波内 `45.0` 上限锁与 `allow_auto_main = false` 保护，绝不抢夺武器主修。

- [ ] **Step 2: 运行测试验证失败**

Run: `powershell -ExecutionPolicy Bypass -File tests/integration/dao_paths/run.ps1`
Expected: FAIL。

- [ ] **Step 3: 新增 `extensions/run_data.gd` 并在 `mod_main.gd` 安装**

交由 Codex 实现：
- `extensions/run_data.gd` 继承 `"res://singletons/run_data.gd"`，仅重写 `combine_weapon(weapon_data: WeaponData, other_weapon, player_index: int) -> WeaponData`：先 `var result = .combine_weapon(...)`，若 `result != null` 且方源 `marks.refinement >= 50`，在 `Shop` 场景直接 `RunData.add_gold(15, player_index)` 并记回馈提示，在 `Main`/其它场景累加 `cult.refinement.pending_combine_refund += 15`；
- 在 `mod_main.gd._init()` 安装该扩展。

- [ ] **Step 4: 更新 `refinement.gd`、`refinement_service.gd` 与 `cultivation/runtime.gd`**

交由 Codex 按 Spec §4.2、§4.4、§5.3 (#24, #26, #27) 实现：
- `refinement.gd`：新增 `pending_combine_refund: 0` 字段恢复与 `DAO_INSIGHT_RECIPE`；新增 `get_dao_action_gold(base_gold, refinement_marks)`（`>= 100` 返 `ceil(gold * 0.65)`、`>= 50` 返 `ceil(gold * 0.80)`、否则原价，保底 `>= 1`）；`compute_success_chance` 与 `resolve_attempt` 接入炼道 `marks` 与 `proficiency >= 1501` 下限 `0.30`；`get_dismantle_yield(gu_rank, refinement_marks)` 在 `>= 75` 时加同档核心材 `+1`；
- `refinement_service.gd`：`perform_engrave_dao_marks`、`perform_converge_dao_marks` 与新增 `perform_insight_offer(player_index, state, slot_index)` 统一经 `REFINEMENT.get_dao_action_gold(...)` 计价扣费，并在获痕成功时按 `gained × 0.8` 同步沉淀目标流派入门熟练度（`allow_auto_main = false`，补齐 1~24 痕空窗期）；在 `_attempt_refinement` 传入 `marks.refinement`，成功/失败调用 `GU_STATE.add_marks(player_index, "refinement", gain)` 及 `CULTIVATION.add_proficiency(cult, "refinement", prof_gain * 0.4, false)`；在 `perform_refine_liquor` 成功分支 `+3` `food` 痕；在 `perform_refine_weapon` `from_rank == 4`（即 4→5 升炼，不走 `combine_weapon`）成功分支检测 `marks.refinement >= 50` 返还 `15` 金；并在刻痕/归流/参悟成功时同步给予炼道 `40%` 熟练度；
- `cultivation/runtime.gd`：新增 `record_trait_proficiency`（追踪波内 `_trait_proficiency_wave[index][path]` 上限 `45.0`，在 `_end_wave()` 清零）；`_recover_essence` 接入食 25 酒虫 `+15%` 与宙 50 枯竭 `+20%`；`_on_boss_died` 接入食 50 额外掉材与偷 100 必劫金及每波首杀窃痕（通过 `state` 波次标记防重）。

- [ ] **Step 5: 运行探针与既有 `refinement` / `cultivation` 回归验证**

Run:
- `powershell -ExecutionPolicy Bypass -File tests/integration/dao_paths/run.ps1`
- `powershell -ExecutionPolicy Bypass -File tests/integration/refinement/run.ps1`
- `powershell -ExecutionPolicy Bypass -File tests/integration/cultivation/run.ps1`
Expected: 全部 `RESULT failures=0`。

- [ ] **Step 6: Commit**

```bash
git add mods-unpacked/Local-Starter/extensions/run_data.gd mods-unpacked/Local-Starter/mod_main.gd mods-unpacked/Local-Starter/systems/cultivation/refinement.gd mods-unpacked/Local-Starter/systems/cultivation/refinement_service.gd mods-unpacked/Local-Starter/systems/cultivation/runtime.gd tests/integration/dao_paths/probe.gd
git commit -m "feat: connect refinement, food, theft, and time dao paths to cultivation runtime"
```

---

### Task 4A: 特性运行时共用底座 + 样板流派真机验证门禁（先踩实底坑再铺开）

**Files:**
- Create: `mods-unpacked/Local-Starter/systems/dao_traits/fx.gd`
- Create: `mods-unpacked/Local-Starter/systems/dao_traits/runtime.gd`
- Create: `mods-unpacked/Local-Starter/systems/dao_traits/group_laws.gd`（先实装样板：`formation`、`rule 25`、`luck 100`）
- Create: `mods-unpacked/Local-Starter/systems/dao_traits/group_elements.gd`（先实装样板：`bone 25/50`、`dream 100`）
- Create: `mods-unpacked/Local-Starter/systems/dao_traits/group_craft.gd`（先实装样板：`food 25/100`）
- Modify: `mods-unpacked/Local-Starter/mod_main.gd:86-97`
- Test: `tests/integration/dao_paths/probe.gd`

**Interfaces:**
- Consumes: `GuMasterState`, `DaoTraitsStateSync`, `CultivationRuntime.record_trait_proficiency`
- Produces:
  - `DaoTraitsRuntime` (`name = "DaoTraitsRuntime"`):
    - `grant_protection(player_index: int, player, source_path: String, max_for_source: int) -> bool`
    - `consume_protection(player_index: int) -> String`
    - `heal_player_trait(player, amount: int) -> int`
    - `deal_trait_damage(player_index: int, enemy, amount: int, armor_applied: bool, path: String) -> int`（直构造 `TakeDamageArgs.new(player_index, null)` 调 `enemy.take_damage`，绝不走带武器回调的 `GU_COMBAT.hit_enemy`）
    - `notify_trait_crit(player_index: int, enemy, damage: int) -> void`
    - `clear_enemy_projectiles(scene: Main, center: Vector2, radius: float) -> int`
    - `apply_dream_stasis(enemy, duration: float, blast_damage: int, player_index: int) -> void`

- [ ] **Step 1: 在 `tests/integration/dao_paths/probe.gd` 追加 Task 4A 高危技术入口验证探针**

先验证全部 5 类高危技术入口（取得 Steam 真机实证后才允许进入 4B）：
- **A 类实伤口径与无武器回调隔离**：对残血怪（如 10 HP）造成 100 过量伤害，校验律道 `25`（敌方每受玩家 5 次非派生命中，非玩家挨打）按有效实伤而非溢出值追加真伤，且不触发武器回调与无限递归；校验阵道 `75`（B 类）受 `scale_damage` 调控且无二次叠乘；
- **共享 `_hit_protection` 优先队列**：给玩家预置 `1` 层原版护壁，再授予 `bone` 与 `luck` 各 `1` 层；连续受击验证按 `luck`（赐 `+12` 金）→ `bone`（6 根骨刺）→ 原版顺序消耗，波末清理精确剥离未消耗流派层数而不扣原版护壁；
- **果实 vs 宝箱/零件 & 吃前满血过滤**：在 `Main` 中分别模拟开宝箱、半血吃真水果回满、满血吃真水果与模组 `heal_player_trait` 自回血，断言仅有满血吃真水果触发食 100 加最大生命，开宝箱与自回血零误触；
- **梦道 `DreamStasis` 冻结中死亡 → 同实例对象池复用实测**：对小怪施加停滞（断言 `_integrate_forces_velocity == Vector2.ZERO`、`sleeping == true`、`_hitbox.is_disabled() == true`），在冻结期间直接击杀该怪并触发对象池 `respawn()` 复用同一实例，断言复用后 `sleeping == false`、`is_physics_processing() == true`、`_hitbox.is_disabled() == false`；
- **敌方弹幕安全归池**：在 `Main._enemy_projectiles` 放置敌方弹幕并调用 `clear_enemy_projectiles`，断言调用 `stop(true)` 干净归池。

- [ ] **Step 2: 运行测试验证失败**

Run: `powershell -ExecutionPolicy Bypass -File tests/integration/dao_paths/run.ps1`
Expected: FAIL（`DaoTraitsRuntime` 尚不存在）。

- [ ] **Step 3: 实现 `fx.gd`、`runtime.gd` 共用引擎、4A 样板处理器并挂载至 `mod_main.gd`**

交由 Codex 实现：
- `fx.gd`：纯 `Node2D._draw()` 轻量池（上限 `48`，场景退出全清）；
- `runtime.gd`：完整实现场景切场/波末清理、`TempStats` 成对追踪、`_protection_queue`、`fruit_count` 与 `_prev_full_hp`、`_heal_player_trait`、`_in_trait_proc`、`deal_trait_damage`（无武器 Hitbox 回调 + 有效扣血记录）、`DreamStasis`（含冻结死亡/离树/回池恢复）与 `clear_enemy_projectiles`；
- 在 `group_laws.gd` / `group_elements.gd` / `group_craft.gd` 先落定上述样板流派（`formation`、`rule 25`、`luck 100`、`bone 25/50`、`dream 100`、`food 25/100`）并挂载 `DaoTraitsRuntime` 至 `mod_main.gd`。

- [ ] **Step 4: 运行 Steam 真机门禁探针，取得 0 失败实机证据**

Run: `powershell -ExecutionPolicy Bypass -File tests/integration/dao_paths/run.ps1`
Expected: `RESULT failures=0`，`godot.log` 零 `SCRIPT ERROR`。

- [ ] **Step 5: Commit**

```bash
git add mods-unpacked/Local-Starter/systems/dao_traits/ mods-unpacked/Local-Starter/mod_main.gd tests/integration/dao_paths/probe.gd
git commit -m "feat: build dao traits runtime core and verify damage, shield, fruit, and stasis gates"
```

---

### Task 4B: 全量铺开其余 24 条流派机制与矢量 VFX

**Files:**
- Modify: `mods-unpacked/Local-Starter/systems/dao_traits/fx.gd`
- Modify: `mods-unpacked/Local-Starter/systems/dao_traits/group_laws.gd`
- Modify: `mods-unpacked/Local-Starter/systems/dao_traits/group_elements.gd`
- Modify: `mods-unpacked/Local-Starter/systems/dao_traits/group_craft.gd`
- Test: `tests/integration/dao_paths/probe.gd`

**Interfaces:**
- Consumes: Task 4A 已验证的 `DaoTraitsRuntime` 全套公共接口
- Produces: 全部 28 条非武器流派（阵道 + 27 新增流派）完整 `25/50/75/100` 与长线 `trait_power` 实装

- [ ] **Step 1: 在 `tests/integration/dao_paths/probe.gd` 追加其余流派机制与熟练度增长断言**

覆盖：天 25/75、宙 25/75/100（时滞）、宇 50/75/100、运 25/50/75、律 50/75/100（第 10 击 `0.80` 重演）、人 25/75/100、金 25/50/75/100、木 50/75/100、风 25/50/75/100、光 25/50/75/100、暗 25/75/100、气 25/50/75/100、音 25/50/75/100、星 25/50/75/100、云 25/50/75/100、梦 25/75、骨 75/100、刀 25/50/75/100、影 25/50/75/100（替身护壁与反震）、虚 25/50/75/100、月 25/50/75/100、变化 75/100（三变与三攻 45% 拉齐）、奴 25/50/75/100（排除果园 `Garden`，仅计攻击炮台+战奴+魂兽）、智 50/75/100、偷 25/75，以及触发后对应熟练度真实增长。

- [ ] **Step 2: 运行测试验证失败**

Run: `powershell -ExecutionPolicy Bypass -File tests/integration/dao_paths/run.ps1`
Expected: FAIL（新增 24 道尚未铺开）。

- [ ] **Step 3: 交由 Codex 补全 `group_laws.gd`、`group_elements.gd`、`group_craft.gd` 与 `fx.gd`**

严格复用 Task 4A 已实机验证过的 `deal_trait_damage`、`grant_protection`、`heal_player_trait`、`clear_enemy_projectiles`、`apply_dream_stasis` 接口与 Spec §5 数值。

- [ ] **Step 4: 运行全量 `dao_paths` 探针验证全部 28 条流派通过**

Run: `powershell -ExecutionPolicy Bypass -File tests/integration/dao_paths/run.ps1`
Expected: `RESULT failures=0`，`godot.log` 零 `SCRIPT ERROR`。

- [ ] **Step 5: Commit**

```bash
git add mods-unpacked/Local-Starter/systems/dao_traits/ tests/integration/dao_paths/probe.gd
git commit -m "feat: complete combat traits and vector VFX for all 28 non-weapon dao paths"
```

---

### Task 5: 商店结算收敛、分组网格 UI、角色卡折叠与全双语本地化

**Files:**
- Modify: `mods-unpacked/Local-Starter/systems/fang_yuan_controller.gd:113-162`
- Modify: `mods-unpacked/Local-Starter/systems/cultivation/shop_aperture_ui.gd:147-156, 386-458, 660-675`
- Modify: `mods-unpacked/Local-Starter/content/characters/fang_yuan_character_data.gd:55-146`
- Modify: `mods-unpacked/Local-Starter/systems/fang_yuan_run_summary.gd:64-121`
- Modify: `mods-unpacked/Local-Starter/systems/fang_yuan_localization.gd:1-196`
- Test: `tests/integration/dao_paths/probe.gd`

**Interfaces:**
- Consumes: `PathCatalog`, `GuMasterState`, `DaoTraitsStateSync`, `CultivationState`
- Produces:
  - `ShopApertureUI` 新增公开动作：`select_dao_path(path: String) -> void`、`toggle_main_path_lock(path: String = "") -> bool`、`perform_insight_offer(slot_index: int) -> Dictionary`（保留原 `_marks_milestones_label`、`perform_engrave_dao_marks(target_path = "")`、`perform_converge_dao_marks(source_path = "", target_path = "")` 完全兼容）
  - `CharacterData` / `FangYuanRunSummary` 改调 `GU_STATE.get_path_multiplier_breakdown(player_index, path)`

- [ ] **Step 1: 在 `tests/integration/dao_paths/probe.gd` 追加 Task 5 失败断言**

追加断言检查（涵盖 Review Focus 第 1、5 条）：
- 进店结算收敛与幂等防重：入店触发炼 100 利息（封顶 `45`）、补发 `pending_combine_refund`、人 50（`+12` 金 `+1` `stat_max_hp`）、梦 50/100（`+1 / +2` 道痕）、天 100 补最弱非零道 `+2` 痕、食 75 杀敌酿痕、刷新 `3` 席 `insight_offers`、以及炼 `25` & 偷 `50` 免费刷新同步至 `shop._free_rerolls[0] == 2` 且 `set_reroll_button_price(0)` 生效；模拟读档重进同一波商店（`wave <= state.completed_wave`），所有上述数值绝不二次叠加；
- UI 交互与兼容性：`ShopApertureUI` 生成 4 组流派网格按钮共计 `38` 个；点击 `select_dao_path("rule")` 与 `toggle_main_path_lock("rule")` 锁定主修；炼 50/100 时定向刻痕、异道归流与 `perform_insight_offer` 均享受 `8折 / 6.5折`；`0` 痕流派首次参悟直接获 `20` 痕与 `+15.0` 熟练度；保留 `_marks_milestones_label` 与原刻痕/归流接口；
- 角色卡 `dao_lines` / `proficiency_lines` 活跃折叠（含未涉足汇总行）与结算页展示正确；中英文语言下 38 道名称、组名与 `BREAKTHROUGH_EFFECTS` 均非空且无缺译键。

- [ ] **Step 2: 运行测试验证失败**

Run: `powershell -ExecutionPolicy Bypass -File tests/integration/dao_paths/run.ps1`
Expected: FAIL。

- [ ] **Step 3: 更新 `fang_yuan_controller.gd` 收敛商店进店周期结算**

交由 Codex 按 Spec §4.4、§6.1 实现：
- 在 `_on_shop_opened(shop)` 的 `if wave > int(state.completed_wave)` 守卫内依次执行：
  - 食 100 过波修为乘法加成（`× 1.10`）；
  - 为所有当前 `marks >= 1` 的已修流派自动温养 `+4.0` 熟练度（`allow_auto_main = false`，消除 1~24 痕空窗期）；
  - 发放 `pending_combine_refund` 并清零；
  - 食 75 战中杀敌酿痕结算、天 100 补弱道、梦 50/100 解石加痕；
  - 人 50（`+12` 金、`stat_max_hp +1`）；
  - 炼 100 利息（`min(45, int(floor(gold * 0.08)))`）；
  - 刷新 `state.insight_offers = GU_STATE.generate_insight_offers(player_index, state)` 与 `state.insight_used_wave = false`；
  - 同步 `state.marks` 基础属性（`GU_STATE._sync_attributes`）与 `cult` 属性；
  - 同步 `Keys.free_rerolls_hash` 与 `shop._initial_free_rerolls[player_index]` / `shop._free_rerolls[player_index]`，调用 `shop.set_reroll_button_price(player_index)`；
  - 最后调用 `SHOP_APERTURE_UI.save_shop_state(shop)` 一次性完整落盘。

- [ ] **Step 4: 更新 `shop_aperture_ui.gd`、`fang_yuan_character_data.gd`、`fang_yuan_run_summary.gd` 与 `fang_yuan_localization.gd`**

交由 Codex 按 Spec §7 实现：
- `fang_yuan_localization.gd`：注入全 38 道中英名、4 组名、UI 按钮及参悟文本翻译。
- `shop_aperture_ui.gd`：「道痕脉络」页面改为 4 组页签/紧凑网格按钮（每格 `道名 · 痕`，主修高亮），中部展示选中道痕详情卡（保留 `_marks_milestones_label` 显示 `25/50/75/100` 质变及 `trait_power`）、操作栏（「设为主修 / 取消锁定」、「定向刻痕」、「设为归流来源 / 执行异道归流」，统一调用 `REFINEMENT.get_dao_action_gold(...)` 计算与展示折后元石），下部放置 3 席「机缘参悟」按钮（调用 `REFINEMENT_SERVICE.perform_insight_offer(...)`）；同时保留 `perform_engrave_dao_marks` / `perform_converge_dao_marks` 原方法签名。
- `fang_yuan_character_data.gd` & `fang_yuan_run_summary.gd`：`dao_lines()` 与 `proficiency_lines()` 活跃筛选 + 折叠汇总，使用 `GU_STATE.get_path_multiplier_breakdown()`（传入真实调和信息）计算并展示倍率。

- [ ] **Step 5: 运行 `dao_paths` 与全量 `cultivation` / `refinement` 测试**

Run:
- `powershell -ExecutionPolicy Bypass -File tests/integration/dao_paths/run.ps1`
- `powershell -ExecutionPolicy Bypass -File tests/integration/cultivation/run.ps1`
- `powershell -ExecutionPolicy Bypass -File tests/integration/refinement/run.ps1`
Expected: 全部 `RESULT failures=0`。

- [ ] **Step 6: Commit**

```bash
git add mods-unpacked/Local-Starter/systems/fang_yuan_controller.gd mods-unpacked/Local-Starter/systems/cultivation/shop_aperture_ui.gd mods-unpacked/Local-Starter/content/characters/fang_yuan_character_data.gd mods-unpacked/Local-Starter/systems/fang_yuan_run_summary.gd mods-unpacked/Local-Starter/systems/fang_yuan_localization.gd tests/integration/dao_paths/probe.gd
git commit -m "feat: add grouped dao UI, insight offers, shop wave settlement, and localization"
```

---

### Task 6: 全量实机回归门禁、洁净打包与交付验证

**Files:**
- Modify: `docs/dao-mark-system-report-2026-11-27.md`（或新建本次验收报告 `docs/canon-dao-paths-report-2026-11-29.md`）

- [ ] **Step 1: 全量运行全部既有集成回归测试套件**

Run:
```powershell
powershell -ExecutionPolicy Bypass -File tests/integration/dao_paths/run.ps1
powershell -ExecutionPolicy Bypass -File tests/integration/cultivation/run.ps1
powershell -ExecutionPolicy Bypass -File tests/integration/refinement/run.ps1
powershell -ExecutionPolicy Bypass -File tests/integration/water/run.ps1
powershell -ExecutionPolicy Bypass -File tests/integration/sword/run.ps1
powershell -ExecutionPolicy Bypass -File tests/integration/lightning/run.ps1
powershell -ExecutionPolicy Bypass -File tests/integration/shared/run.ps1 -Suite water-path
powershell -ExecutionPolicy Bypass -File tests/integration/shared/run.ps1 -Suite earth-path
powershell -ExecutionPolicy Bypass -File tests/integration/shared/run.ps1 -Suite three-paths
```
Expected: 全部 9 套实机探针均输出 `RESULT failures=0`，所有 `godot*.log` 零 `SCRIPT ERROR` / `Parse Error` / `Failed loading resource`。

- [ ] **Step 2: 打包正式包、启动洁净冒烟检查并核对文件一致性**

Run:
```powershell
powershell -ExecutionPolicy Bypass -File start-local-test.ps1 -BuildOnly
New-Item -ItemType Directory -Force dist/local-play-verify/clean | Out-Null
Copy-Item -LiteralPath dist/local-play/Local-Starter-0.1.0.zip -Destination dist/local-play-verify/clean/Local-Starter-0.1.0.zip -Force
Get-FileHash -Algorithm SHA256 dist/local-play/Local-Starter-0.1.0.zip
powershell -ExecutionPolicy Bypass -File tests/integration/shared/smoke-clean.ps1 -Bundle dist/local-play-verify
```
Expected: `PASS clean startup`，且 `dist/local-play/Local-Starter-0.1.0.zip` 与 `mods-unpacked/Local-Starter` 逐字节一致，无任何测试残留。

- [ ] **Step 3: 撰写交付报告与提交**

记录全部实测命令与实际通过情况、交付包路径及 SHA-256 至 `docs/canon-dao-paths-report-2026-11-29.md` 并 commit。

```bash
git add docs/canon-dao-paths-report-2026-11-29.md
git commit -m "docs: record 38-path dao mark expansion verification report"
```
