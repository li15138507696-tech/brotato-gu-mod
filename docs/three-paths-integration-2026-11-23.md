# 雷毒剑联合验证（2026-11-23）

最终产物：`dist/three-paths-20261123-205501/clean/Local-Starter-0.1.0.zip`。SHA-256：`4D5B63181F47FD85FC526C9B88F87CA404AD84DC491B10425BE3AB14F69CB90B`。同目录的 `start-clean.cmd` 使用独立 `play-appdata`、`play-localappdata`、本机 `tools/local-loader/Brotato-local.pck` 和 `--audio-driver Dummy`；它加载干净 ZIP，不注入探针。干净存档依原生商店和解锁机制获得内容，不预先装备物品。

生产包 324 个文件在测试后与当时源码逐文件一致，文件名检查无探针或测试文件；源码中未找到对 tests、tools、dist、brotato-project 或路径下 probe 的资源引用。运行器额外生成独立诊断 ZIP，只有该包注入 `tests/integration/shared/probe.gd`。其他代理继续修改源码时需要重新打包和验证。

## 联合诊断

运行 `powershell -NoProfile -ExecutionPolicy Bypass -File tests/integration/shared/run.ps1`：两次进程退出码均为 0，`test-appdata/Brotato/three-paths-save.txt` 和 `three-paths-restore.txt` 均为 `RESULT failures=0`。两个进程使用同一个独立存档、Dummy 驱动，探针显式静音主总线。

探针确认剑蛊、毒蛊、炸雷蛊、雷盾蛊和剑道两件配件、雷翼进入原生商店池；通过原生 API 装备这些资源，其中毒蛊还实际经过商店回收处理和购买按钮。第一进程在商店保存，第二进程恢复四件武器的 ID、等级、非空场景与属性及三件配件，然后进入战斗。两个进程均观察到自然生成的敌人以及剑、毒、雷自动触发。通过原生移除 API 移除雷翼后雷道状态清除；探针重新加入雷翼，再主动切回商店，毒运行对象被释放。

这不证明自然商店刷新一定出现指定物品、雷翼的商店出售按钮、战斗中卸下毒武器、自然波次结束、长时间平衡或视觉效果。上述装备主要由探针使用原生 API 加入；自然敌人和自动技能不是手动触发。中间一轮探针在移除雷翼后切回商店导致存档被覆盖，随后调整为切场景前重新加入雷翼；最终两进程结果如上。

## 干净包启动与日志

运行 `powershell -NoProfile -ExecutionPolicy Bypass -File tests/integration/shared/smoke-clean.ps1 -Bundle dist/three-paths-20261123-205501`，在新建隔离 APPDATA/LOCALAPPDATA 下以与启动器等效的 Dummy 参数启动干净包，日志出现注册完成信息，没有发现 `SCRIPT ERROR`、解析失败或资源加载失败。冒烟脚本结束时窗口关闭请求未使进程退出，因而强制停止了它；这不验证正常退出。该脚本直接使用与启动器等效的启动参数，并未通过双击 cmd 进行交互测试。Dummy 是虚拟音频输出；干净进程的主总线静音标志未单独测量。

干净和诊断日志仍有 loader 的 `Can't call non-static function 'duplicate' in script` 和首次启动 CrashReporter 找不到日志的错误；诊断进程结束时有对象和资源未释放错误，恢复进程另有控件焦点警告。这些错误并未修复；未见新的 `SCRIPT ERROR` 不等于所有错误已消除。未录制本次 GIF 或截图。
