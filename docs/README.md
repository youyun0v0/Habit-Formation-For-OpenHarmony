# 项目说明

这是一个 HarmonyOS / 鸿蒙 6 原生自律打卡 App，用游戏化方式记录习惯、EXP、金币、热力图、阶段总结和成就。

## 已实现

- 今日打卡页
- 英语：15 新词 + 45 复习
- 日语：5 新词 + 30 复习
- 吉他：按分钟记录
- 阅读：按分钟记录
- 健身：完成 / 休息日 / 未完成
- 学习：按小时和分钟记录
- 站墙：完成 / 未完成
- EXP、金币、等级、称号
- 金币兑换娱乐预算
- 按习惯分技能树
- 周任务
- 总览热力图和单习惯热力图
- 周度、月度、年度阶段总结
- 本地文件与 Preferences 持久化
- Supabase 登录/同步接口占位

## 当前奖励规则

- EXP 和金币始终 1:1。
- 一个每日目标量 = 20 EXP + 20 金币。
- 完成一半 = 10 EXP + 10 金币。
- 完成 99% = 19.8 EXP + 19.8 金币。
- 达到每日目标后，额外获得 10 EXP + 10 金币。
- 超出目标后继续按完成量线性增长。
- 学习按 4 小时 = 20 EXP + 20 金币计算，不设每日达标奖励。
- 休息日只做记录，不给 EXP 或金币。
- 全清只用于成就和周任务统计，不再额外发奖励。

## Supabase 占位

第一版本地逻辑集中在：

- `entry/src/main/ets/services/GameRules.ets`
- `entry/src/main/ets/services/LocalStore.ets`
- `entry/src/main/ets/services/SupabaseClient.ets`
- `entry/src/main/ets/services/SyncQueue.ets`

接云同步时建议：

1. 在 Supabase 创建项目。
2. 执行 `docs/supabase_schema.sql`。
3. 在安全配置中填入 Supabase `projectUrl` 和 `anonKey`。
4. 在 `SupabaseClient.ets` 里实现邮箱验证码登录。
5. 把本地 `AppState` 拆成 `daily_logs`、`profiles`、`coin_transactions` 等表的 upsert。

不要把真实 token、私钥、邮箱验证码或个人数据提交到 GitHub。
