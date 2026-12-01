# 《蛊真人》全流派道痕扩展设计文档（38 道原著流派 × 凡转四支柱融合版）

**日期**：2026-11-29  
**定位**：在现行「凡转四支柱（随机开窍・一至五转真元・MC 净道痕纯度与互斥・流派熟练度）」及「五转炼道系统」之上，将流派道痕由 `11` 道扩展至 **`38` 道**《蛊真人》原著核心流派，并为每条流派落定符合原著设定的独特机制、与四支柱闭环联动及分组交互界面。

---

## 1. 设计目标、非目标与边界

### 1.1 设计意图（Why）
当前模组在 [systems/gu_master/state.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/gu_master/state.gd) 中仅纳管 `11` 条流派（力、剑、炎、冰、雷、毒、魂、水、土、血、阵），且存在以下与原著及现行四支柱脱节的断层：
1. 诸多《蛊真人》核心主流派（天、宙、宇、运、律、人、变化、奴、炼、智、食、偷、金、木、风、光、暗、气、音、星、云、梦、骨、刀、影、虚、月等）尚未接入，阵道也仅停留在属性占位，缺少“百道争鸣、各擅胜场”的原著体验。
2. 已有玩法载体（如 [paths/food/register.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/paths/food/register.gd) 已按 `food` 登记酒虫、`systems/cultivation/refinement.gd` 已实装炼道熟练度、`player_run_data.gd` 原生支持炮台与魅惑友军）尚未与对应流派道痕联动。
3. 现行熟练度增长与主修判定（`cult.main_path`）高度依赖武器催动；若无配套武器，新流派既无法在战斗中积攒流派熟练度以化解异道互斥，也无法主动成为“破境 +25 / 精英 +10 / 首领 +25 道痕”的受益主修。
4. 商店「道痕脉络」当前采用单按钮逐一循环切换流派，在 `38` 道规模下操作极其繁琐。

### 1.2 目标（Goals）
1. **38 道原著核心凡道全纳管**：完整保留既有 `10` 条带武器流派（力/剑/炎/冰/雷/毒/魂/水/土/血），补全 **阵道 (`formation`)** 战斗特性，并新增 **27 条原著核心流派**（总计 `38` 道）。
2. **高度还原原著机制**：每条流派不仅映射各自贴合定位的原生属性，还具备专属战斗/经营规则、`25/50/75/100` 四阶质变、以及面向 `1000` 痕上限的长线缩放成长；变化道可“模拟诸道缓解冲突”、天道可“损有余补不足”、炼/食/偷道直接打通经济与炼蛊台。
3. **打通四支柱无武器修炼闭环**：新增「主动锁定主修道」、「流派特性战中/炼蛊自累积熟练度」、「1~24 痕温养/刻痕熟练度补齐」与「商店机缘参悟优惠位」，令任意 `38` 道无需先制作百把武器，自**第 1 波战后首次进入商店起**即可自主启修并修成大师、宗师乃至大宗师。
4. **真元边界明确（保留现行真元，新特性独立不耗真元）**：现有蛊虫武器与正式杀招继续沿用现行四支柱真元消耗、自然恢复、枯竭减伤与杀招门槛（确保既有 `cultivation` 回归 100% 兼容）；新增 27 道及阵道的全部被动/周期特性本身**不消耗真元**（仅 B 类主动伤害经 `FANG_STATE.scale_damage` 结算时自然沿用枯竭修正）。
5. **界面重构与零回归破坏**：将「道痕脉络」升级为四大流派分组网格选择器；同步重构角色卡折叠显示与结算展示；确保既有 `cultivation`、`refinement`、`water`、`sword`、`lightning`、`shared`、`smoke-clean` 等真机回归 0 失败。

### 1.3 非目标与反目标（Non-Goals & Anti-Goals）
- **非目标**：
  - 本阶段不为新增 27 道分别制作 `1~4` 阶独立武器与道具 `.tres` 家族（预留 `WEAPON_PATH_MAP` / `ITEM_PATH_MAP` 即插即用接口，待后续内容扩展）。
  - 严守 **1~5 转凡人阶段**：不做六转升仙、仙窍、天劫灾厄、九转尊者及至尊仙胎“万道零互斥”；同时暂不引入纯后期仙界/仙尊专精流派（如丹道、画道）。
  - 保持现行开窍资质无商店折价（不新增丁等先天折价，避免变动开局经济基线）。
- **反目标**：
  - 绝不对非登记蛊师角色（非古月方源或原版土豆）生效。
  - 绝不使用 `ModLoaderMod.install_script_extension` 挂载 `res://weapons/weapon.gd` 或 `res://entities/units/player/player.gd`（防止 `Brotato.pck` 剥离 `res://tests/partial_doubles/` 引起 `smoke-clean.ps1` 启动资源报错）。
  - 绝不修改现有 `EXTREME_BODIES` 编号 `1..10` 的流派映射与 `compute_multiplier_from_marks(marks, path, conflict_mitigation, grandmaster_boost)` 的四参默认调用结果，保证现有测试探针恒等通过。

---

## 2. 方案对比与选定架构（Approaches）

| 路线 | 方案简述 | 优劣权衡 | 结论 |
| --- | --- | --- | --- |
| **路线 A：38 道全量铺开 + 独有特性与四支柱闭环打通（已选定）** | `PATHS` 扩至 38 道；新增全局特性运行时与矢量 VFX 池；打通主动主修、特性自涨熟练度、变化/天/阵原著互斥调和、炼/食/偷与现行炼蛊/酒虫/经济深度联动；商店「道痕脉络」改成分组网格选择。 | 一次性还原《蛊真人》“百道齐备、机制各异、模拟互斥”的核心风貌，无武器也能完整游玩全部流派；代价是本阶段暂不配齐 27 家族专属武器实体，部分视觉以轻量程序化矢量特效呈现。 | **采用（用户已确认）** |
| **路线 B：按“武器+道具+杀招”成套分批扩充** | 每次仅扩 3~5 个流派，且同步做出 4 阶武器 `.tres`、图标与独立杀招。 | 实体手感和绕身蛊虫完整；但开发周期长、流派种类推进缓慢，短期内难以体现原著多道体系。 | 淘汰 |

---

## 3. 38 流派全集、分组与基础属性映射

### 3.1 `PATHS` 排列与四大分组（`systems/gu_master/path_catalog.gd`）
**硬性兼容约束**：`PATHS` 数组**前 `11` 位顺序必须与现行代码完全一致**（保证旧存档权重平局次序与现有索引兼容）：
`["strength", "sword", "flame", "ice", "lightning", "poison", "soul", "water", "earth", "blood", "formation", "heaven", "time", "space", "luck", "rule", "human", "metal", "wood", "wind", "light", "dark", "qi", "sound", "star", "cloud", "dream", "bone", "blade", "shadow", "phantom", "moon", "transformation", "enslavement", "refinement", "wisdom", "food", "theft"]`

`PATH_GROUPS`（用于商店「道痕脉络」分组网格与 UI 展示）：
1. **`combat_weapons`（兵伐攻杀・12 道）**：
   - 已有 10 道：`strength`（力道）、`sword`（剑道）、`flame`（炎道）、`ice`（冰道）、`lightning`（雷道）、`poison`（毒道）、`soul`（魂道）、`water`（水道）、`earth`（土道）、`blood`（血道）
   - 新增 2 道：`blade`（刀道）、`bone`（骨道）
2. **`supreme_laws`（天地法则・7 道）**：
   - 补全 1 道：`formation`（阵道）
   - 新增 6 道：`heaven`（天道）、`time`（宙道）、`space`（宇道）、`luck`（运道）、`rule`（律道）、`human`（人道）
3. **`nature_mystic`（五行幽微・13 道）**：
   - 新增 13 道：`metal`（金道）、`wood`（木道）、`wind`（风道）、`light`（光道）、`dark`（暗道）、`qi`（气道）、`sound`（音道）、`star`（星道）、`cloud`（云道）、`moon`（月道）、`shadow`（影道）、`phantom`（虚道）、`dream`（梦道）
4. **`craft_command`（御道百艺・6 道）**：
   - 新增 6 道：`transformation`（变化道）、`enslavement`（奴道）、`refinement`（炼道）、`wisdom`（智道）、`food`（食道）、`theft`（偷道）

