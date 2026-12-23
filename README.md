# BuddyDaily

每天上午 9 点，尝试为 WorkBuddy 中文桌面客户端中当前登录的账号领取「Buddy 加油站」免费积分。时间按电脑本地时区计算。积分额度、有效期和活动资格以客户端为准。

**非官方试用版**。项目使用系统的辅助功能或 UI 自动化控件，不需要提供密码、Cookie 或 API 密钥。请先确认活动规则允许自动领取。共用电脑请注意当前账号。

## 下载与安装

在 [Releases](https://github.com/C0co-dress/BuddyDaily/releases) 选择对应的安装包，完整解压后再运行。GitHub 自动生成的 Source code 压缩包不含编译好的 Mac 应用。

| 系统 | 下载文件 | 操作 |
| --- | --- | --- |
| Windows 10 / 11 | [BuddyDaily-Windows.zip](https://github.com/C0co-dress/BuddyDaily/releases/download/v0.1.0-beta.1/BuddyDaily-Windows.zip) | 打开并登录 WorkBuddy，展开侧栏，运行 1-Check.cmd。识别成功后运行 2-Install.cmd，核对路径并输入 Y。 |
| macOS 12 及以上，Apple 芯片 | [BuddyDaily-macOS-arm64.zip](https://github.com/C0co-dress/BuddyDaily/releases/download/v0.1.0-beta.1/BuddyDaily-macOS-arm64.zip) | 确认 WorkBuddy 位于「应用程序」。双击 install.command，按提示在系统设置的「隐私与安全性 → 辅助功能」中允许 BuddyDaily，再返回终端按回车。 |

Windows 使用任务计划程序，安装后可运行 3-RunNow.cmd 立即尝试。Mac 使用用户级 LaunchAgent，安装或登录时已过 9 点会额外检查当天状态。两个版本都可能打开 WorkBuddy 窗口。

## 如何确认领取结果

保持电脑登录、解锁并联网，展开 WorkBuddy 侧栏。如果轮播未出现，点击头像进入「Buddy 加油站」，核对是否显示「今日已领取」。休眠、活动入口改版或权限不足可能导致漏领。

| 系统 | 日志 | 停用 |
| --- | --- | --- |
| Windows | `%LOCALAPPDATA%\BuddyDaily\status.log` | 运行 4-Uninstall.cmd |
| macOS | `~/Library/Application Support/BuddyDaily/status.log` | 运行 uninstall.command，再移除辅助功能权限 |

## 测试与限制

- **Windows** 已有用户在实机上验证成功，另通过 10 项模拟测试。
- **macOS** 依据 WorkBuddy 5.12.3 中文界面开发，已通过 8 项模拟测试，尚未验证从未领取到领取成功的完整流程。

若客户端提示与日志不一致，以客户端为准。

Mac 应用仅作本地签名，未经 Apple 公证。Windows 脚本未签名。如设备策略阻止运行，请遵循设备管理要求。Mac 用户也可安装 Xcode Command Line Tools 后，在源码目录运行 `./macOS/build.command` 编译并执行测试。Windows 判断逻辑可用 `powershell -NoProfile -File Windows/BuddyDaily.ps1 -Mode Test` 测试。
