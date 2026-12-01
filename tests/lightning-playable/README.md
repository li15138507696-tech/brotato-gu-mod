# 雷狱·换极：隔离试玩

双击 `start-visible.cmd`，进入隔离测试战斗后按 F8 施放。脚本从既有种子复制独立存档，动态构建仅用于该次运行的诊断 ZIP，采用 Dummy 音频驱动并静音主总线；正式模组和日常存档不写入。隔离存档本身会由游戏正常写入。隐藏窗口启动验证进入战斗，并用模拟 F8 事件验证施放；尚未进行人工按键体验。

`powershell -ExecutionPolicy Bypass -File tests/lightning-playable/run.ps1 -Mode controlled`

`powershell -ExecutionPolicy Bypass -File tests/lightning-playable/run.ps1 -Mode natural`

每条轨道在其开始时间 0.75、1.72、2.69 秒后，第 0.30 秒起至 0.64 秒之前生效。判定线段从源向汇按 `(age-0.30)/0.34` 逐渐延伸，距离不超过 22 游戏单位的敌人每轨至多受击一次；预警、未亮部分、间隙和退场余光不伤害。终段 4.45–4.57 秒在施放中心 85 游戏单位内独立判定一次。每次使用原生伤害接口，固定测试伤害 12，施放者的 player_index；不包含控制效果。只遍历敌人列表并排除魅惑敌人与树（包括腐化树）；普通树及中立单位不在敌人列表中。

受控追踪在 `dist/lightning-playable/controlled/trace.txt`；隐藏启动验证在 `dist/lightning-playable/smoke/trace.txt`。自然波试验观察原生敌人的位置与速度，在预测其会靠近上轨时施放并通过模拟按键短距离向下移动；不生成或传送敌人，其他原有能力仍在运行。最多等待 25 秒选取候选，未找到时仍施放并注明。三次独立结果分别在 `dist/lightning-playable/natural-trial1/` 至 `natural-trial3/`。

第三次记录到轨道 2 对一个自然敌人造成 12 点伤害；两次穿越上轨均不在上轨导通窗口内，且与命中敌人不是同一个，因此 **尚未证明玩家移动诱敌跨过导通轨道**。追踪的 `DEMONSTRATION` 会明确区分没有命中、没有同一敌人的导通穿越，以及观察到同一敌人导通穿越与命中；即使观察到后者，也不单凭相关性证明移动造成穿越。GIF 是约 50ms 间隔采集的真实视口帧，受性能影响，不是精确时钟录像。测试日志显示 Steam 初始化失败后以无 Steam 模式继续。