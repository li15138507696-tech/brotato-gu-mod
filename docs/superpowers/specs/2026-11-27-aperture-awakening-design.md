# 古月方源「随机开窍与一至五转真元」设计文档（2026-11-27）

> 本设计遵循「**先不做升仙后内容、先定开窍并按原著把“凡人真元转数”与“道痕”拆开**」的已确认方向，聚焦**一转至五转凡人蛊师**的开局随机开窍大典与真元晋升体系。

## 1. 设计目标与原著边界

1. **回归《蛊真人》凡人阶段核心（1～5 转）**：
   - 在未破境升仙之前，凡人蛊师修炼的根基是 **空窍资质**（丁/丙/乙/甲/十绝体）与 **真元海成色**（一转青铜 → 二转赤铁 → 三转白银 → 四转黄金 → 五转紫晶），而非靠大量道痕推动转数。
   - **与「道痕（路线 A）」彻底解耦**：开窍不再凭空赠送大把道痕，升转也不再读取道痕总数；反之，空窍资质与真元转数分别控制 **转数突破节奏**、**真元催动凡蛊增幅倍率** 与 **资质专属局内机制**。
2. **完全随机、天命不可自挑**：
   - 第 `1` 波入场触发青茅山希望蛊破窍仪式，一次性随机掷骰决定本局资质（丁 `18%`、丙 `35%`、乙 `28%`、甲 `14%`、十绝 `5%`），无重洗；同步锁入 `RunData.start_wave_state`，防止 `Retry Wave` 刷档重随。
3. **每档都有可通关特色**：
   - 低资质（丁/丙）拥有寒门高经济、残血爆发与第 6 波后越打越强的逆袭曲线；高资质（甲/十绝）胜在升转极快、高真元压制，但十绝需承担高危代价。
4. **预留未来衔接接口**：
   - 预留 `add_essence_exp(player_index, amount)` 供后续重构「炼道系统」时由 **青铜→紫晶舍利蛊**、**酒虫** 等原著凡蛊直接提升空窍修为或短期拔高真元阶位。

### 1.1 非目标与红线
- **非目标**：本阶段不做六转升仙、仙窍、地灾天劫及至尊仙胎无互斥设定；也不在此批扩增 23 道流派。
- **防坑红线**：
  - 严格限定 `STATE.is_fang_yuan(player_index)`，原版角色零影响。
  - **绝对不阻塞 Wave 13+ 既有集成测试**：开窍仪式仅在 `completed_wave == 0`、`RunData.current_wave <= 1` 且 `not state.aperture.awakened` 的新局第 `1` 波激活；`_restore_saved_state()` 恢复 `completed_wave > 0` 的旧存档时静默标记 `grade = "legacy"`（默认 1 转不发追溯奖励、不触发波末额外被动）。
  - 所有属性同步仅使用 `player_run_data.gd` `init_stats()` 已验证有效键值，严格差额写入 `RunData.add_stat(...)`；不挂载 `weapon.gd` / `player.gd` 全局脚本扩展。

---

## 2. 随机开窍系统（第 1 波仪式）

### 2.1 触发时机与防重随
1. **触发判断**（[fang_yuan_controller.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/fang_yuan_controller.gd) 监听进入 `Main`）：
   - `STATE.is_fang_yuan(player_index)` 为真；
   - `int(state.completed_wave) == 0` 且 `RunData.current_wave <= 1`；
   - `not bool(state.aperture.awakened)`。
2. **先定后演 + 锁死 `start_wave_state`**：
   - 触发瞬间一次性掷骰生成 `state.aperture`（`grade`、`extreme_id`），写 `awakened = true`，同步计算并发放开局资质属性。
   - **立即覆写 `RunData.start_wave_state = RunData.get_state()`**，防止玩家点击原版 `Retry Wave` 回滚重随（仅当回到主菜单重开一局“新游戏”时重新抽命）。
   - 播放约 `1.0s` 轻量级水墨希望蛊光环演出（随资质呈现灰/铜/青/金/紫赤光芒，期间安全暂停且支持点击快进）后打开单确认窗口 **「开窍大典・天命既定」**（复用 [fang_yuan_choice_ui.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/fang_yuan_choice_ui.gd)，仅唯一确认按钮「纳窍修行」）。

### 2.2 五档随机资质设计（总概率 100%，不直接送道痕）

