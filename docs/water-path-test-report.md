# 水道整合与复测报告（2026-11-24）

螺旋水箭蛊、三爪水龙蛊、水甲蛊取自原著葛谣的装备，不登记为三蛊杀招；武器品质、音效与数值为游戏适配，既有原创水涌蛊资源及 ID 保留未改。

## 交付与校验

- 洁净正式包：`dist/water-path-20261124-201633/clean/Local-Starter-0.1.0.zip`（同时已同步至 `dist/local-play/Local-Starter-0.1.0.zip`）。
- 完整包与源码逐文件核对一致：383 个文件、54,662,619 字节，不含任何 `probe`、`diagnostic` 或测试文件。
- 分片安装包（`dist/Local-Starter-install-parts/`，每片最大 19,922,944 字节）：
  - `Local-Starter.zip.part001`（19,922,944 字节）
  - `Local-Starter.zip.part002`（19,922,944 字节）
  - `Local-Starter.zip.part003`（14,816,731 字节）
- 完整包及三分片 `copy /b` 合并后 SHA-256：`9401F9B9EADC5479E6B6E6184FA230594C4BDDB47D42097EBFEC0C30DA9EDB19`。
- 隔离试玩启动：`dist/water-path-20261124-201633/start-clean.cmd`（或工作区根目录 `./start-local-test.ps1`）。

## 本轮修复与重制内容

### A. 实战机制 Bug 修复
1. **三爪水龙蛊空放冷却 Bug 修复（`paths/water/dragon_weapon.gd`）**：重写 `should_shoot()` 与 `_find_target()`，统一以玩家躯干中心（`TORSO_OFFSET = Vector2(0, -24)`）及敌人碰撞半径（`enemy_radius`）判定 `max_range`，无目标时不再触发空放并浪费冷却；补齐 `update_knockback()` 与原版音效触发。
2. **三爪水龙蛊吸血与大体型命中判定修复（`paths/water/dragon_cast.gd`）**：命中检测纳入 `enemy_radius()`（兼容圆形/胶囊/矩形受击盒），并在有效命中后调用 `RunData.manage_life_steal()`；相邻施放自动交替左右横扫方向。
3. **水甲蛊开波空转与视觉偏移修复（`paths/water/armor_runtime.gd`）**：每波开始等待场内出现敌怪后再首次凝成水甲（避免前摇阶段白耗持续时间）；`WaterArmorVisual` 挂载至躯干中心 `Vector2(0, -24)`；在 `clear_state()` 中补齐 `TempStats.player_stats` 越界防护。
4. **旧存档说明修复补全（`mod_main.gd`）**：在 `_repair_gu_description` 中纳入螺旋水箭蛊、三爪水龙蛊与水甲蛊。

### B. 视觉重制（虫体图标与战斗特效）
- **三只水蛊独立虫体贴图**（`paths/water/assets/` 及 `arrow_icon.tres`、`dragon_icon.tres`、`armor_icon.tres`）：
  - 螺旋水箭蛊（`spiral_water_arrow_gu.png`）：螺旋水枪角、水纹半透羽翼的蓝青色甲虫；
  - 三爪水龙蛊（`three_claw_water_dragon_gu.png`）：冰青龙角、双足三爪的盘蜷水龙蛊；
  - 水甲蛊（`water_armor_gu.png`）：深海甲壳水纹环绕的甲虫；
  - 武器场景 `arrow_weapon.tscn` 与 `dragon_weapon.tscn` 改用 `moon_blade_sprite.gd`（`96×96` 匹配冷却换图尺寸，消除缩放跳变）。
