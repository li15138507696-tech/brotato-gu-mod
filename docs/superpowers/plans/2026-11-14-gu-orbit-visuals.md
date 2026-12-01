# 蛊虫环绕表现 Implementation Plan

> **For agentic workers:** Use `superpowers:executing-plans` to implement the tasks in this session. Steps use checkbox syntax for tracking.

**Goal:** 让每个蛊虫武器槽显示一只持续环绕角色的蛊虫，月光蛊继续发射月刃。

**Architecture:** 共用的蛊虫环绕组件挂在蛊虫武器场景，按武器槽位和装备数量更新位置。蛊虫本体图像与弹体场景独立，武器数据仍使用原版系统。

**Tech Stack:** Brotato 1.2.0.3，Godot 3.x，Godot Mod Loader 6.3.0，GDScript，`.tres`/`.tscn`。

## Global Constraints

- 每个槽位一只，持续公转；月光蛊本体蓝色发光，攻击继续发射月刃。
- 不改变现有 `my_id`、月刃弹体、99 次穿透、0 衰减以及原版经济系统。
- 仅对模组蛊虫武器应用环绕，不修改原版游戏工程。

### Task 1: 共用蛊虫环绕组件

**Files:** Create `mods-unpacked/Local-Starter/scenes/gu_orbit.gd`; modify `mods-unpacked/Local-Starter/scenes/moon_blade_weapon.tscn`.

**Interfaces:** 输入为父武器的 `weapon_pos`、`_parent.current_weapons` 和角色武器容器坐标；输出为该武器实例的每帧局部位置。

- [x] 核对原版 `Weapon.attach()`、`WeaponsContainer.update_weapons_positions()` 和射击口坐标。
- [x] 写环绕组件，给每个槽位分配等角起点，持续推进角度；保持武器朝向与射击口由原版控制。
- [x] 把组件接到月光蛊武器场景，隔离启动检查场景与脚本能加载。

### Task 2: 月光蛊本体素材

**Files:** Create `mods-unpacked/Local-Starter/assets/moonlight_gu.png` and `mods-unpacked/Local-Starter/content/textures/moonlight_gu_icon.tres`; modify `moon_blade_weapon.tscn`、`moon_blade_1.tres` 至 `moon_blade_4.tres`、四阶 `moon_blade_*_stats.tres`。

**Interfaces:** 武器场景和图标引用同一虫形原图；弹体场景继续引用 `assets/moon_blade_projectile.png`。

- [x] 生成透明背景的蓝色发光小虫，并保存到模组素材目录。
- [x] 将战斗 Sprite、商店图标及冷却图像改为虫形资源，保留月刃弹体资源。
- [x] 检查四阶引用、图像透明度、资源路径及归档内容。

### Task 3: 运行验证与交付

**Files:** Modify `docs/M1-audit-and-plan.md`、`README.md`；构建 `dist/local-play/Local-Starter-0.1.0.zip`。

**Interfaces:** 使用 `start-local-test.ps1 -BuildOnly`，独立 APPDATA 存档和 Steam 实战。

- [x] 用独立数据目录启动，核对模组注册日志及无脚本错误。
- [x] 用旧存档副本核对月刃弹体和穿透数不变。
- [x] 从 Steam 打开，玩家确认虫形、公转、两只同种蛊虫和月刃攻击。
