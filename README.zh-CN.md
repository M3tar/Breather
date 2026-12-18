<p align="center">
  <img src="assets/readme/hero-hybrid-zh-cn.png" width="100%" alt="Breather，陪你专注，也提醒你休息的 macOS 菜单栏应用">
</p>

<p align="center">
  <a href="README.md">English</a> / <a href="README.zh-CN.md"><strong>简体中文</strong></a>
</p>

<p align="center">
  <a href="https://github.com/M3tar/Breather/releases/latest">
    <img src="https://img.shields.io/github/v/release/M3tar/Breather?style=flat-square&color=2BA87C&label=%E6%9C%80%E6%96%B0%E7%89%88%E6%9C%AC" alt="最新版本">
  </a>
  <img src="https://img.shields.io/static/v1?label=macOS&message=15%2B%20%28Apple%20%E8%8A%AF%E7%89%87%20%2F%20Intel%29&color=475569&style=flat-square" alt="支持 macOS 15 及以上版本，Apple 芯片与 Intel Mac">
  <a href="LICENSE">
    <img src="https://img.shields.io/static/v1?label=%E8%AE%B8%E5%8F%AF%E8%AF%81&message=MIT&color=475569&style=flat-square" alt="MIT 许可证">
  </a>
</p>

<p align="center">
  <a href="https://breather.m3tar.party/zh/"><strong>访问 Breather 官网</strong></a>
</p>

<p align="center">
  <a href="https://github.com/M3tar/Breather/releases/latest"><strong>下载 Breather DMG</strong></a> / <a href="#使用-homebrew">Homebrew 安装</a> / <a href="#版本更新">版本更新</a>
</p>

---

我做了一款 macOS 菜单栏久坐提醒工具。平时一忙起来，常常一晃就坐了好几个小时，时间一长眼睛和身体都吃不消。

于是有了 Breather。它平时安静地待在菜单栏里；到时间了，就在每台显示器上给休息留一小段时间。站起来、喝口水、看看远处，回来再继续。

