# 凡转四支柱重构设计规范（借鉴 MC《蛊真人》：开窍・真元破境・道痕互斥・流派熟练）

## 1. 设计目标与边界
- **保留核心**：完整保留 `mods-unpacked/Local-Starter/` 下全部现有流派蛊虫武器、被动蛊虫道具、图标、VFX、`paths/*`、`systems/auxiliary_gu_*` 以及完整 `systems/killer_moves/*`（含商店「杀招配方」）。
- **彻底剥离**：移除 `mod_main.gd` 中的 `FANG_CICADA`（旧春秋蝉 5 次濒死复活）、移除旧波次 `3/6/9` 强制解锁弹窗、旧波 `6/9/12` 五选三伪炼道、旧波末自动持蛊道痕共鸣与波 9 食道解锁门槛。
- **向下兼容（`legacy` 模式）**：若读取到的存档/回归测试种子满足 `completed_wave > 0` 且不含 `cultivation` 字段（如现有 Wave 13 测试种子），静默初始化 `cultivation.legacy = true`、`awakened = true`：不弹开窍窗、不扣真元/不触发枯竭减威，保证既有回归测试零干扰通过。非方源角色全程短路不受影响。
- **接口兼容**：保留 `systems/fang_yuan_state.gd` (`FANG_STATE`) 全部原有静态函数签名，使现有武器/道具脚本无需大幅改写即可接入新四支柱。

---

## 2. 四支柱机制详述（MC 源码对照 × Brotato 20 波适配）

### 支柱一：开窍与十绝体 (`systems/cultivation/state.gd`, `awakening_ui.gd`)
第 1 波进入 `Main` 且 `!awakened` 且 `!legacy` 时暂停游戏并弹出 **「开窍大典」**；确定后立即刷新 `RunData.start_wave_state = RunData.get_state()`，防止通过重开本波刷资质。

严格对照 MC `UikongqiaoguanbiProcedure` 的 `kongqiao = randi() % 10 + 1`（1000 = 十成）：
- `kongqiao == 3`（10%）：**十绝体**，`zuida_zhenyuan = 1000.0`，再随机 10 种绝体之一，开局直接赐予本命流派 **道痕 `+120` + 熟练度 `+120`（准大师起步）**，并初始化空窍压力 `yali = 0.0`（每渡过 1 波 `+8.0`，突破大转清零，破转失败 `+10.0`；`yali >= 40.0` 时承受 `-8%` 生命上限压迫直至大破转清零解除）：
  1. `北冥冰魄体` -> `ice`
  2. `炽焰焚天体` -> `flame`
  3. `太古大力体` -> `strength`
  4. `幽冥血海体` -> `blood`
  5. `青莲剑骨体` -> `sword`
  6. `九霄惊雷体` -> `lightning`
  7. `沧澜玄水体` -> `water`
  8. `万象阵魂体` -> `formation`
  9. `厚土镇岳体` -> `earth`
  10. `万魂幽府体` -> `soul`
- `kongqiao == 2`（10%）：**甲等**，`zuida_zhenyuan = float(800 + (randi() % 20) * 10)`（`800..990`）。
- `kongqiao in [1, 4]`（20%）：**乙等**，`zuida_zhenyuan = float(600 + (randi() % 20) * 10)`（`600..790`）。
- `kongqiao in [5, 6, 7]`（30%）：**丙等**，`zuida_zhenyuan = float(400 + (randi() % 20) * 10)`（`400..590`）。
- `kongqiao in [8, 9, 10]`（30%）：**丁等**，`zuida_zhenyuan = float(200 + (randi() % 20) * 10)`（`200..390`）。

开窍完成置 `zhuanshu = 1`（一转青铜）、`jieduan = 1`（初阶）、`zhenyuan = zuida_zhenyuan`。预留 `refresh_aptitude_grade(cult)` 对齐 MC `ZhenyuanliangzengzhangProcedure` 以备后续资质提升蛊使用。

---

### 支柱二：真元海、MC 精纯度折算与五转四小境升级 (`state.gd`, `runtime.gd`, `hud.gd`, `shop_aperture_ui.gd`)
1. **五转海色与四小境**：
   - `1`: 一转青铜 `#3FA37A`
   - `2`: 二转赤铁 `#D44A3A`
   - `3`: 三转白银 `#DCE4EE`
   - `4`: 四转黄金 `#F2C14E`
   - `5`: 五转紫晶 `#A864F5`
   - 每转内置 `1: 初阶`、`2: 中阶`、`3: 高阶`、`4: 巅峰`。
2. **MC 真元精纯度公式**：
   - `purity(z, j) = pow(2.0, float(j + z * 4)) * float(z) * 3.0 / 96.0`
   - 支援 `temp_jieduan_bonus`（酒虫临时升阶 `eff_j = min(5, jieduan + temp_jieduan_bonus)`）。
3. **武器催动耗元与转数压制（零 `weapon.gd` 扩展）**：
   - 在自定义武器脚本（`paths/poison/weapon.gd`, `scenes/fire_snake_weapon.gd`, `scenes/ice_blade_weapon.gd`, `scenes/thunder_shield_weapon.gd` 等）补齐 `_nb_shots_taken += 1`。
   - `runtime.gd` 轮询方源当前武器 `_nb_shots_taken` 增量：
     - `gu_rank = int(clamp(int(weapon.tier) + 1, 1, 4))`
     - `base_cost = 22.0 * clamp(base_cooldown, 0.35, 2.5) * purity(gu_rank, 1)`
     - `actual_cost = min(zuida_zhenyuan * 0.65, (base_cost / purity(z, eff_j)) * (1.0 - prof_cost_save) * (1.0 - perk_cost_save))`
     - 高转催低蛊（`z > gu_rank`）提供 `+6% * (z - gu_rank)` 威能（至多 `+24%`）。