| 资质 | 概率 | 真元成色与原著背景 | 升转门槛系数 | 真元积累效率 | 独特玩法与属性代价 |
| --- | --- | --- | --- | --- | --- |
| **丁等**（下下） | **18%** | 二至三成真元・寒门苦修 | **`1.25x`** | **`0.80x`** | **「莫欺少年穷」**：天生商店折价 `items_price -12`、`weapons_price -12`、`stat_harvesting +8`；战斗中生命低于 `55%` 时激发不屈战意（`TempStats`: `stat_percent_damage +15`、`stat_attack_speed +10`）。 |
| **丙等**（中下） | **35%** | 四至五成真元・青茅山起点 | **`1.05x`** | **`0.95x`** | **「五百岁积淀」**：前 5 波循规蹈矩；自第 `6` 波起每次过波结算额外获 `+15%` 真元修为沉淀，且天生 `items_price -4`（小幅精打细算）。 |
| **乙等**（中上） | **28%** | 六至七成真元・内门良才 | **`1.00x`** | **`1.05x`** | **「底蕴扎实」**：开窍即付与 `stat_max_hp +2`、`stat_attack_speed +5`、`stat_speed +4`；升转平稳无短板。 |
| **甲等**（九成九） | **14%** | 八至九成九・族中天骄 | **`0.80x`** | **`1.25x`** | **「真元滚滚」**：升转极快，开窍额外 `stat_percent_damage +5`、`stat_attack_speed +5`；极易在 20 波局中后期冲至五转紫晶巅峰。 |
| **十绝体**（十成） | **5%** | 十成绝满・天妒极端体魄 | **`0.75x`** | **`1.35x`** | 从 4 大十绝体中按当前起手武器流派（或随机）择一；提供最极致的体魄偏科增幅与周期「绝体潮涌」，但承受严苛防御/生存代价。 |

> **4 大十绝体质细分（抽中 5% 十绝体时优先按起始武器匹配，无匹配或均等则随机）**：
> 1. **大力真武体**：`stat_melee_damage +3`、`stat_max_hp +3`；代价：`stat_dodge -10`、`stat_armor -2`。
> 2. **北冥冰魄体**：`stat_elemental_damage +3`、`consumable_heal +1`；代价：`stat_max_hp -3`（玩家基础最大生命保底 `>= 5`）。
> 3. **炎煌雷泽体**：`stat_attack_speed +10`、`stat_elemental_damage +2`；代价：`stat_armor -3`。
> 4. **古月阴荒体**：`stat_crit_chance +8`、`stat_lifesteal +3`；代价：`consumable_heal -1`、`stat_harvesting -4`。
> - **十绝共通异象「真元潮涌」**：战斗内每 `18.0s` 自动引动 `3.0s` 紫金狂潮（`TempStats`: `stat_attack_speed +18`、`stat_percent_damage +18`）；同时因绝体满盈压力，每逢 `3` 的倍数波次进场时若生命 `> 5`，前 `5s` 临时 `TempStats` `stat_armor -2`（提示真元压迫、绝不直接扣死玩家）。

---

## 3. 一转 → 五转真元修行体系

### 3.1 真元修为（`essence_exp`）获取渠道
所有修为获取均通过 `STATE.add_essence_exp(player_index, raw_amount, apply_rate: bool = true)`，按资质真元效率缩放并至少 `+1`（原增 `>0` 时）：
1. **波次结算打坐温养**（在 `_on_shop_opened` 完成新波次时触发）：固定赠送 `20 + wave * 2` 点真元修为（丙等第 6 波起此项按 `+15%` 累加）。
2. **以战养窍（杀敌灵蕴）**：战斗内通过 `Main._entity_spawner` 监听敌人非清理死亡：每累计击杀 `30` 名普通敌 `+1` 点、每击杀 `1` 名精英 `+8` 点、每击杀 `1` 名首领 `+20` 点（由 `args.enemy_killed_by_player` 判定并按敌实例 ID 防重）。
3. **未来扩展口**：后续重构炼道炼制出 **青铜/赤铁/白银/黄金/紫晶舍利蛊** 时，直接调用 `add_essence_exp(index, amount, false)` 或提升下一转进度。

### 3.2 一至五转门槛与真元催动威能（完全独立于道痕倍率）

实际各转门槛 = `max(1, round(基础门槛 × 资质升转门槛系数))`（旧档 `legacy` 系数 `1.0`）：

| 转数 | 境界与原著真元称谓 | 基础 `essence_exp` 门槛 | 真元催动凡蛊倍率 | 破境永久属性红利（`awarded_ranks` 严格防重） |
| --- | --- | --- | --- | --- |
| **一转** | 一转・青铜真元 | `0`（开窍默认） | **`1.00x`** | 初始凡转境界。 |
| **二转** | 二转・赤铁真元 | `60` | **`1.05x`** | `stat_max_hp +2`、`stat_percent_damage +5`。 |
| **三转** | 三转・白银真元 | `150` | **`1.10x`** | `stat_attack_speed +6`、`stat_speed +4`、**首次升入三转一次性赐 `+20` 元石**。 |
| **四转** | 四转・黄金真元 | `270` | **`1.16x`** | `stat_armor +2`、`stat_percent_damage +8`。 |
| **五转** | 五转・紫晶巅峰 | `420` | **`1.24x`** | `stat_percent_damage +12`、`stat_crit_chance +5`（当前凡人篇终极圆满境界，不跨入六转）。 |