**按场景浏览**　[工作时看计时](#工作节奏一眼看清) / [到点时休息](#休息主题) / [休息后看记录](#回看最近的休息)

## ✨ 功能特色

| 功能 | 体验亮点 |
| --- | --- |
| 🫧 **菜单栏轻量常驻** | 安静待在菜单栏，点开即看剩余时间，可随时暂停、定时恢复或立刻休息。 |
| 🦖 **九种全屏休息主题** | 覆盖所有外接显示器，包含自然光影、雨雪风景、像素动画等 9 种画面，支持全屏预览及提示语、音效搭配。 |
| 🔔 **休息前提前提醒** | 默认在休息前 20 秒发送系统通知，避免突然全屏打断手头的事；提前量可调整，也可以关闭。 |
| ⏳ **按你的节奏休息** | 支持延后、跳过或开启严格模式，忙时不打断，连续错过时给出温和提示。 |
| 💤 **离开自动计为休息** | 锁屏或睡眠达到设定时长（默认 5 分钟），回来直接开始新一轮工作计时；也可选无键鼠操作识别。 |
| 📽️ **屏幕镜像自动暂停** | 通过 AirPlay 或有线连接镜像屏幕时自动暂停计时，避免演示途中弹出全屏提醒。 |
| ⌨️ **全局快捷键** | 在其他应用里也能一键立即休息、暂停或继续计时、重新开始工作计时，或开关菜单栏浮窗。 |
| 🗓️ **本机 30 天休息记录** | 用 7 天柱状图和 30 天日历回看休息、跳过与延后明细，数据仅保存在这台 Mac 上。 |
| 🎨 **11 款配色与 9 款图标** | 提供 11 款浮窗配色和 9 款内置菜单栏图标，可按桌面风格与浅深色外观自由搭配。 |
| 🔄 **静默检查正式版更新** | 后台自动检查正式版更新，有新版本时可在「关于」页直接前往 GitHub 下载。 |

![月夜山景上的 Breather 全屏休息倒计时](screenshots/rest-overlay-moon.jpg)

## 📦 下载与安装

需要 **macOS 15 或更高版本**，通用 DMG 支持 Apple 芯片与 Intel Mac。

### 使用 Homebrew

```sh
brew install --cask M3tar/tap/breather
```

安装后，从“应用程序”打开 Breather。更新使用：

```sh
brew update
brew upgrade --cask M3tar/tap/breather
```

### 下载 DMG

前往 [GitHub Releases](https://github.com/M3tar/Breather/releases/latest) 下载最新 DMG，打开后将 **Breather** 拖入 **Applications（应用程序）**，再从应用程序文件夹启动。

> [!TIP]
> **首次启动提示**：Breather 尚未使用 Apple Developer ID 签名，也未通过 Apple 公证，请仅从本项目的 GitHub Releases 或上述 Homebrew tap 安装。
>
> 如果 macOS 阻止首次启动，请先尝试打开一次 Breather，再前往 **系统设置 → 隐私与安全性 → 安全性**，点击 **仍要打开**。详情见 [Apple 的相关说明](https://support.apple.com/zh-cn/guide/mac-help/open-a-mac-app-from-an-unknown-developer-mh40616/mac)。

<details>
<summary><strong>已有安装迁移、校验与自动更新说明</strong></summary>

- **Homebrew 校验与迁移**：Homebrew 会下载原始 Release DMG 并核对校验值。从手动安装改用 Homebrew 时，请先退出应用、移出旧副本并保留备份。升级、迁移与卸载方法见 [tap 安装说明](https://github.com/M3tar/homebrew-tap#install)。
- **自动检查更新**：应用只检查正式版更新，会在后台自动检查，也可以在“设置 → 关于”手动检查。0.6.0 起，GitHub API 请求失败时会尝试静态更新清单，仍需能够连接 GitHub。手动安装的用户，下载新 DMG 后替换应用即可。

</details>

<a id="工作节奏一眼看清"></a>
## 🫧 工作节奏，一眼看清

菜单栏浮窗集中展示当前阶段、剩余时间和下一步操作。你可以暂停、继续、重置计时，或立即休息；忙的时候，也可以延后或跳过休息。

<p align="center">
  <a href="screenshots/timer-popover-running-jade.jpg"><img src="screenshots/timer-popover-running-jade.jpg" width="31%" alt="Breather 正在进行工作计时"></a>
  <a href="screenshots/timer-popover-mirroring-light.jpg"><img src="screenshots/timer-popover-mirroring-light.jpg" width="31%" alt="Mac 进入显示器镜像后，Breather 自动暂停计时"></a>
  <a href="screenshots/timer-popover-paused-jade.jpg"><img src="screenshots/timer-popover-paused-jade.jpg" width="31%" alt="Breather 手动暂停状态与继续计时操作"></a>
</p>

<p align="center"><sub>左：工作中　/　中：镜像暂停　/　右：手动暂停（点击图片查看原尺寸）</sub></p>

<a id="回看最近的休息"></a>
## 🗓️ 回看最近的休息

休息不是打卡任务，但偶尔回头看看，能知道最近是不是坐得太久。打开「设置 → 休息记录」即可查看：

- **双视图回看**：在 7 天柱状图里看每天休息和跳过次数，或切到「最近 30 天」日历看整月节奏，选中任意一天可查看每条记录的时间与来源。
- **延后痕迹一目了然**：7 天图和 30 天日历用“顺时针时钟”标记「全部延后」的日期；点开当天记录，能看到每轮休息延后了几次、累计延后多久。
- **仅存本机**：休息记录自 0.7.0 起提供，只保存在这台 Mac 上，保留今天和之前 29 天。

<p align="center">
  <a href="screenshots/break-history-7d-dark.zh-CN.png"><img src="screenshots/break-history-7d-dark.zh-CN.png" width="48%" alt="深色七天柱状图及 12 月 2 日的六条休息记录"></a>
  <a href="screenshots/break-history-30d-dark.zh-CN.png"><img src="screenshots/break-history-30d-dark.zh-CN.png" width="48%" alt="深色 30 天日历，按日期显示休息与跳过次数，以及所选日期的记录"></a>
</p>

<p align="center"><sub>左为七天柱状图，右为 30 天日历。实机截图使用示例数据，点击可放大。</sub></p>

<details>
<summary><strong>查看「全部延后」在七天图和日历中的样子</strong></summary>

<p align="center">
  <a href="screenshots/break-history-snoozed-7d-dark.zh-CN.png"><img src="screenshots/break-history-snoozed-7d-dark.zh-CN.png" width="48%" alt="深色七天柱状图，并列展示无记录、全部跳过、全部延后和休息与跳过都有的日期"></a>
  <a href="screenshots/break-history-snoozed-30d-dark.zh-CN.png"><img src="screenshots/break-history-snoozed-30d-dark.zh-CN.png" width="48%" alt="深色 30 天日历选中 12 月 3 日，当天七轮休息共延后 13 次"></a>
</p>

<p align="center"><sub>左为七天柱状图，右为 30 天日历。展示全部延后的 12 月 3 日。点击可放大。</sub></p>

</details>

如果提醒弹出前你刚刚离开活动过，在全屏提醒中点「我刚休息过」，即可直接记一次休息并开始下一轮工作计时（仅在允许跳过休息且未开启严格模式时显示）。

<a id="休息主题"></a>
## 🎨 九种全屏休息主题

九种画面，留给不同心情的休息。在“设置 → 休息界面”选择主题、提示语和声音；通过底部的“全屏预览”随时体验动态效果，不影响当前工作计时。

休息时默认显示“锁屏”按钮，可以在“设置 → 计划 → 休息操作”中关闭。锁屏时长是否计为完成休息，遵循当前的自动休息设置。

<p align="center">
  <a href="screenshots/rest-pixel-roam-light-render.png"><img src="screenshots/rest-pixel-roam-light-render.png" width="48%" alt="像素漫游浅色休息界面的实际组件渲染"></a>
  <a href="screenshots/rest-pixel-roam-dark-render.png"><img src="screenshots/rest-pixel-roam-dark-render.png" width="48%" alt="像素漫游深色休息界面的实际组件渲染"></a>
</p>

<p align="center"><sub>像素漫游的浅色与深色效果（实际组件渲染）。点击图片查看原尺寸。</sub></p>

[![休息主题设置，展示九种主题与全屏预览入口](screenshots/rest-theme-picker.zh-CN.png)](screenshots/rest-theme-picker.zh-CN.png)

<p align="center"><sub>休息主题选择（点击图片查看原尺寸）</sub></p>

做这些画面时，我把喜欢的日常也放了进去：游戏里的小恐龙、睡前的窗帘、夜里吹进来的风，还有一列想去远方的火车。

### 🦖 从喜欢的东西开始

**此刻留白：** 最早的一版，想做得简单、克制一点。里面也留着我喜欢《星露谷物语》时的心情：忙完以后，幸好还有一个地方可以歇一歇。

**像素漫游：** 我一直喜欢 Chrome 那只小恐龙，于是把它调成绿色，放进了 Breather。它会自己漫步、跳过仙人掌，没有分数，也不会失败。

### 🌙 窗帘、月光与晚风

**幕间休息：** 某晚睡前拉窗帘时想到：窗帘的开合，很像舞台的开幕与谢幕。工作和休息，也可以有这样一个轻轻的转场。

**月夜静栖：** 设计时正好临近中秋，想到团圆，就想在天空挂一轮圆圆的月亮。

**窗边叶影与晴日叶舞：** 许多做 Breather 的夜晚，我会把窗打开。微风吹过树叶，在墙上留下影子；夜晚与晴日的两个画面，就从这里来。

<p align="center">
  <a href="screenshots/rest-curtain-countdown.png"><img src="screenshots/rest-curtain-countdown.png" width="48%" alt="幕间休息的深绿色帷幕画面，中央显示倒计时与提示语"></a>
  <a href="screenshots/rest-leaves-countdown.png"><img src="screenshots/rest-leaves-countdown.png" width="48%" alt="窗边叶影的浅色画面，中央显示倒计时与提示语"></a>
</p>

<p align="center"><sub>左：幕间休息　/　右：窗边叶影（点击图片查看原尺寸）</sub></p>

### 🌧️ 雨声和落雪

**窗前听雨：** 有时休息，我会闭上眼睛。所以除了雨景，也加入持续的雨声；不用看屏幕，也能听着雨慢慢放松。

**雪落无声：** 有晴天、雨天，也该有雪天。感谢 beining 同学提供背景图；他分享的沙漠落雪画面给了我灵感。

[![雪落无声的全屏休息界面，沙漠上飘雪并显示倒计时与休息操作](screenshots/rest-snow-countdown.png)](screenshots/rest-snow-countdown.png)

<p align="center"><sub>雪落无声 / 全屏休息界面（点击图片查看原尺寸）</sub></p>

### 🚂 去远方

**云海列车：** 列车从云海驶过，像动漫里的远行一样自由。愿我们一直保有一点出发的勇气，也一直年轻。

[![云海列车的全屏休息界面，中央显示倒计时与休息操作](screenshots/rest-cloud-train-countdown.png)](screenshots/rest-cloud-train-countdown.png)

<p align="center"><sub>云海列车 / 全屏休息界面（点击图片查看原尺寸）</sub></p>

## ⚙️ 原生设置，保持安静

所有选项按使用频率整理，打开设置直接进入“计划”，常用安排一眼可见，不把界面堆满复杂开关：

- **周期改动整组生效**：工作、短休息与自动休息的改动统一由“立即应用”或“下个周期”控制，不会出现一半用旧规则、一半用新规则的情况。
- **状态就地可见**：休息前通知旁可直接查看系统通知状态，自动休息支持按秒设置，四项全局快捷键在「通用」里按需配置（默认不占用任何键位）。
- **按页独立恢复默认**：“计划”“菜单栏”“休息界面”可分别恢复默认；确认前会列出将重置的内容，其他页面不受影响。
- **三语即时切换**：支持简体中文、繁体中文、英文及跟随系统，切换后立即更新界面，无需重启。

[![Breather 计划设置，展示自动休息时长与修改生效时间](screenshots/settings-schedule.zh-CN.png)](screenshots/settings-schedule.zh-CN.png)

<p align="center"><sub>自定义计划配置示例，部分修改将在下个周期生效（点击图片查看原尺寸）。</sub></p>

### 短休息与自动休息如何配合

短休息时长控制全屏休息的倒计时；自动休息时长控制锁屏、睡眠或无操作持续多久后，才算作完成一次休息。核心规则只有三条：

- **锁屏或睡眠会暂停短休息**：返回时，若锁屏或睡眠时间达到本周期的自动休息设定时长，则视为完成休息并开始新一轮工作计时；未达到或已关闭识别，则继续锁屏前剩余的短休息时间。
- **自动时长不短于短休息，整组同步生效**：提高短休息时长时，已保存的自动休息时长会同步抬高；两者及识别方式的改动，统一按所选的“立即应用”或“下个周期”整组生效。
- **休息记录有 2 小时统计上限**：锁屏或睡眠达到自动休息门槛且离开不足 2 小时，返回时记一次休息（跨午夜记在返回当天）；离开满 2 小时（如整夜睡眠），计时规则不变，但休息次数不增加。

<details>
<summary><strong>📐 查看规则流程图、锁屏 1 分钟示例与无操作说明</strong></summary>

#### 1. 时长联动与生效时机

```mermaid
flowchart TD
    S[设置短休息时长] --> M{自动计为休息}
    M -->|关闭| OFF[不自动识别休息]
    M -->|锁屏或睡眠| L[自动时长不能短于短休息]
    M -->|锁屏、睡眠或无操作| I[自动时长不能短于短休息<br/>且至少 60 秒]
    L --> T[按秒设置自动休息时长]
    I --> T
    T --> E{修改生效时间}
    OFF --> E
    E -->|下个周期| NEXT[本周期保留原配置<br/>下个周期整组生效]
    E -->|立即应用| NOW[整组应用新配置<br/>重新计算当前阶段倒计时]
```

例如，本周期短休息 **60 秒**、自动休息 **120 秒**。将短休息改为 **180 秒**后，已保存的自动时长也会提高到 **180 秒**。选择“下个周期”时，本周期仍按 **60 / 120 秒**执行，下个周期才按 **180 / 180 秒**执行。单独修改自动时长或识别方式，也遵循同一生效时间。

#### 2. 锁屏 1 分钟示例

例如，短休息还剩 **20 秒**时锁屏，**1 分钟（60 秒）**后回来。这一分钟里，短休息倒计时一直暂停，因此剩余时间仍是 20 秒。解锁后，再根据本周期的自动休息配置决定是否算完成休息：

```mermaid
flowchart TD
    START[短休息还剩 20 秒] --> LOCK[锁屏 60 秒<br/>短休息倒计时暂停，仍剩 20 秒]
    LOCK --> UNLOCK[解锁返回]
    UNLOCK --> MODE{本周期的自动休息配置}
    MODE -->|设为 60 秒| MET[锁屏 60 秒已达标]
    MODE -->|设为 120 秒| UNMET[锁屏 60 秒未达标]
    MODE -->|关闭识别| OFF[不自动判定完成休息]
    MET --> FRESH[视为完成休息<br/>开始新的工作周期]
    UNMET --> RESUME[继续剩余的 20 秒短休息]
    OFF --> RESUME
```

这里的 **120 秒**是“锁屏多久才能算完成休息”的门槛。锁屏只持续了 60 秒，尚未达标，所以继续之前暂停的 20 秒短休息。

#### 3. 选择“包含无操作”识别方式时

短休息结束后会正常开始工作计时。若持续没有键盘或鼠标操作，累计无操作时间达到设定时长（含短休息期间），会被视为完成休息，并等待下次键鼠操作后开始新的工作计时。

阅读或看视频时，可能长时间不操作键盘或鼠标，因此也会触发自动休息识别。若不希望如此，可选择“锁屏或睡眠”。

以上以没有手动暂停、屏幕镜像等其他暂停原因为前提；其他暂停原因仍存在时，不会强行恢复计时。

</details>

### 主题色与菜单栏图标

在“设置 → 菜单栏”挑选弹窗主题色与内置图标，按你的桌面和浅深色习惯搭配即可。

<p align="center">
  <a href="screenshots/settings-theme-picker.jpg"><img src="screenshots/settings-theme-picker.jpg" width="48%" alt="菜单栏弹窗主题色选项"></a>
  <a href="screenshots/settings-menu-bar-icon-picker.zh-CN.png"><img src="screenshots/settings-menu-bar-icon-picker.zh-CN.png" width="48%" alt="菜单栏图标选择器，展示九种内置图标"></a>
</p>

<p align="center"><sub>左：弹窗主题色　/　右：菜单栏图标（点击图片查看原尺寸）</sub></p>

## 📌 已知限制

- **会议软件共享暂不支持自动识别**：自动暂停支持 AirPlay 和有线连接的同画面镜像，扩展桌面除外。腾讯会议、飞书、Zoom、Microsoft Teams 等软件共享屏幕时，请手动暂停 Breather，也可以设置自动恢复时间。
- **桌面通知由系统控制**：如果没有看到提前提醒，可在“设置 → 通用”检查授权与桌面提醒状态。
- **显示器插拔可能短暂停顿**：这仍是后续性能观察项。

## 💌 反馈与日志

哪里用着顺手，或者哪里打扰了你，都欢迎通过“设置 → 关于”中的邮件或 [GitHub Issues](https://github.com/M3tar/Breather/issues) 告诉我。

遇到计时异常时，可在“设置 → 关于 → 反馈”的“运行日志”一行导出日志并选择保存位置。日志默认开启，仅保存在本机，最多占用 20 MB（达到上限后自动滚动清理旧记录），绝不自动上传；你也可以随时关闭或清除日志，已导出的文件不受影响。

<a id="版本更新"></a>
## 📝 版本更新

每版主要变化如下，点击版本号查看完整更新与下载。

| 版本 | 主要更新 |
| --- | --- |
| [0.9.0](https://github.com/M3tar/Breather/releases/tag/v0.9.0) | 休息时可一键锁屏，严格模式下也能使用。可从「关于」打开官网。修复菜单栏倒计时慢一秒、休息明细和更新摘要出现多余滚动条，以及 macOS 15 启动台图标偏大、四角为直角的问题。 |
| [0.8.0](https://github.com/M3tar/Breather/releases/tag/v0.8.0) | 7 天图和 30 天日历用“顺时针时钟”标记「全部延后」的日期。休息明细显示延后次数、累计延后时间和超时后的补休情况。「通用」支持自定义全局快捷键，设置侧栏改用单色图标。 |
| [0.7.0](https://github.com/M3tar/Breather/releases/tag/v0.7.0) | 新增休息记录和「我刚休息过」，升级后可在设置侧栏查看本版更新。修复长时间休息时雨滴停住、小恐龙提前停步的问题，并改进全屏休息的淡入效果。 |
| [0.6.0](https://github.com/M3tar/Breather/releases/tag/v0.6.0) | 新增运行日志，支持导出和清除；可单独恢复“计划”“菜单栏”或“休息界面”的默认设置。自动休息支持秒级配置，相关设置统一生效；更新检查增加备用清单，改进主题预览、云海列车调速与操作反馈。 |
| [0.5.0](https://github.com/M3tar/Breather/releases/tag/v0.5.0) | 三种界面语言、独立菜单栏设置页；改进休息识别与通知提示，降低后台 CPU 占用，补充 Homebrew 安装说明。 |
| [0.4.0](https://github.com/M3tar/Breather/releases/tag/v0.4.0) | 后台检查更新，在菜单栏与设置中轻量提示；主题卡片增加动态标记。 |
| [0.3.0](https://github.com/M3tar/Breather/releases/tag/v0.3.0) | 九种休息主题、多显示器与预览体验；新增“关于”页和反馈入口。 |
| [0.2.0](https://github.com/M3tar/Breather/releases/tag/v0.2.0) | 原生设置重构、镜像保护，以及暂停、通知与规则生效体验改进。 |
| [0.1.0](https://github.com/M3tar/Breather/releases/tag/v0.1.0) | 首个公开预览版，包含计时与全屏休息体验。 |

## 🛠️ 从源码构建

需要 **macOS 15+** 与 **Xcode 16+（Swift 6.0+）**。

克隆仓库并打开 `Breather.xcodeproj`，在 Xcode 中选择 **Breather** Scheme，然后按 `Command + R`：

```sh
git clone https://github.com/M3tar/Breather.git
cd Breather
open Breather.xcodeproj
```

Xcode Debug 构建使用独立名称 **Breather Debug** 和 Bundle ID `com.mercury.breather.debug`；安装版使用 `com.mercury.breather`。两者的设置和通知权限相互独立。

<details>
<summary><strong>项目结构与命令行工具</strong></summary>

`Core` 保存设置、休息规则与计时调度；`System` 处理电脑活动、镜像、通知、声音和登录项；`Features` 按菜单栏、休息界面与设置拆分界面。资源与三种语言的翻译位于 `Resources`。

也可以运行 Swift Package 可执行目标：

```sh
swift run Breather
```

使用命令行构建 Xcode 工程：

```sh
xcodebuild \
  -project Breather.xcodeproj \
  -scheme Breather \
  -configuration Debug \
  -derivedDataPath build/DerivedData \
  CLANG_MODULE_CACHE_PATH=build/ModuleCache \
  build
```

生成压缩的发布 DMG。前两条命令为当前工作目录配置 Finder 布局工具，只需执行一次。安装和运行 Breather 无需这些工具。

```sh
python3 -m venv build/dmg-tools
build/dmg-tools/bin/python -m pip install ds-store==1.3.4 mac-alias==2.2.4
./scripts/build-dmg.sh 0.9.0
```

安装包会写入 `dist/Breather-0.9.0.dmg`。如果开发机积累了旧的发布版注册记录，可以检查并修复 LaunchServices：

```sh
./scripts/reset-local-release-registration.sh --dry-run
./scripts/reset-local-release-registration.sh --apply
```

修复工具只会修改 LaunchServices 注册，不会删除应用或设置。

</details>

## 📄 许可证

Breather 源代码采用 [MIT License](LICENSE) 开源。Breather 原创图标由 M3tar 绘制；内置声音与背景图片的版权归各自权利人所有，这些素材不适用于源代码所采用的许可证。

雨、雪主题使用的部分着色器几何适用 CC BY-NC-SA 3.0，包含非商业使用限制；云海列车着色器与蓝噪声图片也不属于源代码的 MIT 授权范围。

<details>
<summary><strong>第三方素材归属与许可</strong></summary>

例外：`RainGlassMetalBackdrop.swift` 中的 Heartfelt 雨滴几何改编自 Martijn Steinrucken / BigWings 于 2017 年创作的 [Heartfelt](https://www.shadertoy.com/view/ltffzl)，适用 [CC BY-NC-SA 3.0](https://creativecommons.org/licenses/by-nc-sa/3.0/)，不属于 MIT 授权，依该许可不可用于商业用途。Metal 移植及蓝灰色背景属于修改；原 Shadertoy 的背景图片未收录。

`SnowfallMetalBackdrop.swift` 中的雪花几何是 Andrew Baldwin / baldand 于 2013 年创作的 [Just snow](https://www.shadertoy.com/view/ldsGDn) 的 Metal 移植，同样适用 [CC BY-NC-SA 3.0](https://creativecommons.org/licenses/by-nc-sa/3.0/)，不属于 MIT 授权，依该许可不可用于商业用途。应用在雪景下方使用压缩后的沙漠照片，鼠标偏移固定为零。

云海列车主题 `CloudTrainMetalBackdrop.swift` 改编自 mdb 的 [Up in the Cloud Sea](https://www.shadertoy.com/view/Ndc3zl)。蓝噪声 PNG 取自 [Cloudglen Express 研究项目](https://github.com/HoytXU/cloudglen_express)。原着色器和该 PNG 属于第三方素材，不在 Breather 的 MIT 授权范围内。原着色器的 `iChannel1` 叠加纹理未收录。

</details>
