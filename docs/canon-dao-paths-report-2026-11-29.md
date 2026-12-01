# 《蛊真人》Brotato Mod — 38 道原著流派道痕扩展交付报告

- **日期**：2026-11-29
- **运行环境**：Brotato v1.2.0.3 / Godot Engine v3.7（Steam 实机验证）
- **设计文档**：`docs/superpowers/specs/2026-11-29-canon-dao-paths-expansion-design.md`
- **实施计划**：`docs/superpowers/plans/2026-11-29-canon-dao-paths-expansion.md`
- **交付包路径**：`dist/local-play/Local-Starter-0.1.0.zip`
- **交付包 SHA-256**：`2C8221544DA526772B8A116FEDE0DFC779B6F8A4F7492B2182D47CCF975D2714`
- **测试残留核查**：`mods-unpacked/Local-Starter/` 下无任何 `probe` / `test` 残留文件（`STRAY_COUNT=0`）

---

## 1. 核心交付内容

### 1.1 38 道原著核心凡道目录与存档迁移（Task 1）
- 新建 [path_catalog.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/gu_master/path_catalog.gd)：统一维护 38 条原著核心流派（保留原有 10 条带武器流派 + 补齐阵道 `formation` + 新增 27 条凡道）、4 大分组（兵伐攻杀 12 道、天地法则 7 道、五行幽微 13 道、御道百艺 6 道）、11 条元素道、21 个原版有效 `ALL_STAT_KEYS` 与完整中英双语 `BREAKTHROUGH_EFFECTS`。
- 升级 [gu_master/state.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/gu_master/state.gd) 与 [cultivation/state.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/cultivation/state.gd)：支持旧 11 道存档无缝升级至 38 道，自动迁移与反哈希 `insight_offers`、`applied_stats`、`applied_effects`、`main_path_locked`、`pending_combine_refund` 与 `food_wave_marks`；保留原著净道痕互斥公式并整合变化模拟（只减 `net_other` 不涨 `net_same`）、变化 100 借用豁免、天道/阵道调和与大宗师 `1.25×` 增幅。

### 1.2 全量属性同步、杀招调和与冷却流速（Task 2）
- 新建 [state_sync.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/dao_traits/state_sync.gd)：差额同步全部 21 个原版属性键与 2 个效果键（`bonus_crit_damage`、`free_rerolls`）；炼道 + 偷道折价单通道写入 `items_price` 并钳制于 `-30 / -40`；支持变化道形态属性动态计算与战中实时刷新拾取范围。
- 更新 [killer_moves/database.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/killer_moves/database.gd)、[parameters.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/killer_moves/parameters.gd)、[manager.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/killer_moves/manager.gd) 及水/土/雷运行时：接入统一道痕调和倍率、智道 100 每波前 3 次杀招 `× 1.25` 放大及 `get_runtime_cooldown_rate()` 冷却加速（宙 50 / 智 75）。

### 1.3 炼/食/偷/宙道与四支柱修炼/炼蛊深度耦合（Task 3）
- 新建 [extensions/run_data.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/extensions/run_data.gd) 并挂载于 [mod_main.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/mod_main.gd)：钩住 `combine_weapon`，炼道 50 商店合成立即返 15 元石，战中合成计入 `pending_combine_refund` 进店补发；与炼蛊台 4→5 升炼返金严格去重。
- 更新 [refinement.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/cultivation/refinement.gd)、[refinement_service.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/cultivation/refinement_service.gd) 与 [cultivation/runtime.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/cultivation/runtime.gd)：接入炼道成功率加成、宗师 `>= 1501` 保底下限 `0.30`、拆解 `+1` 同档材料、刻痕/归流/参悟折扣价与 `gained × 0.8` 入门熟练度沉淀、炼蛊 40% 炼道熟练度转化、食 25 酒虫回元 `+15%`、宙 50 枯竭加速 `+20%`、食 50 精英/首领掉材、偷 100 劫金与每波首杀窃痕，以及单波 45.0 特性熟练度上限锁（不篡改武器主修）。

### 1.4 特性运行时共用底座与 28 道非武器流派全量机制（Task 4A & 4B）
- 新建 [fx.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/dao_traits/fx.gd)（纯 `Node2D._draw()` 轻量池，上限 48 节点自动回收最旧节点，场景退出全清）、[runtime.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/dao_traits/runtime.gd)、[group_laws.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/dao_traits/group_laws.gd)、[group_elements.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/dao_traits/group_elements.gd) 与 [group_craft.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/dao_traits/group_craft.gd)。
- 全部 5 项高危技术入口均获 Steam 真机实证通过：
  1. A 类有效实伤口径（扣除过量溢出）与无武器 Hitbox 回调隔离（`deal_trait_damage` 直构 `TakeDamageArgs`）；
  2. 共享 `player._hit_protection` 优先队列（`luck → shadow → bone → phantom → 原版`）与波末精确剥离流派层数；
  3. 真水果 vs 宝箱/变异果/机械零件过滤、模组自愈隔离与吃前满血判定；
  4. 梦道 `DreamStasis` 冻结中死亡 → 同一 `Enemy` 实例经对象池 `respawn()` 复用完整复原物理/碰撞/接触伤害；
  5. 敌方弹幕 `stop(true)` 安全归池且切场彻底释放。