> **关于「真元催动凡蛊倍率」边界（防止双重乘算）**：
> - `FANG_STATE.get_essence_damage_multiplier(player_index)` 返回当前转数对应倍率（非方源恒返 `1.00`；未开窍或 `rank == 1` 返回 `1.00`；`rank 2..5` 分别返回 `1.05 / 1.10 / 1.16 / 1.24`）。
> - 在 `scale_damage(damage, player_index, path)` 与 [apply_weapon_dao_scaling](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/fang_yuan_state.gd#L400) 及 [killer_moves/parameters.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/killer_moves/parameters.gd) 最终伤害乘区统一乘入真元催动倍率；由于全 mod 武器已彻底采用 `apply_weapon_dao_scaling` 单次 `ri_dao_scaled_for` 守卫（绝不二次叠加 `current_stats.damage`），且非武器技能直调 `scale_damage`，真元催动倍率将干净、均等地放大全部凡蛊与杀招威能。

### 3.3 升转提醒（不打断战斗）
- 当战中杀敌突破新转数时，同步即时应用属性提升与下一帧刷新武器 `init_stats(false)`（跳过 `ri_giant_spirit`），同时把新转数记入 `state.aperture.pending_rank_notices`；
- 回到商店打开瞬间弹出轻量祝贺横幅或通知卡，报告「真元晋阶：二转・赤铁真元（真元催动凡蛊 ×1.05）」。

---

## 4. 存储结构、界面展示与向下兼容

### 4.1 状态字段与迁移（[fang_yuan_state.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/fang_yuan_state.gd)）
`_new_state()` 新增：
```gdscript
"aperture": {
	"awakened": false,
	"grade": "none",          # "none", "d", "c", "b", "a", "extreme", "legacy"
	"extreme_id": "",         # "" or "zhenwu", "ice_soul", "flame_thunder", "yin_huang"
	"rank": 1,                # 1..5
	"essence_exp": 0,
	"kill_counter": 0,
	"awarded_ranks": [1],
	"grade_stats_applied": false,
	"pending_rank_notices": []
}
```
- `_restore_saved_state()` 迁移旧档：若无 `aperture` 且 `completed_wave > 0`，则静默设为 `awakened = true, grade = "legacy", rank = 1, essence_exp = 0, awarded_ranks = [1], grade_stats_applied = true`——不追溯发奖励、不触发开窍弹窗、不改变任何既有测试存档数值。
- 所有资质加成与升转永久属性同样并入 `applied_stats`（或专门维护于可差额恢复的 `aperture_applied_stats` 键），保证任何存读档循环都不会双倍叠属性。

### 4.2 角色卡、总结与本地化
- [fang_yuan_character_data.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/content/characters/fang_yuan_character_data.gd)：顶部紧凑显示：
  - 中文：`空窍：三转·白银真元（真元催动 ×1.10）｜ 资质：甲等九成九 ｜ 修为：162 / 270`
  - 英文：`Aperture: Rank 3 (×1.10) · Grade A · Essence 162 / 270`
- [fang_yuan_run_summary.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/fang_yuan_run_summary.gd)：总结页面记录开窍随机资质与终局转数、累计真元修为。
- [fang_yuan_localization.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/fang_yuan_localization.gd)：全量补全丁/丙/乙/甲/四大十绝体及一至五转中英文术语。

---

## 5. 验收测试标准

1. **既有全量真机回归 0 失败**：`water-path`、`earth-path`、`three-paths`、`tests/integration/water/run.ps1`、`tests/integration/sword/run.ps1`、`tests/integration/lightning/run.ps1`、`tests/integration/shared/smoke-clean.ps1`、`dao_e2e_probe.gd`。
2. **新增「随机开窍与一至五转真元」E2E 探针验证**：
   - 新局 Wave 1 自动触发随机开窍，且 `RunData.start_wave_state` 同步更新包含 `awakened = true`；
   - Wave 13 旧档迁移为 `grade = "legacy"`，进店与进波绝不误弹开窍仪式且不额外改属性；
   - 验证丁等（商店 -12% 折价 + 半血触发 `TempStats` 全伤 `+15%`）、丙等（第 6 波起过波修为 `+15%`）、甲等（`0.80x` 升转、`1.25x` 真元获取）、十绝体（周期真元潮涌 + 保底最大生命 `>= 5`）；
   - 验证 `add_essence_exp` 逐级晋升一转→五转紫晶（`1.00x -> 1.24x` 真元催动倍率实时体现于武器面板伤害），`awarded_ranks` 与哈希序列化往返不重复发奖/发金；
   - `smoke-clean.ps1` 日志零报错、打包逐字节校验与 4 分卷重建一致。