> **关于月道（`moon`）与月光蛊（`weapon_ri_moon_blade`）的边界**：  
> 为确保现有剑道开局构筑、存档与测试 100% 不受影响，`weapon_ri_moon_blade` 在 `WEAPON_PATH_MAP` 中**继续保持 `"sword"` 归属**；而新增的 `moon`（月道）作为独立道痕运行月相周期体系，并额外对持有 `weapon_ri_moon_blade` 的玩家提供「月刃引月华」双道协同彩蛋。

### 3.2 元素池与原生属性同步契约（`applied_stats` & `applied_effects`）
- **保留原有元素池 `ELEMENT_PATHS`**：`["flame", "ice", "lightning", "poison", "soul", "water", "earth", "blood"]` 保持不变，另将法术/天象系的 **`star`、`light`、`moon`** 纳入 `ELEMENT_PATHS`（默认均为 `0` 痕，故原有 8 道相关数值校验完全不受影响；一旦修习星/光/月道，每 5 痕贡献 `+1 stat_elemental_damage`）。
- **已验证原版 [player_run_data.gd](file:///d:/daima/steam/brotato-project/singletons/player_run_data.gd) 有效键（`ALL_STAT_KEYS`）**：
  - `applied_stats`（经 `RunData.add_stat(Keys.generate_hash(stat), diff, player_index)` 差额写入）：
    `stat_max_hp`, `stat_armor`, `stat_crit_chance`, `stat_luck`, `stat_attack_speed`, `stat_elemental_damage`, `stat_hp_regeneration`, `stat_lifesteal`, `stat_melee_damage`, `stat_percent_damage`, `stat_dodge`, `stat_engineering`, `stat_range`, `stat_ranged_damage`, `stat_speed`, `stat_harvesting`, `xp_gain`, `consumable_heal`, `pickup_range`, `structure_attack_speed`, `items_price`。
  - `applied_effects`（直接差额写入 `RunData.get_player_effects(player_index)` 对应 hash）：
    `bonus_crit_damage`（整数百分比，如 `+25` 即 `crit_damage += 0.25`，已在 [weapon_service.gd](file:///d:/daima/steam/brotato-project/singletons/weapon_service.gd#L270) 核实）。
- **商店折价单通道钳制（不双写 `weapons_price`）**：
  - 核查 [item_service.gd](file:///d:/daima/steam/brotato-project/singletons/item_service.gd#L1019-L1037) 可知，`weapons_price` 与 `items_price` 在原版计算武器价格时会先后相乘，且 `get_recycling_value()` 同样受其影响。
  - **已确认口径**：炼道（`refinement`）与偷道（`theft`）道痕带来的折价**统一且仅写入 `items_price`**（不再重复写入 `weapons_price`），并在 `state_sync` 中将道痕折价总额合并钳制在 **`-30`**（若 `refinement >= 100` 放宽至 **`-40`**）。如此可确保道具和武器的实际最高折扣严格不超过 `30% / 40%`，且避免双重连乘重挫武器回收价。
- **动态吸金半径刷新**：每当 `applied_stats["pickup_range"]` 发生差额变更且当前在 `Main` 场景时，立即遍历对应存活玩家调用 `player._item_attract_area.apply_pickup_range_effect(Utils.get_stat(Keys.pickup_range_hash, player_index))` 实时更新碰撞半径。

---

## 4. 四支柱深度融合与核心机制设计

### 4.1 支柱一兼容与十绝体保护（[systems/cultivation/state.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/cultivation/state.gd)）
- `EXTREME_BODIES`（编号 `1..10`）及其对应的 `tizhi_path` 保持原样不变（确保 [tests/integration/cultivation/probe.gd](file:///d:/daima/steam/tests/integration/cultivation/probe.gd#L68) 的 `forced_tizhi = 5 -> sword` 与老存档 100% 一致）。
- **酒虫道具自然接通食道**：[paths/food/register.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/paths/food/register.gd) 早已以 `"path_id": "food"` 登记 `liquor_worm_1..5` 到 `GU_CATALOG.item_path_map`。当 `PATHS` 加入 `"food"` 后，持有酒虫将自动计入 `get_equipped_path_weights()` 的 `food` 权重。

### 4.2 主动主修锁定与无武器熟练度自积累
1. **主动主修设置（`cult.main_path` + `cult.main_path_locked`）**：
   - 在 `_new_state()` 的 `cultivation` 中新增 `"main_path_locked": false`（默认跟随原有逻辑，由开局十绝或最高熟练度流派自动设置 `main_path`）。
   - 在商店「道痕脉络」页面中，玩家选中任意 `38` 道之一后可点击 **「设为主修 / 取消主修锁定」**（免费，无冷却限制，可随时切换）：
     - 锁定时将 `cult.main_path` 设为目标道并置 `main_path_locked = true`（`add_proficiency()` 期间绝不覆盖锁定的 `main_path`）；
     - 取消锁定时置 `main_path_locked = false`，并**立即执行**一次 `sync_auto_main_path(cult)` 切换至当前熟练度最高（`> 0`）的流派。
   - 如此一来，**破转永久 `+25` 道痕**与**战中击杀精英 `+10` / 首领 `+25` 道痕**便可稳定流入玩家亲手选择的任意无武器流派（如律道、运道、梦道等）。
2. **无武器流派熟练度自积累（[systems/cultivation/runtime.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/cultivation/runtime.gd) + `DaoTraitsRuntime`）**：
   - 扩展 `CULTIVATION.add_proficiency(cult, path, amount, allow_auto_main: bool = true)`：仅当 `not bool(cult.get("main_path_locked", false))` 且 `allow_auto_main == true` 时允许高熟练度自动覆盖 `cult.main_path`。
   - **1~24 痕空窗期熟练度来源（消除启修断层）**：
     - 首次参悟 `0` 痕流派直接获赠 `+20` 痕与 `+15.0` 熟练度（直接迈入「普通」境界）；
     - 任何流派通过商店**定向刻痕、异道归流或机缘参悟**获得道痕时，按 `获痕数 × 0.8` 同步沉淀该道入门熟练度（受转数上限约束、不自动抢主修）；
     - 每渡过一波进入商店结算时，为所有当前已修（`marks >= 1`）的流派自动温养 `+4.0` 点熟练度，确保哪怕处于 `1~24` 痕尚未解锁主动技能的阶段也能稳定推进流派境界。
   - 新增 **`CultivationRuntime.record_trait_proficiency(player_index, path, amount)`**（调用 `add_proficiency(..., false)`，受当前转数上限 `get_proficiency_cap(cult)` 约束，战中被动触发每波每道熟练度增长上限 `45.0` 点以防原地刷满）：
     - **炼道 (`refinement`)**：每次在炼蛊台成功或失败炼蛊（酒虫/舍利/资质/升炼武器）或执行定向刻痕/异道归流/机缘参悟，除提升 `cult.refinement.proficiency` 外，按 `40%` 比例同步计入 `cult.proficiency["refinement"]`（不受战中波内 45.0 限额阻挡）。
     - **食道 (`food`)**：每次真正拾取水果消耗品（`+1.5`）、触发食道75杀敌酿痕（`+3.0`）或携带酒虫完成一波结算（`+8.0`）时，自动计入 `cult.proficiency["food"]`。
     - **奴道 (`enslavement`)**：场上青铜战奴每次撞击（`+0.8`）、或战奴/炮台/魂兽协同效果触发时，同步计入 `cult.proficiency["enslavement"]`。
     - **其余 24 条非武器道及阵道**：只要该流派道痕 `>= 1`（或 `>= 25` 触发质变效果），每次特性触发主动攻击、护盾保护、清弹幕、窃金、降雷或进入状态增益时，均按每次 `+0.8 ~ +2.0` 计入 `cult.proficiency[path]`（节流冷却 `0.35s`，只攒境界与化解互斥，不抢夺武器主修）。

### 4.3 MC 净道痕公式扩展：原著流派调和与互斥规则
保留 [systems/gu_master/state.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/gu_master/state.gd#L272) 中 `compute_multiplier_from_marks(marks: Dictionary, path: String, conflict_mitigation: float = 0.0, grandmaster_boost: bool = false)` 现有四参签名与默认数学行为 **100% 不变**。

在此基础上，为该方法追加可选第 5 参 `harmony_info: Dictionary = {}`，并通过统一辅助入口 `GU_STATE.get_path_multiplier_breakdown(player_index, path)`（同时供武器、非武器特性、角色卡面板与杀招系统调用，彻底消除绕行不一致）计算原著调和：
1. **变化道（`transformation`）「模拟诸道」抵扣（已确认口径：只减惩罚、不凭空增伤）**：
   - 先用原始总他道 `raw_other = max(0, total - target)` 计算纯度增伤基准：`net_same = max(0, target - raw_other)`；
   - 计算异道互斥 `net_other` 时，若 `path != "transformation"` 且 `int(marks.get("transformation", 0)) >= 25`，根据变化道阶位（`25 / 50 / 75 / 100+`）获取模拟上限 `sim_cap = 35 / 70 / 120 / (200 + floor((m - 100) * 0.25))`，从他道扣去变化道痕：`effective_other = max(0, raw_other - min(int(marks.transformation), sim_cap))`，再求 `net_other = max(0, effective_other - target)`。
   - **变化道 `100`「万化归身」借用共鸣**：若 `path == "transformation"` 且 `marks.transformation >= 100`，优先取已选定非变化的 `main_path`（若 `main_path == ""` 或 `main_path == "transformation"`，则取非变化各道中道痕最高者）作为参照道 `ref_path`；将 `borrow = int(floor(int(marks.get(ref_path, 0)) * 0.30))` 从 `raw_other` 中豁免为共鸣（`effective_other = max(0, raw_other - borrow)`，仅降低自身 `net_other` 互斥而不重复叠加至 `target`）。
2. **天道（`heaven`）平衡与阵道（`formation`）大阵调和**：
   - 阵道多样性计数 **`diverse_count` 统计口径（已确认）**：取 **`paths_with_marks_gt_0` 与 `equipped_weapon_or_item_paths` 的并集大小**（**包含 `formation` 自身**，只要其 `marks > 0` 或有对应装备即计入 1 项）。
   - 若 `marks.heaven >= 50`：全局额外提供 `+0.10` 互斥化解；`marks.heaven >= 100` 增至 `+0.22`（绝不越过凡转边界清零互斥）。
   - 若 `marks.formation >= 75` 且 `diverse_count >= 3`：全局额外提供 `+0.10` 互斥化解；`marks.formation >= 100` 且 `diverse_count >= 4` 增至 `+0.18`。
   - 综合化解率 `effective_mitigation = clamp(prof_mitigation + heaven_mit + formation_mit, 0.0, 1.0)`。
3. **跨调用方一致（统一改造）**：
   - [content/characters/fang_yuan_character_data.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/content/characters/fang_yuan_character_data.gd#L110)、[systems/killer_moves/manager.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/killer_moves/manager.gd#L223-235) 与 [systems/killer_moves/parameters.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/killer_moves/parameters.gd#L28) 统一经 `GU_STATE.get_path_multiplier_breakdown(player_index, path)`（或将 `harmony_info` 传给 `PARAMETERS.calculate`），保证人物状态卡、武器面板、非武器特性和杀招享有一致的调和倍率。

### 4.4 道痕获取途径与「道痕脉络」机缘参悟
在保留既有途径（十绝开局 `+120`、大转破境主修 `+25`、精英 `+10` / 首领 `+25`、血颅夺资 `+15 血道`、定向刻痕 `20 金 + 2 凡材 -> +10`、异道归流 `24 金 + 1 凡材 -> 抽至多 15 转 80%`）的前提下，增补三条无弹窗、契合现行节奏的途径：
1. **商店「道痕脉络」机缘参悟位（每波刷新 3 个优惠席位，每波限购 1 次）**：
   - 每次进入商店打开新波次时，为该玩家在 `state.insight_offers` 生成 3 个流派槽位（已去重）：
     - **槽 1（主修深造）**：当前 `main_path`（或已修最高未满道痕）。
     - **槽 2（次修 / 同组相辅）**：另一条已修道痕，或与主修同组且未满的流派。
     - **槽 3（新道机缘）**：随机一条当前 `marks == 0` 的未涉足流派（若全部均已 `>0` 则从随机未满道补充）。
   - 参悟费用仅需 **`10 元石 + 1 凡材`**，使目标流派直接获得 **`+12` 道痕**；若该流派此前为 **`0` 痕（初窥门径）**，额外获赠 **`+8` 启蒙道痕（共 `+20` 痕）** 及 **`+15.0` 熟练度**。
   - **炼道折扣统一口径**：当 **炼道 (`refinement`) 达到 `50 / 100` 痕** 时，**「定向刻痕」、「异道归流」与「机缘参悟」三项元石费用均打 `8` 折 / `6.5` 折**（`max(1, int(ceil(gold * factor)))`）。
2. **新流派自生道痕**：
   - **炼道 `refinement`**：每成功炼成任意物品 1 次（酒虫/舍利/资质/升炼武器），自动 `+2` 炼道道痕（若自身炼道 `>= 50` 则 `+3`）；失败亦沉淀 `+1` 炼道道痕。
   - **食道 `food`**：食道 `75` 痕后，战中每累计击杀 `40` 名敌人，波末为当前主修或随机已修流派额外酿出 `+2` 道痕（单波至多 `+4`）；且每成功炼制/升阶酒虫，自动 `+3` 食道道痕。
   - **偷道 `theft`**：偷道 `100` 痕「偷天换日」——每波首次击杀精英或首领时，额外窃取对方灵蕴，为主修或偷道本身额外夺得 `+2` / `+4` 道痕。
   - **天道 `heaven`**：天道 `100` 痕后，进店结算时自动检测自身所有 `marks > 0` 且未满的流派中最低者，补足 `+2` 点「天意平衡」道痕。
   - **梦道 `dream`**：梦道 `50` 痕后，进店结算时自动挑出一条随机已修或新流派赐予 `+1` 点梦中悟道（`100` 痕升至 `+2` 点）。

### 4.5 长线道痕缩放因子（适配 `MAX_MARKS = 1000`）
- 保持 `BREAKTHROUGHS = [25, 50, 75, 100]` 四个质变门槛，确保玩家在前中期就能体验全部核心机制；
- 超过 `100` 痕直到 `1000` 痕期间，所有非武器特性伤害、护盾厚度或核心数值均引入统一长线系数：
  $$\text{trait\_power}(m) = 1.0 + \max(0.0,\ m - 100) \times 0.0015 \quad (\text{即 } 100\text{ 痕 }1.0\times \to 500\text{ 痕 }1.60\times \to 1000\text{ 痕 }2.35\times)$$

---

## 5. 38 流派完整设定与伤害结算边界

> **伤害与治疗统一契约（已确认口径）**：
> 1. **A 类（基于主攻击实际有效伤害 `real_dmg` 比例追加的衍生伤害）**：包括宇 50（18%）、律 25（35%）、律 50（20%）、暗 25（22%）、光 50（15%）、梦 75（18%）、刀 50（25%）、影 50（20%）、虚 50（20%）、金 100（25%）、智 100（25%）、宇 100（50%）、律 100（80%）。`real_dmg` 统一取**不含过量溢出的有效受击伤害**（钳制不超过目标本次受击前的剩余生命，防止残血怪溢出触发失真爆伤）；因 `real_dmg` 本身已受主武器道痕及真元乘区放大，**A 类均直接按 `real_dmg` 比例计算，绝不再二次套用 `scale_damage()`**；统一通过 `DaoTraitsRuntime.deal_trait_damage(...)`（构造 `TakeDamageArgs.new(player_index, null)` 直呼 `enemy.take_damage`，**绝不复用带武器 Hitbox 回调的 `GU_COMBAT.hit_enemy`**，并置 `_in_trait_proc = true`）发出。
> 2. **B 类（带自身数值公式的主动特性伤害）**：包括阵 75/100、运 75、人 75、金 25、木 50、风 50/100、光 75、气 25、音 25/100、星 25/50/100、骨 50/75、刀 75/100、影 25/75/100、虚 75、月 50/75、奴 25、智 50。**全部统一经 `FANG_STATE.scale_damage(raw, player_index, path)` 结算（吃本道纯度、真元枯竭与互斥减益）**，绝不二次叠乘；统一经无武器回调的 `DaoTraitsRuntime.deal_trait_damage(...)` 发出（按需设置 `armor_applied`）。
> 3. **C 类（免 `scale_damage` 的固定/百分比真实伤害）**：仅包含 **天 75（`round((28 + max_hp * 0.45) * trait_power)`）**、**宙 75（敌最大生命 `2.5% * trait_power`，最终 clamp 于 `[8, 140]`）**、**暗 75（敌已损生命 `12%`，最终 clamp 于 `[15, round(160 * trait_power)]`）** 与 **梦 100（`round((42 + percent_damage) * trait_power)`）**；统一经 `DaoTraitsRuntime.deal_trait_damage(..., false, path)`（`armor_applied = false`）发出。

### 5.1 已有 10 条带武器流派（完整保留，不改动现有突破行为）
- `strength`（力道：`stat_melee_damage ×0.2`）、`sword`（剑道：`stat_ranged_damage ×0.2`）、`flame`（炎道：元素池）、`ice`（冰道：元素池）、`lightning`（雷道：元素池）、`poison`（毒道：元素池）、`soul`（魂道：元素池）、`water`（水道：元素池）、`earth`（土道：元素池）、`blood`（血道：元素池）。

### 5.2 补齐现有占位：阵道（`formation`）
| 道痕阶位 | 机制说明（基础属性：`stat_engineering +floor(marks * 0.2)`；`diverse_count = |union(marks > 0, equipped_paths)|`，含 `formation` 自身） |
| --- | --- |
| **25 初窥** | 「阵眼初立」：`stat_attack_speed +12`；身周常驻旋转青金阵纹光环。 |
| **50 小成** | 「多蛊成阵」：战中 `TempStats` 赋予 `min(18, diverse_count * 3)%` 临时全伤；每 `2.5s` 向身周 `130 px` 脉冲震退贴身敌人。 |
| **75 大成** | 「四象困敌阵」：每 `4.0s` 于最近敌位置铺设持续 `2.0s`、半径 `160 px` 的玄金法阵，每 `0.5s` 施加 `25%` 减速并造成 `round((15 + engineering * 0.8) * trait_power)` B 类阵道伤害；`diverse_count >= 3` 时额外提供 `+10%` 异道互斥化解。 |
| **100 圆满** | 「万象混元大阵」：法阵存在期间每 `0.75s` 降下一道阵雷直劈阵内至多 `4` 敌造成 `round((20 + engineering * 1.1) * trait_power)` B 类阵伤；`diverse_count >= 4` 时异道互斥化解提升至 `+18%`。 |

### 5.3 新增 27 条原著流派详表

#### 组 A：天地法则（6 道）
1. **天道 `heaven`**
   - 基础映射：`stat_max_hp +floor(marks * 0.1)`、`stat_luck +floor(marks * 0.08)`。
   - `25`：「天意垂青」——每波前 `6.0s` `TempStats` `stat_percent_damage +10`、`stat_speed +8`。
   - `50`：「损余补缺」——额外 `stat_armor +2`、`stat_dodge +4`，并获得 `+10%` 全局异道互斥化解。
   - `75`：「凡雷劫罚」——每 `6.5s` 对视野内当前血量最高敌人降下青银天雷，造成 `round((28 + max_hp * 0.45) * trait_power)` C 类真实伤害。
   - `100`：「天道平衡」——全局异道互斥化解升至 `+22%`；进店新波结算时自动为自身非零未满流派中道痕最低者免费补齐 `+2` 道痕（并同步给各非零持修流派提升 `+3.0` 熟练度）。

2. **宙道 `time`**
   - 基础映射：`stat_attack_speed +floor(marks * 0.16)`。
   - `25`：「光阴促流」——额外 `stat_attack_speed +8`；每 `8.0s` 触发 `2.0s`「光阴加速」（`TempStats`: `stat_attack_speed +15`、`stat_speed +15`）。
   - `50`：「延光惜时」——通过 `get_runtime_cooldown_rate()` 为所有关联运行时冷却流速 `+12%`；且真元枯竭恢复计时流速 `+20%`。
   - `75`：「寸阴耗寿」——每 `5.0s` 身周扩散 `210 px` 灰金时间环：范围内敌人减速 `25%` 持续 `3.0s`，并在 `3s` 内每秒扣除 `clamp(round(enemy.max_health * 0.025 * trait_power), 8, 140)` C 类宙道真伤。
   - `100`：「光阴骤急」——光阴加速间隔缩至 `5.5s`，每次激活立即削减全部模组被动冷却 `1.0s`；玩家波内首次血量跌破 `30%` 时触发 `EntityService.slow_enemy_time(0.55, 2.2)` 全场时滞 `2.2s`。

3. **宇道 `space`**
   - 基础映射：`stat_range +floor(marks * 0.4)`、`pickup_range +floor(marks * 0.25)`。
   - `25`：「疆域延展」——额外 `stat_range +18`、`pickup_range +25`。
   - `50`：「远距空间裂隙」——非派生武器命中距离玩家 `> 220 px` 的目标时，追加 `real_dmg * 0.18` A 类无视护甲真伤。
   - `75`：「定仙游闪步」——玩家成功闪避或每 `10.0s` 触发虚空震荡，击退 `150 px` 内敌人并给予 `1.2s` `TempStats` `stat_speed +15`、`stat_dodge +10`。
   - `100`：「宇界折跃」——每发非派生攻击命中时有 `25%` 概率折跃出空间射线，向目标 `135 px` 内最近另一敌造成 `round(real_dmg * 0.50 * min(1.8, trait_power))` A 类伤害。

4. **运道 `luck`**
   - 基础映射：`stat_luck +floor(marks * 0.4)`。
   - `25`：「察运化吉」——每满 `15` 点总幸运转化为 `+2` 临时暴击率（战中 `TempStats` 同步，上限 `+12`）。
   - `50`：「连运聚财」——击杀敌人时 `12%` 概率额外获得 `+1` 金币（每波上限 `20 + wave`）。
   - `75`：「鸿运金光」——暴击触发时（含 `notify_trait_crit`）有 `25%` 概率在敌身炸开金光，造成 `round((15 + luck * 0.7) * trait_power)` B 类运道伤害并有 `15%` 概率通过内部安全回血接口恢复 `1` HP（`0.8s` 节流）。
   - `100`：「鸿运齐天」——入场及每隔 `5.0s` 若当前无鸿运庇护且本波赐金尚未触发，以 `30%` 概率凝聚 `1` 层真实 `player._hit_protection` 并入队列 `"luck"`（在最高优先级抵挡受击后立即赐金 `+12`，每波至多触发 1 次）。

5. **律道 `rule`**
   - 基础映射：`stat_percent_damage +floor(marks * 0.14)`。
   - `25`：「一二定律」——**敌方每累计受到玩家 `5` 次非派生攻击命中**（即玩家命中敌人计数，非玩家挨打），第 `5` 次追加 `round(real_dmg * 0.35 * min(1.8, trait_power))` A 类真实律道裁决并绽放金色律令环。
   - `50`：「强权压制」——非派生攻击当前生命 `> 75%` 的敌人时，附加 `real_dmg * 0.20` A 类真伤。
   - `75`：「规避大忌」——遭遇单次高于自身最大生命 `45%` 的非致死直击时，受击后立即安全回补超出 `45%` 上限部分的差额生命（`8.0s` 冷却）；且战中由原版或模组施加的负向 `TempStats` 削弱在律令刷新周期中强制减半维持。
   - `100`：「律令重演」——每累计 `10` 次玩家主攻击暴击或任意非派生武器命中（均须在 `_in_trait_proc == false` 下计次），在目标原地直接重演一次 `round(real_dmg * 0.80)` A 类无视护甲法则斩击。

6. **人道 `human`**
   - 基础映射：`stat_max_hp +floor(marks * 0.25)`、`stat_harvesting +floor(marks * 0.15)`。
   - `25`：「众志成城」——战中生命低于 `60%` 时进入战意态（`TempStats`: `stat_percent_damage +15`、`stat_attack_speed +12`）。
   - `50`：「人道底蕴」——每通过一波进入商店（由 `completed_wave` 防重），额外赐 `+12` 元石并永久赋予 `stat_max_hp +1`。
   - `75`：「百折不挠」——受到实际伤害后 `2.0s` 内 `TempStats` 赋予 `stat_lifesteal +8`，同时向 `120 px` 内敌人爆发出 `round((14 + max_hp * 0.5) * trait_power)` B 类赤金斗气冲击。
   - `100`：「人道大兴」——生命低于 `35%` 激活绝境不屈：`TempStats` 赋予 `stat_crit_chance +18`、`stat_dodge +12`，且每 `0.5s` 安全自愈 `1` HP。

#### 组 B：五行幽微与兵形（15 道）
7. **金道 `metal`**
   - 基础映射：`stat_armor +floor(marks * 0.14)`、`stat_melee_damage +floor(marks * 0.05)`。
   - `25`：「锋金反震」——受非闪避近战/碰撞伤害时对 `args.from` 反弹 `round((12 + armor * 2.0) * trait_power)` B 类锋金穿刺伤。
   - `50`：「破甲重创」——额外 `stat_armor +2`；攻击精英与首领时附带基于实伤 `18%` 的 A 类无视护甲破甲真伤。
   - `75`：「站定铸甲」——原地停步超 `0.8s` 激活铸甲态（`TempStats`: `stat_armor +6`、`stat_crit_chance +6`），受击金芒扩展为向 `100 px` 内至多 3 敌溅射。
   - `100`：「百炼精金」——战中常驻 `TempStats` `stat_armor +4`；非致死受击后瞬时安全回补 `min(dmg_taken, 3)` HP；全部主武器命中附带 `real_dmg * 0.25` A 类无视护甲真伤。

8. **木道 `wood`**
   - 基础映射：`stat_max_hp +floor(marks * 0.25)`、`stat_hp_regeneration +floor(marks * 0.12)`。
   - `25`：「青木润生」——额外 `consumable_heal +2`、`stat_hp_regeneration +2`。
   - `50`：「藤蔓木灵波」——每 `5.0s` 释放 `150 px` 青绿木灵波，造成 `round((10 + hp_regen * 3.0) * trait_power)` B 类伤害并令敌减速 `20%` `1.5s`。
   - `75`：「草木皆兵」——仅当**真正拾取治疗水果**或触发原版（排除一切模组自回血）的回血时，本波 `TempStats` 临时 `stat_percent_damage +2`（上限 `+24`）；若在**拾取瞬间之前**处于满血状态吃下水果，有 `20%` 概率永久 `stat_max_hp +1`（每波上限 `3`）。
   - `100`：「青帝长春」——战中每 `1.0s` 安全自愈 `1` HP（绝不触发木 75 / 食 100）；遭单次超过当前生命 `30%` 的非致死重击后立即安全回补掉血的 `35%` 并获 `2.0s` `TempStats` `stat_armor +6`（`6.0s` 冷却）。

9. **风道 `wind`**
   - 基础映射：`stat_speed +floor(marks * 0.25)`、`stat_dodge +floor(marks * 0.2)`。
   - `25`：「乘风灵动」——额外 `stat_dodge +5`、`stat_speed +6`；持续移动超 `0.4s` 获 `TempStats` `stat_attack_speed +10`。
   - `50`：「旋风御敌」——每次成功闪避立即刮起 `145 px` 青色烈风：强力击退周围敌人并造成 `round((16 + speed * 0.9) * trait_power)` B 类伤害。
   - `75`：「风势助威」——每拥有 `10` 点总移速，战中实时通过 `TempStats` 给予 `stat_percent_damage +4`（上限 `+28`）。
   - `100`：「八面天风」——移动状态下每 `1.1s` 自动朝最近敌射出穿透青风刃，沿途命中至多 `4` 敌造成 `round((24 + speed * 1.15) * trait_power)` B 类伤害。

10. **光道 `light`**
    - 基础映射：并入 `ELEMENT_PATHS`（每 5 痕 `+1 stat_elemental_damage`）、`stat_attack_speed +floor(marks * 0.15)`。
    - `25`：「圣光晕染」——每 `5.0s` 身周绽放 `170 px` 白金光晕，令范围敌减速 `20%` `1.5s`。
    - `50`：「净光炽伤」——对处于减速或燃烧状态的目标造成非派生命中时，追加 `real_dmg * 0.15` A 类光道净光伤。
    - `75`：「致盲炫辉」——光晕半径扩至 `240 px`，爆发造成 `round((18 + elemental * 0.75) * trait_power)` B 类伤害并令敌 `80%` 强减速 `0.6s`。
    - `100`：「大光明普照」——额外 `stat_crit_chance +8`；光晕冷却降至 `3.5s` 且每次爆发安全恢复玩家 `1` HP（每波上限 `10`）。

11. **暗道 `dark`**
    - 基础映射：`stat_crit_chance +floor(marks * 0.2)`。
    - `25`：「暗影斩杀」——额外 `stat_crit_chance +5`；非派生命中当前生命 `< 40%` 目标触发 `real_dmg * 0.22` A 类真伤。
    - `50`：「幽暗暴戾」——通过 `applied_effects` 永久赋予 `bonus_crit_damage +25`（暴伤倍率 `+0.25`）。
    - `75`：「影蚀爆裂」——每累计击杀 `6` 名敌人蓄满一枚幽暗印记，下次非派生命中引爆目标已损生命的 `12%`（`clamp(loss * 0.12, 15, round(160 * trait_power))` C 类真实影伤）。
    - `100`：「永夜蛰伏」——进波前 `6.0s` 与每次闪避后 `2.0s` 进入幽影态：`TempStats` 临时 `stat_crit_chance +40`、`stat_dodge +15`。

12. **气道 `qi`**
    - 基础映射：`stat_armor +floor(marks * 0.12)`、`stat_max_hp +floor(marks * 0.15)`。
    - `25`：「气墙斥力」——每 `4.0s` 周身荡出 `140 px` 白色气墙波，击退贴身敌人并造成 `round((12 + armor * 1.2) * trait_power)` B 类伤害。
    - `50`：「护体玄气壁」——气壁就绪期间战中常驻 `TempStats` `stat_armor +12`；一旦受到非闪避击中立即震退 `140 px` 内敌人并进入 `5.0s` 气壁重凝冷却。
    - `75`：「气涌加速」——气波每震飞或命中敌人，赋予 `3.0s` `TempStats` `stat_attack_speed +2`（可叠加至 `+20`）。
    - `100`：「浩然一气」——气波半径扩至 `215 px`，爆发同时清除范围内所有敌方飞行投射物（安全调用 `proj.stop(true)` 归还对象池）。

13. **音道 `sound`**
    - 基础映射：`stat_attack_speed +floor(marks * 0.16)`、`stat_range +floor(marks * 0.25)`。
    - `25`：「青金音波」——额外 `stat_attack_speed +8`；敌方每累计受非派生攻击 `8` 次，对最近敌释放青金音波弧造成 `round((16 + elemental * 0.55) * trait_power)` B 类伤害。
    - `50`：「余音绕梁」——音波弧沿途穿透至多 3 名敌人，附带 `0.35s` `65%` 强力回响停顿减速。
    - `75`：「战歌共鸣」——每次吹奏音波后的 `3.0s` 内，`TempStats` 赋予 `stat_percent_damage +12`、`stat_speed +8`。
    - `100`：「天地神韵」——每第 `3` 次音波转为 `285 px` 半径全场大音潮，震撼波及至多 `12` 名敌人造成 `round((38 + elemental * 1.05) * trait_power)` B 类伤害。

14. **星道 `star`**
    - 基础映射：并入 `ELEMENT_PATHS`（每 5 痕 `+1 stat_elemental_damage`）、`stat_crit_chance +floor(marks * 0.08)`。
    - `25`：「天外星芒」——每 `3.5s` 召下一束青银星芒劈击 `380 px` 内随机敌，造成 `round((15 + elemental * 0.65) * trait_power)` B 类伤害。
    - `50`：「星标引爆」——被星芒击中的敌人挂上 `4.0s`「星标」，任意非派生攻击击中有星标目标额外追加 `round(12 * trait_power)` B 类星屑爆裂伤。
    - `75`：「三星连珠」——单轮星芒同时落向 `3` 个不同目标；击杀挂星标敌人立刻返还 `1.0s` 星芒冷却。
    - `100`：「周天星陨」——每 `9.0s` 于最密集敌群中心砸落半径 `165 px` 巨型星柱，造成 `round((48 + elemental * 1.35) * trait_power)` B 类高额范围伤害。

15. **云道 `cloud`**
    - 基础映射：`stat_dodge +floor(marks * 0.25)`。
    - `25`：「踏云留雾」——额外 `stat_dodge +6`；移动中每 `3.0s` 在脚下留下持续 `3.5s`、半径 `115 px` 青白云迹，踏入敌减速 `22%`。
    - `50`：「云气化伤」——战中常驻 `TempStats` `stat_armor +4` 并在非致死受击后安全回补掉血 `8%`；成功闪避安全恢复 `1` HP（`3.0s` 冷却）。
    - `75`：「青云直上」——连续 `3.0s` 未受到有效伤害进入踏云态（`TempStats`: `stat_speed +15`、`stat_percent_damage +12`）。
    - `100`：「九重云障」——遭单次 `> 25%` 生命重击立刻散出 `185 px` 大云障：清除周边敌方弹幕（`proj.stop(true)`）并令敌重度缓速 `45%` `2.5s`（`8.0s` 冷却）。

16. **梦道 `dream`**
    - 基础映射：`stat_percent_damage +floor(marks * 0.15)`、`stat_luck +floor(marks * 0.2)`。
    - `25`：「浅梦迷离」——每 `4.0s` 使附近随机 `2` 名敌人陷入紫金梦境（降速 `50%` 持续 `1.5s`）。
    - `50`：「梦境解石」——进店新波结算时，梦道自动挑选一门随机未满 `1000` 流派额外赐予 `+1` 道痕（`100` 痕升至 `+2` 痕）。
    - `75`：「梦刺真实」——处于梦境影响下的敌人每次受非派生攻击，追加 `real_dmg * 0.18` A 类无视护甲梦刺真伤。
    - `100`：「红尘大梦」——每 `9.0s` 张开半径 `260 px` 紫金梦域：使域内普通敌暂入 `DreamStasis`（`1.3s`，首领/精英 `0.65s`），并清除域内敌方弹幕（`proj.stop(true)`）；域散爆发出 `round((42 + percent_damage) * trait_power)` C 类真实梦伤。

17. **骨道 `bone`**
    - 基础映射：`stat_armor +floor(marks * 0.14)`、`stat_melee_damage +floor(marks * 0.05)`。
    - `25`：「白骨盾」——每击杀 `15` 名敌人凝聚 `1` 层真实 `player._hit_protection` 并入队列 `"bone"`（自身最多同时持有 `2` 层）。
    - `50`：「骨刺反击」——消耗 `"bone"` 护壁免疫受击时，向四周放射 `6` 根穿刺骨刺造成 `round((18 + armor * 2.0) * trait_power)` B 类伤害。
    - `75`：「白骨枪林」——每 `5.0s` 向前后双方向连射穿刺白骨枪造成 `round((26 + melee_damage * 1.1) * trait_power)` B 类伤害。
    - `100`：「万骨魔躯」——骨盾保有上限扩至 `4` 层；只要持有 `>= 1` 层骨盾，战中 `TempStats` 附加 `stat_crit_chance +10`、`stat_lifesteal +3`。

18. **刀道 `blade`**
    - 基础映射：`stat_melee_damage +floor(marks * 0.18)`、`stat_percent_damage +floor(marks * 0.1)`。
    - `25`：「蓄刀聚势」——每次非派生武器命中或击杀积累 `1` 层刀势（至多 `10` 层，`3.5s` 未涨即衰减），每层 `TempStats` 提供 `stat_melee_damage +1` 与 `stat_attack_speed +2`。
    - `50`：「劈甲裂伤」——非派生攻击暴击时附带 `real_dmg * 0.25` A 类无视护甲裂伤；击中精英/首领额外赋予 `1.5s` 破甲易伤（期间受非派生击打再加 `12%` 裂伤）。
    - `75`：「血刃断虹」——每第 `6` 次非派生命中向前方顺劈出 `165 px` 赤银刀芒，对扇形区内至多 `6` 敌造成 `round((26 + melee_damage * 1.25) * trait_power)` B 类伤害。
    - `100`：「刀意凌霄」——刀势上限提至 `18` 层，满层时下次暴击或刀芒斩杀立刻刷新刀芒计数并引发 `130 px` 环形刀气爆（B 类等值伤害）。

19. **影道 `shadow`**
    - 基础映射：`stat_dodge +floor(marks * 0.16)`、`stat_speed +floor(marks * 0.12)`。
    - `25`：「影随形」——每 `4.5s` 在玩家身后留下一枚滞留 `2.5s` 的黑影，靠近黑影的敌人被影刺击中造成 `round((14 + speed * 0.5) * trait_power)` B 类伤害并降速 `20%`。
    - `50`：「背刺潜袭」——敌人背对玩家（或处于减速/停滞状态）时，玩家对其非派生命中额外追加 `real_dmg * 0.20` A 类真伤。
    - `75`：「无双影袭」——每次成功闪避或在黑影附近击杀敌人时，召唤一道高速掠影扑杀周围最近敌人造成 `round((24 + percent_damage) * trait_power)` B 类伤害。
    - `100`：「分影代劫」（**已定型替代原不可行伤前拦截**）——进波即预备 `1` 层真实「黑影替身」（入 `_hit_protection` 队列 `"shadow"`），此后每 `18.0s` 或玩家血量首次跌破 `50%` 时（且当前无黑影替身时）再凝聚 `1` 层（每波至多凝聚 `2` 次）；一旦消耗 `"shadow"` 免除受击，立即在原位引爆 `150 px` 黑影反震造成 `round((32 + speed * 0.9) * trait_power)` B 类影伤并强力击退。

20. **虚道 `phantom`**
    - 基础映射：`stat_dodge +floor(marks * 0.18)`、`stat_range +floor(marks * 0.2)`。
    - `25`：「由实化虚」——每 `8.0s` 进入 `2.0s`「虚化态」（`TempStats`：`stat_dodge +15`、`stat_speed +12`），角色半透明灵光轮廓。
    - `50`：「透甲虚击」——虚化期间及之后 `2s` 内，玩家非派生命中敌人附加 `real_dmg * 0.20` A 类无视护甲真伤。
    - `75`：「穿身散灵」——虚化状态下掠过或贴身接触敌人的瞬间，令半径 `85 px` 内敌人受到 `round((18 + max_hp * 0.4) * trait_power)` B 类虚震伤害（每敌 `0.8s` 节流）。
    - `100`：「虚实莫测」——每次退出虚化态或血量低于 `40%` 时有 `40%` 概率凝出 `1` 层相位虚护（并入 `_hit_protection` 队列 `"phantom"`，`12.0s` 冷却）。

21. **月道 `moon`**
    - 基础映射：并入 `ELEMENT_PATHS`（每 5 痕 `+1 stat_elemental_damage`）、`stat_ranged_damage +floor(marks * 0.1)`。
    - `25`：「月相初轮」——战中呈 `12s` 周期轮转「新月（`0~4s` 移速 `+10%`）→ 弦月（`4~8s` 暴击 `+8%`）→ 满月（`8~12s` 全伤 `+15%`）」（经 `TempStats` 动态切换）。
    - `50`：「月华清辉」——踏入「满月」阶段瞬间向周身 `220 px` 绽放青蓝月环，击退并造成 `round((20 + elemental * 0.8) * trait_power)` B 类月道伤害。
    - `75`：「月影重刃」——弦月与满月阶段中，每累计 `4` 次非派生攻击向最近敌飞出一记青蓝月牙斩造成 `round((22 + elemental * 0.9 + ranged * 0.6) * trait_power)` B 类穿透伤害。
    - `100`：「古月同辉」——若同时装备任意阶位月光蛊（`weapon_ri_moon_blade`），满月降临时额外向四周齐射 `4` 道月华弯月刃；且每 `10` 点月道在月道触发齐射时额外按 `weapon_ri_moon_blade` 协同增幅（不改动既有剑道测试断言）。

#### 组 C：御道与百艺（6 道）
22. **变化道 `transformation`**
    - 基础映射：`stat_percent_damage +floor(marks * 0.12)`；统计当前所有 `marks >= 10` 的不同流派数量记为 `forms`。
    - `25`：「化形强身」——每有 `1` 种 `>= 10` 痕流派，`stat_max_hp +1`、`stat_speed +1`（经 `state_sync` 差额写入 `applied_stats`）；并解锁「变化模拟」：计算他道冲突时至多抵扣 `35` 点变化道痕不计互斥（不增 `net_same`）。
    - `50`：「诸道兼通」——每 `2` 种 `>= 10` 痕流派，额外赋予 `stat_melee_damage +1`、`stat_ranged_damage +1`、`stat_elemental_damage +1`；变化模拟抵扣上限升至 `70` 点。
    - `75`：「蛮荒三变」——战中每 `6.0s` 轮换兽化态：`熊罴（stat_armor +8）` → `猎豹（stat_attack_speed +15）` → `神隼（stat_dodge +10）`；模拟抵扣上限升至 `120` 点。
    - `100`：「万化归身」——三大兽化态同时常驻生效；战中自动将近战/远程/元素三项属性中低于最高项 `45%` 者通过 `TempStats` 动态补齐至最高项的 `45%`；模拟抵扣上限升至 `200 + floor((marks - 100) * 0.25)`，变化道自身计算互斥时可豁免主修/最高参照道 `30%` 痕数不计冲突。

23. **奴道 `enslavement`**
    - 基础映射：`stat_engineering +floor(marks * 0.25)`。
    - **友军与造物口径（已确认）**：仅统计玩家所属的**攻击型炮台（在 `scene._entity_spawner.structures` 中属于当前玩家且含攻击行为的炮台，排除果园/地雷等非持续战斗造物）**、青铜战奴与魂道魅惑友军。
    - `25`：「御兽训奴」——永久 `structure_attack_speed +15`；入场自动召唤 `1` 具青铜战奴协同游走索敌，每 `0.7s` 冲撞最近敌造成 `round((15 + engineering * 0.85) * trait_power)` B 类奴道伤害。
    - `50`：「百战护主」——只要场上存在上述任意活跃友军/炮台/战奴，玩家战中常驻 `TempStats` `stat_armor +5`，且非致死受击后安全回补掉血 `12%`。
    - `75`：「千军御敌」——战奴编制增至 `3` 具；任意战奴、攻击炮台或魂兽命中敌方时有 `10%` 概率安全恢复玩家 `1` HP（`1.0s` 节流）。
    - `100`：「百兽统领」——场上每存在 `1` 只活跃友军（战奴 + 魂兽 + 攻击炮台），战中 `TempStats` 全伤 `+3`（封顶 `+30`）；每 `10s` 令全部战奴狂暴 `3.0s`（撞击冷却减半）。

24. **炼道 `refinement`**
    - 基础映射：`items_price -floor(marks / 15)`（单独写 `items_price`，与偷道合算后钳制至 `-30 / -40`）；**炼蛊赋能**：每 `25` 痕在炼蛊台额外提供 `+2%` 成功率（上限 `+12%`）。
    - `25`：「百炼精研」——额外 `items_price -6`（纳入钳制），每次进店新波由 `FangYuanController` 补充 `1` 次免费刷新。
    - `50`：「炼蛊回馈」——无论通过原版商店买同名合成、战中宝箱/升级合成（通过新增轻量 `extensions/run_data.gd` 挂钩 `combine_weapon`），还是炼蛊台 `1→5` 转升炼成功，均返还 **`15` 元石**（战中升炼计入 `pending_combine_refund`，进店补发）；「定向刻痕 / 异道归流 / 机缘参悟」元石消耗打 **`8` 折**。
    - `75`：「拆解增盈」——炼蛊台拆解蛊虫时在 `DISMANTLE_YIELDS` 基础上**额外返还 `+1` 份同转数核心材料**（1~2 转 `+1 mortal`，3 转 `+1 spirit`，4~5 转 `+1 rare`）；且当 **炼蛊台熟练度 `cult.refinement.proficiency >= 1501`（达到宗师及以上）** 时，额外 `+5%` 成功率并将 `compute_success_chance()` 下限由 `0.25` 稳固抬高至 `0.30`。
    - `100`：「天元宝鼎」——道痕折价钳制放宽至 `-40`；每次进入商店新波发放已有金币 `8%` 理财利息（单波上限 `+45` 元石）；「定向刻痕 / 异道归流 / 机缘参悟」元石消耗打 **`6.5` 折**。

25. **智道 `wisdom`**
    - 基础映射：`stat_crit_chance +floor(marks * 0.15)`、`xp_gain +floor(marks * 0.4)`。
    - `25`：「念如星河」——额外 `xp_gain +15`、`bonus_crit_damage +15`（`applied_effects`）。
    - `50`：「灵犀升级震」——每次角色升级（轮询 `RunData.players_data[i].current_level` 增量），引发 `200 px` 青蓝星念震波造成 `round((25 + wave * 3) * trait_power)` B 类伤害并获 `+8` 元石。
    - `75`：「百念齐思」——借 `get_runtime_cooldown_rate()` 为所有模组被动/阵法及杀招冷却流速再提速 `+15%`（与宙 50 线性相加）；触发暴击时缩减 `DaoTraitsRuntime` 周期计时 `0.4s`（`0.25s` 节流）。
    - `100`：「算无遗策」——每波前 `3` 次杀招释放最终伤害按 **`× 1.25` 乘法放大**（在 [systems/killer_moves/manager.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/killer_moves/manager.gd) 统计波内释放次数）；每 `4.0s` 标注 1 名精英或最高血敌「天机破绽」（`4s` 内对其非派生命中追加 `real_dmg * 0.25` A 类真伤）。

26. **食道 `food`**
    - 基础映射：`stat_max_hp +floor(marks * 0.25)`、`consumable_heal +floor(marks / 25)`。
    - `25`：「甘露饮酿」——额外 `consumable_heal +2`；战斗中真正拾取治疗水果时，`25%` 概率额外获 `+2` 元石；并令所携带酒虫的自然回元速率额外 `+15%`。
    - `50`：「以食养窍」——击败精英/首领额外多掉落 `1` 份凡/灵材（精英 `+1 mortal`、首领 `+1 spirit`），且每次成功炼制/升炼酒虫同步获得 `+3` 食道道痕。
    - `75`：「杀伐酿痕」——战中每击杀 `40` 名敌人，波末进店结算时为当前主修或已修流派额外沉淀 `+2` 道痕（单波至多 `+4`）。
    - `100`：「饕餮吞天」——战中在**拾前处于满血状态**下吃下治疗水果时，永久获得 `stat_max_hp +1`（每波上限 `5`）；并使过波真元自然沉淀额外按 **`× 1.10` 乘法放大**。

27. **偷道 `theft`**
    - 基础映射：`stat_harvesting +floor(marks * 0.35)`、`pickup_range +floor(marks / 25) * 20`。
    - `25`：「探囊取物」——非派生暴击击杀或命中精英时有 `12%` 概率直接盗得 `+1` 元石（单波上限 `20 + wave * 2`）。
    - `50`：「顺手牵羊」——额外 `stat_harvesting +8`，进店新波由 `FangYuanController` 补充 `1` 次免费刷新。
    - `75`：「盗力窃速」——每 `4.0s` 窃取最近 `280 px` 内敌人精力：使敌减速 `20%` `2.0s`，自身 `TempStats` 本波临时 `stat_percent_damage +4`（上限 `+24`）。
    - `100`：「偷天换日」——额外 `items_price -8`（纳入 `-30 / -40` 总钳制）；击杀精英或首领必额外劫掠 `18 / 45` 元石，且**每波首次击杀精英/首领额外窃得 `2 / 4` 点道痕**（汇入主修或偷道）。

---

## 6. 技术架构、防卡顿契约与兼容细节

### 6.1 模块拆分规划
- [systems/gu_master/path_catalog.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/gu_master/path_catalog.gd)（新建）：38 道元数据、4 大分组、`ALL_STAT_KEYS` 与双语 `BREAKTHROUGH_EFFECTS`。
- [systems/gu_master/state.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/gu_master/state.gd)：升级 `PATHS`（38 道）与 `ELEMENT_PATHS`；升级 `_restore_saved_state()` 精确反序列化全动态 `applied_stats`、`applied_effects`、`insight_offers`（含数组字符串 `Keys.generate_hash` 还原）、`main_path_locked`、`pending_combine_refund`；提供 `get_path_multiplier_breakdown()`（含变化/天/阵调和）、`get_runtime_cooldown_rate(player_index)`、`trait_power(marks)`。
- [systems/dao_traits/state_sync.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/dao_traits/state_sync.gd)（新建）：全量差额同步（含 `items_price` 单通道钳制、`bonus_crit_damage` 写入 `applied_effects`、变化道形态计算）。
- [systems/dao_traits/runtime.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/dao_traits/runtime.gd)（新建）：挂载于 [mod_main.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/mod_main.gd)（`DaoTraitsRuntime`），管理周期计时（受 `get_runtime_cooldown_rate()` 加速及宙 100 瞬削）、`_protection_queue` 护壁队列、水果/宝箱精确增量过滤、`_heal_player_trait()` 隔离回血、`_in_trait_proc` 重入守卫、安全 `DreamStasis` 停滞与复原、青铜战奴管理及被动熟练度积累。
- [systems/dao_traits/fx.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/dao_traits/fx.gd)（新建）：纯程序化 `Node2D._draw()` 短生命周期 VFX 池（上限 `<= 48`，无外部未导入图片依赖、无非凸填充）。
- [extensions/run_data.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/extensions/run_data.gd)（新建轻量扩展，安全挂载 `res://singletons/run_data.gd`，不碰 `weapon.gd`/`player.gd`）：钩住 `combine_weapon`，为炼道 `50` 登记升炼返金；与 `refinement_service.gd` 协同去重（4→5 紫晶升炼直调计入）。
- [systems/fang_yuan_controller.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/fang_yuan_controller.gd)：作为唯一商店进店一次性结算枢纽（`if wave > int(state.completed_wave)` 守卫内统一发放炼 100 利息、炼 50 待补发返金、人 50、梦 50/100 解石、天 100 补弱道、食 75 酿痕、免费刷新写入 `Keys.free_rerolls_hash` 与 `shop._free_rerolls` / `_initial_free_rerolls`、刷新 3 席 `insight_offers` 并调用 `save_shop_state(shop)` 落盘）。
- [systems/cultivation/shop_aperture_ui.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/cultivation/shop_aperture_ui.gd)、[content/characters/fang_yuan_character_data.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/content/characters/fang_yuan_character_data.gd)、[systems/fang_yuan_run_summary.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/fang_yuan_run_summary.gd)、[systems/fang_yuan_localization.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/fang_yuan_localization.gd)：分组网格 UI（保留 `_marks_milestones_label` 与 `perform_engrave_dao_marks`/`perform_converge_dao_marks` 签名兼容旧测试）、角色卡折叠汇总、结算页详情与双语补全。
- [systems/killer_moves/database.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/killer_moves/database.gd)、[manager.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/killer_moves/manager.gd)、[parameters.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/killer_moves/parameters.gd)、[paths/water/armor_runtime.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/paths/water/armor_runtime.gd)、[paths/earth/runtime.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/paths/earth/runtime.gd)、[paths/lightning/runtime.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/paths/lightning/runtime.gd)：接入 `GU_STATE.PATHS`（38 道）、统一调和倍率、`wisdom 100` 波前 3 次杀招 `× 1.25` 及 `get_runtime_cooldown_rate()`（`time < 50 and wisdom < 75` 时恒返回 `1.0`，老回归 0 干扰）。
- [systems/cultivation/refinement.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/cultivation/refinement.gd) & [refinement_service.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/cultivation/refinement_service.gd)：接入炼道 `marks` 额外成功率、宗师下限 `0.30`、拆解 `+1` 同档材料、炼成加炼道/食道道痕及 `40%` 炼道熟练度转化。

### 6.2 关键防坑与引擎底层安全契约
1. **共享 `_hit_protection` 优先队列与隔离回吐**：
   - `DaoTraitsRuntime` 仅用内部数组 `_protection_queue[i]` 追踪由流派加进 `player._hit_protection` 的层数；
   - `took_damage` 触发 `is_protected == true` 时严格按优先顺序 **`["luck", "shadow", "bone", "phantom"]`** 找队内现存最前一条来源消费并触发对应收益；队列为空则视为原版道具护壁消耗；
   - `end_of_wave` / `cleaning_up` / `player.dead` 时，从有效 `player._hit_protection` 中扣除队列中仍剩余的层数（`max(0, _hit_protection - queue.size())`）并清空队列。
2. **果实与宝箱/机械零件精准过滤（不盲扫计数）**：
   - 每帧先判定：在 `not _wave_ended and not scene._cleaning_up` 内对比 `consumables_picked_up_this_run` 增量 `delta_c`、宝箱增量 `delta_box`（`Keys.crates_collected_hash`）与变异果/机械零件增量 `delta_mf`（`scene._displayed_consumables_picked_up[i].size()`）；真正水果数 `fruit_count = max(0, delta_c - delta_box - delta_mf)`，并以**上一帧记录的 `_prev_full_hp[i]`** 判定食 100 与木 75 的满血条件。
3. **梦道 `DreamStasis` 兼容 `RigidBody2D` 对象池**：
   - 停滞敌方时同时冻结：`_enemy.set_physics_process(false)`、`_enemy._hitbox.disable()`、`_enemy._prevent_contact_damage = true`、`_enemy._integrate_forces_velocity = Vector2.ZERO`、`linear_velocity = Vector2.ZERO`、`_enemy.sleeping = true`、暂停 `_animation_player`；
   - 注册恢复回调于定时器到期、`enemy.died`、`enemy.tree_exiting` 及场景退出清理处，还原全部标志与 `sleeping = false`，彻底消除池复用出僵死怪的隐患。
4. **重入守卫与弹幕回收**：
   - 所有派生/特性伤害在 `_in_trait_proc = true` 内完成；所有模组自愈走 `_heal_player_trait()`；
   - 气 100 / 云 100 / 梦 100 清弹幕时遍历 `scene._enemy_projectiles.get_children()`，对带 `stop` 方法的节点调用 `proj.stop(true)` 安全回池。
5. **GDScript 3.7 类型安全红线**：
   - 严禁 `-> int` 内直接返回 `max/min/clamp/round/floor/ceil(...)`；禁用内置函数名作变量名。

---

## 7. 界面与文本呈现规范

1. **商店「道痕脉络」页面重构（[systems/cultivation/shop_aperture_ui.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/cultivation/shop_aperture_ui.gd)）**：
   - 上部：**四组分类页签 / 紧凑流派按钮网格**（每格显示 `流派名 · 道痕`，主修高亮标记）。
   - 中部：**选中流派详览卡**——实时道痕 / 1000、净道痕倍率与变化/天/阵减免拆解、熟练度境界、25/50/75/100 质变状态与当前 `trait_power` 倍率；操作栏提供 **「设为主修 / 取消锁定」**、**「定向刻痕」**、**「设为归流来源 / 执行异道归流」**（同时保留 `_marks_milestones_label` 与原方法签名以兼容既有探针）。
   - 下部：**「机缘参悟（每波 3 席，限择 1）」**——展示 3 个半价悟道按钮。
2. **角色悬浮追踪卡与结算页**：
   - [content/characters/fang_yuan_character_data.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/content/characters/fang_yuan_character_data.gd)：`dao_lines()` 与 `proficiency_lines()` 仅列出活跃流派（`marks > 0`、`proficiency > 0`、`main_path` 或有装备权重），其余汇总为 `其余 N 道：0 痕`。
   - [systems/fang_yuan_run_summary.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/fang_yuan_run_summary.gd)：完整输出所有非零流派最终道痕、质变阶段、境界与终局倍率。

---

## 8. 验收策略

1. **既有全量真机回归门禁（必须保持 0 失败）**：
   - `tests/integration/cultivation/run.ps1`
   - `tests/integration/refinement/run.ps1`
   - `tests/integration/water/run.ps1`
   - `tests/integration/sword/run.ps1`
   - `tests/integration/lightning/run.ps1`
   - `tests/integration/shared/run.ps1`（`water-path`、`earth-path`、`three-paths`）
   - `tests/integration/shared/smoke-clean.ps1`（启动零报错、零 `Failed loading resource`）
2. **分阶段 Steam 真机验证门禁（先样板验证、再全量铺开）**：
   - **第一阶段（底座 + 样板真机门禁）**：在铺开全部 27 条新增流派之前，先打通 38 道目录、旧档迁移、主修锁定与机缘参悟，并仅用 **阵道（B 类阵法）+ 律道 25（A 类比例实伤）+ 骨/运（护盾优先队列）+ 梦道 100（冻结中死亡 → 同实例对象池 `respawn()` 复用复原）+ 食道/炼道（水果吃前满血过滤、折价与回收价、合成返金去重）** 在 Steam 真机跑通全部高危底层入口，取得 0 失败实机证据；
   - **第二阶段（全量 38 道 E2E 探针 `tests/integration/dao_paths/`）**：
     - `38` 道注册、`PATH_GROUPS`、中英翻译非空校验；
     - 旧 `11` 道哈希存档向 `38` 道迁移往返（含 `insight_offers` 数组反哈希、`applied_stats` / `applied_effects` 不重加、`pending_combine_refund`、`main_path_locked`）；
     - 变化道只减冲突不涨 `net_same`、变化 100 借用、天道/阵道减免与大宗师 `1.25x` 数值断言；
     - 1~24 痕刻痕/过波温养熟练度增长、无武器流派首店启修、`items_price` 单通道 `-30 / -40` 钳制及回收价核验、共享 `_hit_protection` 优先消费、真水果与宝箱精确隔离、`DreamStasis` 冻结死亡池复用、炼道全渠道升炼去重返 15 金与宗师保底 0.30；
     - 全部 28 条非武器流派（阵道 + 新增 27 道）`25/50/75/100` 触发与 `500/1000` `trait_power` 实机断言；
     - `dist/local-play` 洁净打包校验。
