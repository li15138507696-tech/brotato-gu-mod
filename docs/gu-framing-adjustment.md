# 蛊虫游戏内显示调整

用户澄清：需要游戏内显示更饱满协调，不是修改虫子形体。已恢复火蛇蛊原先图画的引用；v3胖虫样稿保留但不使用。对文件名包含 `_gu` 的虫体和图标，在加载时按可见区域去除多余透明画布，保留少量边距、等比缩放并居中。未改变原素材文件或攻击特效贴图。适用于战斗虫体和使用该图片加载器的蛊虫图标。

独立游戏 `tools/gu-frame-check-appdata/Brotato/fire-trace.txt` 的69项检查通过；战斗截图 `tools/gu-frame-check-appdata/Brotato/ice-fire-battle.png` 可供参考。尚未逐一验收商店或用户界面的显示。测试包 `dist/fire-playtest-framing`，正式候选包 `dist/staged-gu-framing`；运行中的游戏尚未更换。
