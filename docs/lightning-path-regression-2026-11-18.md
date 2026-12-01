# 雷道装备路径回归（2026-11-18）

## 复跑

在仓库根目录执行：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tests/lightning/run-lightning.ps1
```

依赖本机 `D:\steam\steamapps\common\Brotato\Brotato.exe`、工作区 `tools/local-loader/Brotato-local.pck` 和波间存档 `tools/shop-reload-fixed-appdata/Brotato`。每次新建 `tools/lightning-regression-<随机ID>`，复制存档并独立设置 APPDATA、LOCALAPPDATA；不写入来源存档。该脚本依赖本机文件，不能在全新机器上直接运行。输出含 `diagnostic`、`clean` ZIP、`appdata/Brotato/lightning-*.txt` 和第二进程启动前的 `wave-save-snapshot`。任一断言失败或进程超时返回非零。游戏在隐藏窗口运行，画面仍需手动验收。

诊断包仅在 ZIP 内给模组入口插入探针；干净包按源码原样打包，不含探针。两者没有安装或发布。商店测试清空副本中的武器，加入 10000 测试货币，把指定资源注入商品卡片，然后调用原版购买按钮和交易逻辑；这不代表自然刷出概率或正常经济可行性。元素加成测试只在隔离进程中临时增加 12 元素伤害，重算后即恢复。

## 新运行结果

两次完整独立运行均退出码 0，商店和重启阶段各为 `RESULT failures=0`：

- `tools/lightning-regression-d98d66edd5244865b5f20933f8e8ed4a`
- `tools/lightning-regression-3bc9ec5ecad4497597da8ad76acf0596`（最近一次）

日志在各目录 `appdata/Brotato/lightning-shop.txt`、`lightning-resume.txt` 和 `logs/godot.log`。检查范围和条件如下：

- **商店**：炸雷 I–IV 均已注册并进入对应品质的原版解锁池；雷翼已注册并进入解锁池。注入的四阶炸雷、一阶雷盾和雷翼均通过购买按钮扣款。雷翼数量为 1，速度从 0 到 12；原版有限物品统计确认达到 `max_nb=1`。这些检查没有证明自然采样概率，也没有证明人为强制注入第二件商品后按钮拒绝购买。
- **跨进程**：第二进程读取第一进程写入的波间存档，确认炸雷的武器 ID 和四个品质 `[0,1,2,3]`，以及雷翼数量 1、移速 12；随后进入战斗。重启快照保存在 `wave-save-snapshot`。
- **爆炸正向对照**：停止其他武器，用原版 `WeaponService.explode` 在两名测试敌人附近创建炸雷爆炸；两名敌人的生命各从 100000 降至 99980，证实测试目标、碰撞层和爆炸伤害链可工作。随后重置生命，避免对照污染正式断言。
- **真实武器路径**：在隔离进程关闭手动瞄准、停止新怪并清除已有敌人，只让一只炸雷武器发射一次；其原版自动索敌弹体实际碰到其中一个测试目标，接着两名目标均受伤。碰撞信号记录的直接伤害为 0：游戏的爆炸武器路径由碰撞创建爆炸，再由爆炸对目标结算伤害，不能将该 0 当成爆炸伤害。该断言要求恰好一发且命中测试目标，不因正向对照或雷盾反伤而放宽。
- **元素加成**：临时元素伤害 +12 时，所检查的已恢复炸雷武器计算伤害从 150 升至 162，之后恢复。此项验证武器伤害计算，不单独量化每个目标的爆炸伤害加成。
- **雷盾**：已恢复的雷盾处于激活状态；对玩家施加一次不可闪避的测试伤害后，指定敌人受到反伤。恢复雷盾处理后观察到自然过期并再次展开；角色护甲伤害系数在盾激活时为 0.75、过期时为 1。该数值是此存档和一阶盾的观察，不是所有品质和护甲组合的验证。

## 原失败的原因与日志

旧失败目录 `tools/lightning-regression-3497692821ab46b89ee4554bf2624e4f` 中，两目标均未记录伤害。后续轨迹显示弹体朝左飞、测试目标在右侧。检查复制存档的 `settings.json` 发现 `manual_aim=true`、`manual_aim_on_mouse_press=false`；隐藏窗口的鼠标手动瞄准覆盖了自动索敌。清除其他敌人而保留手动瞄准时仍向左发射；仅在隔离副本中关闭手动瞄准并布置可用目标后，单发真实碰撞及双目标伤害通过。旧用例没有证明生产武器故障。

`Amount of particles must be greater than 0` 有明确的源码路径：炸雷效果资源的 `base_smoke_amount=0`，原版 `WeaponService.explode` 将 `round(scale * base_smoke_amount)` 传入 `PlayerExplosion.set_smoke_amount`，后者赋给 `CPUParticles2D.amount`；本次日志确实出现该报错。该视觉相关错误未修复，实际烟雾表现待手动检查。

启动时 `Can't call non-static function 'duplicate' in script` 出现在 Mod Loader 安装脚本扩展日志之前；恢复源码中的 `addons/mod_loader/internal/script_extension.gd` 存在 `parent_script.duplicate()` 调用，是需要进一步确认的可能来源，当前日志没有脚本行号，不能确认唯一来源或影响。退出时还记录对象、资源和内存池清理错误，来源未确定；测试断言为绿不表示 Godot 日志无错误。

## 边界

未覆盖自然商店构筑、雷翼强制重复购买的完整 UI 路径、所有品质和护甲下的减伤、多目标反伤连锁、实时玩家操作、画面和音效。干净包未启动测试；正式模组文件和数值未修改。