4. **杀招耗元对接**：
   - `killer_moves/manager.gd:_attempt()` 触发前调用 `CultivationRuntime.can_afford_killer_move(player_index, recipe, level)`，真元不足则暂缓（保留就绪状态，不空转冷却）；释放后扣除杀招真元并增长对应流派熟练度 `+18.0`（且享受流派熟练度冷却缩减）。
5. **自然恢复、枯竭沉默与碎石纳元**：
   - 分档回元（适配 20 波秒级节奏）：`<400: 24/s`、`400~599: 38/s`、`600~799: 54/s`、`800~999: 72/s`、`>=1000: 96/s`，每小境再 `+8%`。
   - 当 `zhenyuan <= 10.0`（MC 同款阈值）触发 `1.8s` **真元枯竭喘息**（武器威能降至 `0.65x`、杀招暂缓、聚元速度 `×2.0`）。
   - **碎石纳元**：消耗 `4` 金（元石，有 `借石还魂` 时减半至 `2` 金）立刻回复 `+40% * zuida_zhenyuan`（`4.0s` 冷却）；支持战斗按 **`R`** 手动急救与开关 **「危急自动碎石」**（`<15%` 真元且金币够时自动汲取）。
6. **独立转数修炼与破境系统**：
   - 小境修为目标：`xiulian_target(z, j) = round((80.0 + 40.0 * j) * pow(1.45, z - 1))`。
   - 修为增长：① 波内消耗真元折算磨壁 + 渡波沉淀；② 商店「空窍修行」每波免费 1 次「静坐吐纳」（`+35%` 目标）；③ 每波最多 2 次付费「元石冲壁」（`+45%` 目标）。
   - 小境突破（`j < 4`）：满修为 100% 晋升下一小境。
   - 大转破境（`j == 4` 且 `z < 5`）：
     - MC 风格成功率：`clamp(0.92 - 0.08*z - 0.025*z*z + (zuida_zhenyuan/1000.0)*0.22 + luck*0.003 + pity + stabilize_bonus, 0.35, 1.0)`；每波最多 2 次付费「元石稳壁」（每次 `+15%` 成功率）。
     - 成功：`zhuanshu += 1`, `jieduan = 1`, `xiulian_current = 0`, `pity = 0`, 十绝体 `yali = 0`, 主修流派 `+25` 道痕，永久 `stat_max_hp +4` & `stat_percent_damage +5`，弹出 **「破境悟道三选一」**（8 选 3：`凝元诀 / 涌泉窍 / 借石还魂 / 杀招引元 / 厚积薄发 / 真元压制 / 以战养窍 / 绝境聚气`）。
     - 失败：修为回退至 `60%`，`pity += 0.25` 保底，十绝体 `yali += 10`。
   - 预留接口：`apply_liquor_worm(player_index, bonus = 1)`、`apply_relic_gu(player_index, target_rank)`。

---

### 支柱三：MC「道痕纯度与互斥」(`fang_yuan_state.gd`, `killer_moves/parameters.gd`)
- 单道上限提升至 `MAX_MARKS = 1000`（原 `25/50/75/100` 武器阈值突破特效全部完整保留）。
- 严格吸收 MC `ShangHaiLiuCheng1Procedure` 净道痕乘区公式（适配分母 `DAO_SCALE = 250.0`，下限 `0.50`）：
  $$\text{multiplier} = \max\!\left(0.50,\ \frac{1 + \max(0,\ \frac{\text{same}-\text{other}}{250})\cdot k_{\text{gm}}}{1 + \max(0,\ \frac{\text{other}-\text{same}}{250})\cdot (1 - m_{\text{prof}})}\right)$$
  其中 $m_{\text{prof}}$ 为流派熟练度境界提供的异道互斥化解比例，$k_{\text{gm}} = 1.25$（大宗师及以上）。
- 凡转道痕获取：十绝体开局 `+120`、大转破境主修 `+25`、击败精英 `+10` / 首领 `+25`（自动铭刻至主修流派或当前装备权重最高流派）。

---

### 支柱四：MC「流派熟练度（境界）」(`systems/cultivation/state.gd`, `runtime.gd`)
- 11 道独立记录 `proficiency[path]`，催动武器每发 `+(0.8 + 0.6 * weapon.tier)`，释放杀招 `+18.0`。
- 7 档境界与转数上限锁：
  - `0: 无`
  - `1..100: 普通`（一转锁顶 `100`；耗元 `-5%`）
  - `101..300: 准大师`（二转锁顶 `300`；耗元 `-10%`，暴击 `+5%`）
  - `301..700: 大师`（三转锁顶 `700`；耗元 `-18%`，暴击 `+7%`，杀招冷却 `-15%`，杀招耗元 `-20%`）
  - `701..1500: 准宗师`（四转锁顶 `1500`；耗元 `-24%`，暴击 `+9%`，杀招冷却 `-22%`，杀招耗元 `-25%`，化解互斥 `35%`）
  - `1501..3000: 宗师`（五转锁顶 `3000`；耗元 `-30%`，暴击 `+12%`，杀招冷却 `-30%`，杀招耗元 `-30%`，化解互斥 `70%`）
  - `3001+: 大宗师`（五转十绝或极限突破上限 `5000`；耗元 `-35%`，暴击 `+15%`，杀招冷却 `-35%`，杀招耗元 `-35%`，免疫互斥 `100%` + 净道痕增幅 `×1.25`）
