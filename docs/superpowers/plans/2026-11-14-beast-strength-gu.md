# 兽力蛊与全力以赴蛊 Implementation Plan

> **For agentic workers:** Use `superpowers:executing-plans` to implement the tasks in this session. Steps use checkbox syntax for tracking.

**Goal:** 增加可购买、可装备的白豕蛊近战武器，以及让其豕力虚影必出的红色全力以赴蛊道具。

**Architecture:** 白豕蛊沿用原版武器与近战命中，独立 Sprite 表现攻击，Gu Body 保持环绕。全力以赴蛊沿用原版道具与商店，以道具 ID 控制虚影概率，并通过独立环绕显示组件表现虫体。

**Tech Stack:** Brotato 1.2.0.3、Godot 3.x、Mod Loader 6.3.0、GDScript、`.tres`/`.tscn`。

## Global Constraints

- 蛊虫本体和攻击效果分离；每个武器槽一只，红色蛊虫道具获得后也显示虫体。
- 白豕蛊使用近战伤害；全力以赴蛊只有在兽力攻击时产生效果。
- 原著依据与游戏数值分开记录，不改原版货币系统。

### Task 1: 资源与数据

**Files:** Create `assets/white_boar_gu.png`、`assets/all_out_effort_gu.png`、`assets/boar_phantom.png`、对应纹理 `.tres`、`content/weapons/white_boar_*.tres` 和 `content/items/all_out_effort.tres`。

**Interfaces:** 四档白豕蛊共享 `weapon_id`，各自稳定 `my_id` 和升级链；红色道具稳定 `my_id`。

- [x] 生成透明素材并核验 alpha 与尺寸。
- [x] 建立四档力道近战数据和红色道具数据，标明原著与游戏数值边界。
- [x] 核对资源路径与 JSON ID 唯一性。

### Task 2: 战斗与环绕

**Files:** Create `scenes/white_boar_weapon.tscn`、`scenes/white_boar_weapon.gd`、`scenes/boar_phantom.tscn`、`scenes/all_out_orbit.gd`；modify `mod_main.gd`。

**Interfaces:** 近战攻击使用 `MeleeWeapon` 和 `MeleeWeaponStats`；通过 `RunData.get_nb_item` 判断全力以赴蛊；虚影使用本体弹体服务造成近战成长伤害。

- [x] 完成虫体持续环绕且攻击 Sprite 独立运动。
- [x] 完成普通概率虚影、持有红色道具时必出虚影。
- [x] 注册四档武器和红色道具到原版 ItemSet、商店与解锁池。
- [x] 让红色道具的虫体在玩家旁环绕，存档继续后可重建。

### Task 3: 验证与交付

**Files:** Modify `README.md`、`docs/M1-audit-and-plan.md`；build `dist/local-play/Local-Starter-0.1.0.zip`。

- [x] 使用独立 APPDATA 运行，检查注册、旧存档恢复和脚本错误。
- [x] 核对原版月光蛊弹体与穿透属性未回退。
- [x] Steam 实战检查白豕蛊与全力以赴蛊联动，记录玩家验收与仍待测项。
