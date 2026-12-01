# 杀招栏位置调整（2026-11-17）

## 位置锁定

顶部增加“锁定/解锁”按钮。锁定后禁止标题拖动，复位按钮禁用；技能详情仍可打开。锁定和解锁不移动面板、不恢复战斗，暂停界面同样可用。状态保存于原位置配置的 locked 字段，旧配置缺字段默认解锁。

锁定版47项功能/拖动回归通过、0失败：`tools/hud-lock01-appdata/Brotato/hud-position-trace.txt`；实际进程重开后6项检查通过、0失败：同目录 `hud-position-restart-trace.txt`。重开后截图 `hud-locked-after-restart.png` 已检查，显示“解锁”按钮与禁用的复位按钮。自动检查不替代用户物理鼠标体验。

锁定版正式包已安装：`dist/staged-killer-hud-lock/Local-Starter-0.1.0.zip`，SHA-256 `08C3FF969E6394C01E138BF948A4CF6070300E18F81202874BC8E40AE9DC4C40`。体验包：`dist/ice-playtest-hud-lock/Local-Starter-0.1.0.zip`，SHA-256 `FC8F0BC4D170F793B0643739743082F6FDF42C3ED4DB864719362AF49F25E5C9`。备份目录 `dist/backups/killer-hud-lock-20261117`。

## 缩放跟手修复

用户复测能拖动但不跟手。已定位为坐标混用：GUI输入会将global_position改为视口坐标，而普通_input中的global_position在缩放变换后仍保留原始窗口坐标。首版测试让position与global_position相同，未覆盖真实缩放行为。

修复限定两处：普通_input的移动、松手改用已经换算好的event.position；GUI标题回调继续使用其视口global_position。保留按下时抓取偏移，不插值、不叠加第二次缩放。

在本机引擎中使用InputEvent.xformed_by产生实际变换事件，验证1.0、1.5、0.75比例，以及带额外偏移的1.5/0.75共五组，逐步检查每次移动和松手位置。旧包在非等比例场景复现8项失败，新包34项全部通过，0失败，包含原版暂停界面拖动和保存回归。证据：`tools/hud-tracking-fix-appdata/Brotato/hud-position-trace.txt`。

公开实现参考：https://raw.githubusercontent.com/godotengine/godot/3.5/core/os/input_event.cpp 。本机自定义引擎行为通过上述变换事件验证；仍不将自动注入测试当作用户物理鼠标验收。

当前正式包：`dist/staged-killer-hud-trackingfix/Local-Starter-0.1.0.zip`，已安装至 `dist/local-play`，SHA-256 `D4FD0EF006791741E86F77C98F4B643EC450876B422521A721D9021A8037945F`。当前体验包：`dist/ice-playtest-hud-trackingfix/Local-Starter-0.1.0.zip`，SHA-256 `A23DA385A027C71BEDA0A800DA84D88B786BAE9400E773E0EA90678D9C02E209`。均无诊断脚本。备份在 `dist/backups/killer-hud-trackingfix-20261117`，沿用原试玩数据与保存的位置。

## 暂停菜单修复

用户实测“无法拖动”发生在按Esc打开原版暂停界面后。首版错误地禁止暂停时拖动，而且界面继承了暂停停止处理的模式；此前只验证了战斗中拖动，遗漏了这个实际使用场景。

已修复：杀招栏暂停时继续接收鼠标，移除“战斗暂停就禁止拖动”的条件；详情弹窗仍阻止拖动。拖动/复位不修改暂停状态，通知计时保持冻结。Esc取消拖动会消费相应抬键，并跳过原版当次暂停切换检查，避免取消动作同时恢复战斗。

回归24项通过，0失败，证据 `tools/hud-pause-fix-appdata/Brotato/hud-position-trace.txt`。实际调用原版 PauseMenu.pause 打开完整暂停菜单，检查标题按下、移动、松手、保存、复位、Esc取消以及波次计时冻结；同时重跑原有战斗中拖动、详情点击和边界检查。

截图 `tools/hud-pause-fix-appdata/Brotato/hud-dragged-while-paused.png` 已检查，可见原版暂停菜单与已移动的杀招栏。仍需用户物理鼠标体验；不把引擎注入检查当作人工验收。

## 操作

按住“独立杀招 · 拖动”标题移动杀招栏，松开左键自动保存。点击右侧“复位”恢复默认位置。拖动时按Esc取消，回到上次保存的位置。下面的技能卡仍然点击打开成长详情；详情打开时不拖动杀招栏。

独立配置文件为 `user://ri_killer_move_hud.cfg`，不进入战斗存档和道痕数据，跨波和重开保留。保存相对可用画面的坐标，画面大小/面板尺寸变化时重新计算并限制在边界内；设置缺失或类型损坏时使用默认位置。只在松手或复位时写配置，不每帧写盘。

## 验证

- 18项检查通过、0失败：`tools/hud-position04-appdata/Brotato/hud-position-trace.txt`。
- 实际退出并重新启动进程后的4项检查通过、0失败：同目录 `hud-position-restart-trace.txt`。
- 覆盖标题按下/移动/松开的引擎鼠标事件路径、保存、拖出标题区域后结束、边界限制、Esc取消、复位、无效配置回退、跨波恢复、重开恢复、原技能卡点击暂停与关闭恢复、拖动不修改方源成长数据。
- 800×600和小于面板尺寸的画面使用边界函数检查；没有人工穷举实际显示器、DPI和全屏模式。
- 截图 `tools/hud-position04-appdata/Brotato/hud-dragged.png` 已检查，杀招栏可在原位置之外显示，标题与复位按钮完整。
- 鼠标事件为引擎注入，未冒充人工物理鼠标验收。直接调用Viewport.input绕过系统事件重置，诊断序列临时采用局部输入处理，结束后恢复原设置；正式包不改变原版全局输入模式。Godot 3.x公开实现参考：https://raw.githubusercontent.com/godotengine/godot/3.5/scene/main/viewport.cpp 。

没有修改杀招伤害、范围、频率或角色成长。没有新增脚本解析/运行错误；此前引擎退出清理提示仍存在。本轮没有重做20波自然通关或多人/多Mod组合检查。

正式包 `dist/staged-killer-hud-position/Local-Starter-0.1.0.zip` 已安装到 `dist/local-play`，SHA-256 `F39E0B175CBE0037719000222277BC4022CDEAB06FE6FC39AEA94E434E7E0E5F`。

体验包 `dist/ice-playtest-hud-position/Local-Starter-0.1.0.zip`，SHA-256 `2D7EFA2E98CC85C8800B1CDC2E050EA6C55901E8331EA8FDDDCA8BDF2B6CC73A`。两个包均无诊断脚本，体验版沿用已有数据目录。旧正式包与体验数据备份在 `dist/backups/killer-hud-position-20261117`。
