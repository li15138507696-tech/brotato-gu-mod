# 商店杀招配方入口

原版商店标题行增加“杀招配方”按钮。打开中文可滚动弹窗，显示每招状态、每只必需蛊虫持有/所需数量和差额；已解锁后缺少组件显示封印，补齐后恢复。打开时暂停商店，关闭或按Esc恢复此前暂停状态；读取当前背包并沿用已有装备变更检查。

隔离实机检查：`tools/shop-recipe-test03-appdata/Brotato/shop-recipe-trace.txt` 16项通过；初次测试对延迟关闭的时机判断有误，已在等待下一帧后重测。冰火回归 `tools/shop-recipe-fire-appdata/Brotato/fire-trace.txt` 69项通过。按钮截图 `tools/shop-recipe-test03-appdata/Brotato/shop-recipe-button.png`，弹窗截图 `tools/shop-recipe-test03-appdata/Brotato/shop-recipe-dialog.png`。尚未进行手柄、其他模组或完整20波验收。
