# 全流派道痕系统实施计划（2026-11-27）

> **执行模式**：Antigravity 大脑策划/审查/真机测试 + 本地 Codex CLI（`codex.exe exec`）分批编码

**Goal:** 为《土豆兄弟》蛊真人 Mod 完整落地 11 流派道痕体系、第 1 波起持蛊共鸣沉淀、同道增幅与 30 点后柔和异道衰减、以及全部已实装流派的 25/50/75/100 质变突破，通过全量实机测试打包验收。

**Spec:** [2026-11-27-dao-mark-system-design.md](file:///d:/daima/steam/docs/superpowers/specs/2026-11-27-dao-mark-system-design.md)

## 全局约束
- 所有逻辑与数值修改严格遵守 Godot 3.7 GDScript 规范（禁止 Godot 4 语法，禁止局部变量/参数名与 Godot 内置函数重名）。
- 非古月方源角色与非本 Mod 原生武器绝不受道痕逻辑影响。
- 严格区分 `Weapon.current_stats` 运行时实例缩放与 `WeaponData.stats` 静态模板，杜绝存档膨胀及双倍乘算。

---

### Batch 1：核心状态引擎、波末共鸣、同道增幅/异道衰减与动态 UI
- [ ] 更新 `systems/fang_yuan_state.gd`（11 道注册表、武器/道具归类映射、`last_wave_resonance`、`grant_wave_resonance`、纯函数乘区计算 `get_path_damage_multiplier` / `scale_damage`、旧档迁移及中波 `init_stats(false)` 安全刷新）。
- [ ] 更新 `systems/fang_yuan_controller.gd`（入店新波次触发 `grant_wave_resonance`、食道选项加权倾向持蛊流派、全道圆满文案与图标/描述对齐、新增流派 `BREAKTHROUGH_EFFECTS` 提示）。
- [ ] 更新 `systems/fang_yuan_character_data.gd`、`systems/fang_yuan_run_summary.gd`、`systems/fang_yuan_localization.gd`（动态双列排版渲染全部已接入道痕、上波共鸣提示、同道有效增幅倍率预览）。
- [ ] 更新 `systems/killer_moves/database.gd` 与 `systems/killer_moves/parameters.gd`（开放 11 道校验、接入溢出异道冲突柔和衰减且不双算）。
- [ ] 新增 `extensions/weapon_dao_scaling.gd` 并在 `mod_main.gd` `_init()` 注册，同时补齐 `mod_main.gd` 魂爆处显式 `scale_damage(..., "soul")`（保持 `gu_combat.gd` 不双算）。
- [ ] **验收 Batch 1**：审计全部源码并用 `Brotato.exe` 运行 `earth-path`、`water-path`、`three-paths` 与 `tests/integration/water/run.ps1`。

### Batch 2：力 / 剑 / 炎 / 毒 / 雷 / 血 25/50/75/100 突破效果实装
- [ ] 力道：`scenes/white_boar_weapon.gd`、`scenes/boar_phantom.gd`
- [ ] 剑道：`paths/sword/weapon.gd`、`paths/sword/cast.gd`、`paths/sword/sword_entity.gd`、`scenes/moon_blade_projectile.gd`
- [ ] 炎道：`scenes/fire_snake_weapon.gd`、`scenes/fire_snake_attack.gd`、`scenes/flame_burning.gd`
- [ ] 毒道：`paths/poison/weapon.gd`、`paths/poison/poison.gd`
- [ ] 雷道：`scenes/thunder_shield_weapon.gd`、`scenes/thunder_burst_explosion.gd`、`paths/lightning/cast.gd`
- [ ] 血道：`scenes/blood_crescent.gd`、`scenes/blood_bleed.gd`
- [ ] **验收 Batch 2**：审计全文件并用 `Brotato.exe` 运行 `three-paths` 与 `tests/integration/sword/run.ps1`、`tests/integration/lightning/run.ps1`。

### Batch 3：水 / 土 25/50/75/100 突破 + 终局端到端验证与打包
- [ ] 水道：`paths/water/slow.gd`、`paths/water/projectile.gd`、`paths/water/armor_runtime.gd`、`paths/water/dragon_cast.gd`、`paths/water/tide_cast.gd`
- [ ] 土道：`paths/earth/runtime.gd`、`paths/earth/field.gd`、`paths/earth/strike.gd`
- [ ] **全量验收与终局打包**：
  - 跑完 `water-path`、`earth-path`、`three-paths`、`tests/integration/water/run.ps1`、`shared/smoke-clean.ps1`；
  - 新建 `%TEMP%` 全流派道痕端到端集成探针（验证 11 道存读档迁移、波末共鸣沉淀、同道增幅与 >30 点异道柔和冲突数学精确性、全部 11 流派突破实机触发与 `godot*.log` 全净）；
  - 重建洁净正式包、同步 `dist/local-play`、生成 `19 MiB` 分片包并验证 `copy /b` SHA-256，更新文档报告。