- **战斗特效升级**：
  - 三爪水龙横扫（`dragon_cast.gd` + `water_dragon_sweep.png`）：改用 18 段三角形脊柱变形贴图渲染完整东方式三爪水龙主体，叠加水流尾迹、三道爪痕水弧与命中水花环；
  - 螺旋水箭弹体（`arrow_projectile.gd`、`arrow_visual.gd` + `spiral_water_arrow_proj.png`）：双股交织螺旋水带、晶簇水箭贴图、飞沫尾迹，并将贴图摆动收敛至 `2.5px` 以对齐实际碰撞盒；
  - 水甲护盾（`armor_visual.gd`）：躯干中心双层水膜护盾环、反向旋转高光水弧、绕盾水滴及首帧即显淡入（`alpha >= 0.45`）。

### C. 数值平衡与音效配置（全部吃 `stat_elemental_damage` 1.0）
- **螺旋水箭蛊**（价格 `15/30/60/120`）：伤害 `10 / 15 / 22 / 32`，冷却 `52 / 48 / 44 / 40` 帧，射程 `340 / 350 / 360 / 380`，穿透 `2 / 3 / 4 / 5`（无衰减），弹速 `1050 / 1100 / 1150 / 1200`，暴击 `8%/10%/12%/15%`（`1.75x/1.75x/2.0x/2.0x`），击退 `4/4/5/5`，接入原版水弹音效（`bullet_impact_water_01/02.wav`）。
- **三爪水龙蛊**（价格 `15/30/60/120`）：伤害 `18 / 27 / 38 / 54`，冷却 `96 / 90 / 84 / 78` 帧，射程 `210 / 220 / 230 / 240`，暴击 `8%/10%/12%/15%`（`1.75x/1.75x/2.0x/2.0x`），击退 `8/9/10/12`，接入原版挥砍音效（`whoosh_swish_high_big_01/02.wav`）。
- **水甲蛊**（价格 `50`，品质 II，限 1 件）：战斗中每 `9` 秒自动凝成水甲，提供 `+10` 护甲，持续 `3.5` 秒。

## 实测验证与测试范围

| 检查项 | 命令 / 产物 | 结果 |
| --- | --- | --- |
| 水道双阶段集成测试（保存 + 重启续档） | `tests/integration/shared/run.ps1 -Suite water-path`（`dist/water-path-20261124-201633`） | 两阶段均 `RESULT failures=0`（含 9 资源入池、升级链、三虫体图标区分、`dragon_no_out_of_range_cooldown_waste`、`armor_visual_torso_centered`、护甲减伤 `60 < 100` 与冷却重启、移除/退场清理） |
| 洁净包启动冒烟测试 | `tests/integration/shared/smoke-clean.ps1 -Bundle dist/water-path-20261124-201633` | `PASS clean startup`；`M1/M2/Five Gu registration ready`，`godot.log` 无 `SCRIPT ERROR`、`Parse Error` 或 `Failed loading resource`（验证原版 `.wav` 音效路径可正常加载） |
| 战斗截图与动图采集 + 人工目检 | `tests/integration/shared/run.ps1 -Suite water-path -Capture`（`dist/water-path-20261124-201758`） | `RESULT failures=0`；实机截图 `water-armor.png`、`spiral-arrow.png`、`water-dragon.png` 及动态 `water-combat.gif` 已目检确认效果正常 |
| 雷毒剑三道联合回归 | `tests/integration/shared/run.ps1 -Suite three-paths`（`dist/three-paths-20261124-204141`） | 两阶段均 `RESULT failures=0`（注：首次 `201836` 跑批在 Phase 1 商店回收处出现一次未重现异常，重跑 `204141` 两阶段全过） |

**尚未覆盖的范围（需真人在正版环境中实玩验收）：**
- 新开局从波次 1 到波次 20 的自然商店刷新概率、波间合成节奏与长线数值手感平衡；
- 螺旋水箭穿透清怪与三爪水龙近战控场的真人交互体验；
- 非 `--audio-driver Dummy` 下的实际扬声器/耳机战斗音效听感；
- 既有的 Mod Loader `Can't call non-static function 'duplicate' in script` 引擎启动日志与冒烟脚本强制关闭进程问题仍属上游既有行为，本轮未作改动。
