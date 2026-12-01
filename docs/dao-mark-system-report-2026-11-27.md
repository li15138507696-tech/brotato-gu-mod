# 蛊真人 Mod 全流派道痕系统实施与验收报告（2026-11-27）

## 1. 总览与设计定型

本次由 Antigravity 统筹设计与真机验收、本地 Codex CLI（`workspace-write`）分三批编码，在 [mods-unpacked/Local-Starter](file:///d:/daima/steam/mods-unpacked/Local-Starter) 中完成了**全 11 流派道痕系统**、**波次结束持蛊共鸣**、**同道增伤与温和道痕互斥**、**各流派 25/50/75/100 突破机制**以及**无启动警告的武器缩放管线**。

- 设计规格：[2026-11-27-dao-mark-system-design.md](file:///d:/daima/steam/docs/superpowers/specs/2026-11-27-dao-mark-system-design.md)
- 实施计划：[2026-11-27-dao-mark-system-plan.md](file:///d:/daima/steam/docs/superpowers/plans/2026-11-27-dao-mark-system-plan.md)

---

## 2. 第一批：核心 11 流派道痕引擎、共鸣与温和互斥

- **全 11 流派与 8 大元素映射**（[fang_yuan_state.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/fang_yuan_state.gd)）：
  - `PATHS` 扩展为 11 个流派：`strength`、`sword`、`flame`、`ice`、`lightning`、`poison`、`soul`、`water`、`earth`、`blood`、`formation`。
  - `ELEMENT_PATHS` 扩展为 8 个实际吃元素加成的流派：`flame`、`ice`、`lightning`、`poison`、`soul`、`water`、`earth`、`blood`，保持每 `5` 点同系/总元素道痕 `+1` 对应基础属性；旧 8 流派哈希存档通过 `_restore_saved_state()` 自动补全 `water`、`earth`、`blood` 与 `last_wave_resonance`。
- **同道增伤与温和互斥**：
  - 核心倍率参数：`SAME_PATH_PER_MARK = 0.006`（100 点时 `+60%`）、`OTHER_PATH_ALLOWANCE = 30`（异道宽容上限）、`CONFLICT_PER_OVERFLOW = 0.002`（超出 30 的每点异道痕迹减免 `0.2%` 倍率）、`MIN_PATH_MULTIPLIER = 0.65`（最低保底倍率 `0.65x`）。
  - 杀招联动（[database.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/killer_moves/database.gd)、[parameters.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/killer_moves/parameters.gd)）：支持全部 11 个流派，并仅把异道溢出惩罚 `other_excess * 0.002`（保底 `0.65`）扣在 `bonuses.damage` 上，避免与既有同道杀招系数重复叠加。
- **波次持蛊共鸣与动态 UI**：
  - 第 1 波及之后每次战斗结算打开商店时，[fang_yuan_controller.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/fang_yuan_controller.gd) 的 `_on_shop_opened` 调用 `grant_wave_resonance`，为当前已装备权重最高的前 2 个未满流派自动各加 `+1`（该流派总权重 `>= 3` 时 `+2`）道痕；`_make_dao_options` 优先呈现已装备流派与实时同道倍率。
  - [fang_yuan_character_data.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/content/characters/fang_yuan_character_data.gd)、[fang_yuan_run_summary.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/fang_yuan_run_summary.gd) 与 [fang_yuan_localization.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/fang_yuan_localization.gd) 全面改为动态遍历 `PATHS` 并展示波次共鸣与同道倍率，移除全部 `7` 个硬编码流派。

---

## 3. 第二批：力／剑／炎／毒／雷／血 25/50/75/100 突破

- **力道（`strength`）**：[white_boar_weapon.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/scenes/white_boar_weapon.gd)（25 击退 `+1`；50 召唤概率 `+15` 个百分点，装备全力以赴蛊时兽影射程与速度 `+15%`；100 触发兽影时 `35%` 概率左右交错追加一只）、[boar_phantom.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/scenes/boar_phantom.gd)（75 残影伤害延长为 4 跳）。
- **剑道（`sword`）**：[weapon.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/paths/sword/weapon.gd)、[cast.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/paths/sword/cast.gd)、[sword_entity.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/paths/sword/sword_entity.gd)、[moon_blade_projectile.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/scenes/moon_blade_projectile.gd)（25 剑蛊与月刃速度/射程 `+15%`；50 回程显剑斩、月刃武器/弹体共 `+2` 穿透与 `+6%` 暴击；75 基础飞剑 `+1`（上限 5）、剑阵蓄力降至 2 次；100 每剑首击 `65` px 内至多 3 敌 `45%` 溅射、月刃命中 `65` px `35%` 溅射）。
- **炎道（`flame`）**：[flame_burning.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/scenes/flame_burning.gd)、[fire_snake_attack.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/scenes/fire_snake_attack.gd)、[fire_snake_weapon.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/scenes/fire_snake_weapon.gd)（25 灼烧伤害 `+25%`、持续 5 跳；50 射程 `+20%`、命中半径 `56`；75 每 2 击分叉 ±`0.24` rad 双火蛇造成 `75%` 伤害；100 命中触发 `75` px 烈焰新星，对至多 4 名额外敌人造成 `50%` 伤害）。
- **毒道（`poison`）**：[poison.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/paths/poison/poison.gd)、[weapon.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/paths/poison/weapon.gd)（25 跳伤系数提升至初染 `25%`／传染 `14%`；50 传染半径 `135`、最多 `3` 跳；75 附带 `15%` 减速 1 秒，且 3 层起毒爆对 `80` px 内至多 4 敌溅射 `45%`；100 叠层上限升至 `4` 层且宿主非清理死亡向 `135` px 内至多 2 个未感染敌人传染）。
- **雷道（`lightning`）**：[thunder_shield_weapon.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/scenes/thunder_shield_weapon.gd)、[cast.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/paths/lightning/cast.gd)（接入 `FANG_STATE.scale_damage` 单次缩放）、[thunder_burst_explosion.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/scenes/thunder_burst_explosion.gd)、[thunder_burst_projectile.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/scenes/thunder_burst_projectile.gd)（25 爆炸范围 `+15%`；75 炸雷暴击 `+8%` 且存活目标追加 `20%` 电击伤害；100 爆炸 `30%` 概率链击 `220` px 内至多 2 敌）。
- **血道（`blood`）**：[blood_crescent.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/scenes/blood_crescent.gd)、[blood_bleed.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/scenes/blood_bleed.gd)（25 流血 5 跳且单跳系数升至 `65%`；50 弹体宽度 `+25%`、穿透 `+1`、暴击 `+5%` 且流血可触发吸血判定；75 宿主死亡对 `75` px 内至多 4 敌造成 `125%` 单跳流血血爆；100 每 3 发主射追加一发偏移 `0.16` rad 双生血月）。

---

## 4. 第三批：水道／土道突破、独立武器缩放管线与文案对齐

- **水道（`water`）**：[slow.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/paths/water/slow.gd)（25 减速由 `20%` 提至 `30%`，未达 25 保持原版 `20%`）、[projectile.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/paths/water/projectile.gd)（50 水涌溅射提至 5 目标／`130` px，螺旋水箭穿透 `+1`）、[arrow_projectile.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/paths/water/arrow_projectile.gd)、[dragon_cast.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/paths/water/dragon_cast.gd)（75 横扫射程/视觉半径 `+15%`、角度容差 `+0.14`）、[tide_cast.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/paths/water/tide_cast.gd)（接入 `FANG_STATE.scale_damage`）、[armor_runtime.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/paths/water/armor_runtime.gd)（75 水甲冷却降至 `7.5` 秒；100 潮汐冷却降至 `9.5` 秒，且水甲生效期间每 `0.85` 秒向 `340` px 内最近敌人自动发射水涌）。
- **土道（`earth`）**：[runtime.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/paths/earth/runtime.gd)（25 磐石蛊护甲增至 `14` 点、持续 `4.5` 秒且精确按 `state.armor_bonus` 回收无泄漏；75 大地根冷却降至 `12.0` 秒；100 战斗中护甲自然到期触发 `125` px 碎石地震与击退）、[field.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/paths/earth/field.gd)（50 泥泞持续 `4.0` 秒、半径增至 `140` px；大地根接入单次伤害缩放与地震波绘制）、[strike.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/paths/earth/strike.gd)（75 土龙射程 `+15%`、命中半宽扩大至 `68` px，首击对 `65` px 内至多 3 敌造成 `40%` 余震）。
- **无报错武器缩放与真实双语文案**：
  - 将道痕武器缩放与穿透/射程/暴击被动收拢到 [fang_yuan_state.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/fang_yuan_state.gd) 的 `apply_weapon_dao_scaling()`，通过 `current_stats` 元数据 `"ri_dao_scaled_for"` 保证同一属性资源仅缩放一次；移除了 [mod_main.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/mod_main.gd) 对 `res://weapons/weapon.gd` 的全局脚本扩展并删除旧扩展脚本，新增 [paths/water/weapon.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/paths/water/weapon.gd) 与 [scenes/ranged_weapon_dao.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/scenes/ranged_weapon_dao.gd) 挂载至所有 Mod 自有武器，彻底消除了 `Brotato.pck` 启动时的 `Failed loading resource: res://tests/partial_doubles/pd_weapon.gd` 日志错误。
  - 将 `BREAKTHROUGH_EFFECTS` 全部 32 条涉及本轮实装的突破条目（力/剑/炎/毒/雷/水/土/血）替换为与实际代码一致的中英双语文案（零 `"（互斥前）"` 占位符）。
  - 在真机验证中发现 [tests/integration/lightning/probe.gd](file:///d:/daima/steam/tests/integration/lightning/probe.gd#L113-L117) 沿用了波次 13 的方源种子存档，在进商店获得波次共鸣 `lightning: 2` 后，`paths/lightning/cast.gd` 按预期输出了 `212`（`1.012x`）而非原版基数 `209`，同步更新该测试断言以校验 `FANG_STATE.scale_damage` 后通过。

---

## 5. `Brotato.exe` 实机测试结果（全部在最终改动后实测通过）

| 测试项 | 结果 | 关键证据 / 说明 |
| --- | --- | --- |
| `tests/integration/shared/run.ps1 -Suite water-path` | 通过（双轮 `RESULT failures=0`） | 证据包：`dist/water-path-20261127-164115` |
| `tests/integration/shared/run.ps1 -Suite earth-path` | 通过（双轮 `RESULT failures=0`） | 证据包：`dist/earth-path-20261127-164205` |
| `tests/integration/shared/run.ps1 -Suite three-paths` | 通过（双轮 `RESULT failures=0`） | 证据包：`dist/three-paths-20261127-164241` |
| `tests/integration/water/run.ps1` | 通过（`RESULT failures=0`） | 含减速叠加/回归、水池复用、潮汐位移、水甲清理 |
| `tests/integration/shared/smoke-clean.ps1` | 通过（`PASS clean startup`） | 日志零 `SCRIPT ERROR`、`Parse Error`、`Failed loading resource` |
| `tests/integration/sword/run.ps1` | 通过（`RESULT failures=0`） | 飞剑独立锁敌、往返去重、剑阵终结技全项通过 |
| `tests/integration/lightning/run.ps1` | 通过（`RESULT failures=0`） | 雷道倍率、极性共振、售出/暂停/切场清理全项通过 |
| 道痕系统全链路 E2E 探针（`dao_e2e_probe.gd`） | 通过（`RESULT failures=0`，双日志 `CLEAN`） | 实测 `1.6x/0.65x` 倍率公式、杀招免二次缩放、`11` 流派旧档兼容、`+2` 共鸣、活体武器缩放 `129->230`、剑道 `450->518`、螺旋水箭穿透 `2->3`、水减速 `-69`、`30%`、土甲 `+14` 精确回收、泥泞 `4s/140px`、碎石地震 `50000->49776`、水甲100 潮汐冷却 `9.5s` |

---

## 6. 安装包交付信息与合并校验

- 干净整包（与解包目录 [mods-unpacked/Local-Starter](file:///d:/daima/steam/mods-unpacked/Local-Starter) `423` 个文件逐字节一致性校验 `PARITY_OK`）：
  - [Local-Starter-0.1.0.zip](file:///d:/daima/steam/dist/local-play/Local-Starter-0.1.0.zip)（与 [dist/water-path-20261127-164115/clean/Local-Starter-0.1.0.zip](file:///d:/daima/steam/dist/water-path-20261127-164115/clean/Local-Starter-0.1.0.zip) 完全一致）
  - 大小：`67,019,676` 字节（约 63.9 MB）
  - SHA-256：`B397C8D6FBB833A13F66D3F55DEB669FB348C6C4BBD2EA02FCD985332DCFAAC0`
- 四份分卷安装包（目录 [dist/Local-Starter-install-parts](file:///d:/daima/steam/dist/Local-Starter-install-parts)）：
  - [Local-Starter.zip.part001](file:///d:/daima/steam/dist/Local-Starter-install-parts/Local-Starter.zip.part001)（`19,922,944` 字节）
  - [Local-Starter.zip.part002](file:///d:/daima/steam/dist/Local-Starter-install-parts/Local-Starter.zip.part002)（`19,922,944` 字节）
  - [Local-Starter.zip.part003](file:///d:/daima/steam/dist/Local-Starter-install-parts/Local-Starter.zip.part003)（`19,922,944` 字节）
  - [Local-Starter.zip.part004](file:///d:/daima/steam/dist/Local-Starter-install-parts/Local-Starter.zip.part004)（`7,250,844` 字节）
- 合并命令（在分卷所在目录的 Windows 命令提示符执行）：
  ```bat
  copy /b Local-Starter.zip.part001+Local-Starter.zip.part002+Local-Starter.zip.part003+Local-Starter.zip.part004 Local-Starter-0.1.0.zip
  ```
  已实测 `copy /b` 重组文件大小（`67,019,676` 字节）与 SHA-256（`B397C8D6FBB833A13F66D3F55DEB669FB348C6C4BBD2EA02FCD985332DCFAAC0`）与原始整包完全一致。