- 全量实装阵道 + 27 条新增流派的 `25/50/75/100` 质变特性、`trait_power` 长线倍率成长与战斗熟练度沉淀。

### 1.5 商店进店结算收敛、4 组网格 UI 与全双语本地化（Task 5）
- 更新 [fang_yuan_controller.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/fang_yuan_controller.gd)：在 `if wave > int(state.completed_wave)` 幂等守卫内收敛食 100 修为 `× 1.10`、已修流派自动温养 `+4.0` 熟练度、补发 `pending_combine_refund`、食 75 酿痕、天 100 补弱道、梦 50/100 解石加痕、人 50 元石与生命、炼 100 利息（封顶 45）、3 席机缘参悟刷新、`free_rerolls` 同步至 `shop._free_rerolls` 与刷新按钮价格，并一次性落盘。
- 重构 [shop_aperture_ui.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/cultivation/shop_aperture_ui.gd) 道痕页为 4 组 38 道紧凑按钮网格、选中流派详览卡、主修锁定切换、折价展示与 3 席机缘参悟按钮（保留 `_marks_milestones_label` 与原刻痕/归流方法签名兼容旧探针）。
- 更新 [fang_yuan_character_data.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/content/characters/fang_yuan_character_data.gd)、[fang_yuan_run_summary.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/fang_yuan_run_summary.gd) 与 [fang_yuan_localization.gd](file:///d:/daima/steam/mods-unpacked/Local-Starter/systems/fang_yuan_localization.gd) 实现活跃流派折叠汇总、终局倍率展示与全 38 道/4 组中英双语覆盖。
- 顺手修复 [start-local-test.ps1](file:///d:/daima/steam/start-local-test.ps1) 缺少 `Add-Type -AssemblyName System.IO.Compression.FileSystem` 导致 PowerShell 5.1 下 `-BuildOnly` 报错的问题。

---

## 2. Steam 真机验收结果汇总

| 套件 | 命令 | 结果 |
| --- | --- | --- |
| 38 道全量 E2E 探针（Task 1~5） | `powershell -ExecutionPolicy Bypass -File tests/integration/dao_paths/run.ps1` | **PASS**（`RESULT failures=0`，`godot.log` 零脚本报错） |
| 凡转四支柱回归 | `powershell -ExecutionPolicy Bypass -File tests/integration/cultivation/run.ps1` | **PASS**（`RESULT failures=0`） |
| 五转炼道回归 | `powershell -ExecutionPolicy Bypass -File tests/integration/refinement/run.ps1` | **PASS**（`RESULT failures=0`） |
| 水道专项回归 | `powershell -ExecutionPolicy Bypass -File tests/integration/water/run.ps1` | **PASS**（`RESULT failures=0`） |
| 雷道专项回归 | `powershell -ExecutionPolicy Bypass -File tests/integration/lightning/run.ps1` | **PASS**（`RESULT failures=0`） |
| 共享集成：`water-path` | `powershell -ExecutionPolicy Bypass -File tests/integration/shared/run.ps1 -Suite water-path` | **PASS**（`RESULT failures=0`） |
| 共享集成：`earth-path` | `powershell -ExecutionPolicy Bypass -File tests/integration/shared/run.ps1 -Suite earth-path` | **PASS**（`RESULT failures=0`） |
| 共享集成：`three-paths` | `powershell -ExecutionPolicy Bypass -File tests/integration/shared/run.ps1 -Suite three-paths` | **PASS**（`RESULT failures=0`） |
| 洁净包启动冒烟 | `powershell -ExecutionPolicy Bypass -File tests/integration/shared/smoke-clean.ps1 -Bundle dist/local-play-verify` | **PASS clean startup** |
| 剑道专项回归 | `powershell -ExecutionPolicy Bypass -File tests/integration/sword/run.ps1` | 既有测试脚本开局 `yield(2s)` 后未清理已生成的地图红 X（`EntityBirth`）刷怪点，测试中途随机刷出的自然怪干扰 `target` 位置与最近目标判定（本次改动未涉及 `paths/sword/`） |
