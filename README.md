# Habit RPG

一个 HarmonyOS / 鸿蒙 6 原生自律打卡应用，用游戏化方式记录每日习惯、经验、金币、阶段总结和热力图。

## 功能

- 今日习惯打卡：英语单词、日语单词、吉他、阅读、健身、学习、站墙
- 奖励系统：EXP 与金币始终 1:1
- 金币兑换：10 金币 = 1 元娱乐预算
- 成就页：总览热力图、各习惯热力图、周/月/年阶段总结、成就徽章
- 技能树：按习惯累计成长等级
- 周任务：统计本周目标进度
- 本地持久化：数据保存在应用私有目录
- 云同步预留：Supabase 客户端和数据库 schema 已保留占位

## 奖励规则

- 一个每日目标量 = 20 EXP + 20 金币
- 完成一半 = 10 EXP + 10 金币
- 完成 99% = 19.8 EXP + 19.8 金币
- 达到每日目标后，额外获得 10 EXP + 10 金币
- 超出目标后继续按完成量线性增长
- 学习按 4 小时 = 20 EXP + 20 金币计算，不设每日达标奖励
- 休息日只做记录，不给 EXP 或金币
- EXP 不可消费，金币可以兑换娱乐预算

## 技术栈

- HarmonyOS / OpenHarmony ArkTS
- ArkUI Stage 模型
- DevEco Studio
- 本地文件 + Preferences 持久化

## 本地运行

1. 安装 DevEco Studio。
2. 用 DevEco Studio 打开本项目根目录。
3. 等待 SDK 和 Hvigor 同步完成。
4. 连接鸿蒙设备。
5. 在 DevEco Studio 中配置本机签名。
6. 运行 `entry` 模块。

## GitHub 安全说明

这个仓库保留的是公开安全版本，不包含个人签名证书、签名密码、本机路径、构建产物或本地 App 数据。

不要提交以下内容：

- `local.properties`
- `.idea/`
- `.hvigor/`
- `entry/build/`
- `.p12`、`.cer`、`.p7b` 等签名文件
- 含有真实 token、密钥、邮箱验证码或个人打卡数据的文件

如果 DevEco Studio 自动把签名信息写回 `build-profile.json5`，上传前需要确认没有证书路径和密码。

## 云同步

`docs/supabase_schema.sql`、`SupabaseClient.ets`、`SyncQueue.ets` 目前是云同步占位代码。接入真实 Supabase 项目时，应使用环境隔离和 Row Level Security，不要把真实密钥硬编码到仓库里。

## License

MIT
