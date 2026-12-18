<p align="center">
  <img src="assets/readme/hero-hybrid.png" width="100%" alt="Breather balances focused work and intentional rest on macOS">
</p>

<p align="center">
  <a href="README.md"><strong>English</strong></a> / <a href="README.zh-CN.md">简体中文</a>
</p>

<p align="center">
  <a href="https://github.com/M3tar/Breather/releases/latest">
    <img src="https://img.shields.io/github/v/release/M3tar/Breather?style=flat-square&color=2BA87C&label=release" alt="Latest release">
  </a>
  <img src="https://img.shields.io/static/v1?label=macOS&message=15%2B%20%28Apple%20Silicon%20%26%20Intel%29&color=475569&style=flat-square" alt="Requires macOS 15 or later on Apple silicon and Intel Macs">
  <a href="LICENSE">
    <img src="https://img.shields.io/static/v1?label=license&message=MIT&color=475569&style=flat-square" alt="MIT License">
  </a>
</p>

<p align="center">
  <a href="https://breather.m3tar.party/en/"><strong>Website</strong></a>
</p>

<p align="center">
  <a href="https://github.com/M3tar/Breather/releases/latest"><strong>Download Breather DMG</strong></a> / <a href="#install-with-homebrew">Install with Homebrew</a> / <a href="#release-history">Release history</a>
</p>

---

I built a macOS menu bar break reminder for long hours at the desk. Once I get busy, hours go by before I know it, and over time it wears on my eyes and body.

So Breather stays quietly in the menu bar. When it is time for a break, it gives every connected display a little space to slow down. Stand up, drink some water, look into the distance, and come back when you are ready.

**Explore by moment**　[While you work](#see-your-rhythm-at-a-glance) / [When a break starts](#rest-themes) / [After a break](#look-back-at-your-breaks)

## ✨ Highlights

| Feature | What you get |
| --- | --- |
| 🫧 **Quiet menu bar timer** | Stays out of your way in the menu bar. Check time left, pause with an optional resume time, or start a break right away. |
| 🦖 **Nine full-screen break themes** | Covers every connected display with nine scenes—landscapes, light and weather, and playful pixel art—with full-screen preview, prompts, and sound. |
| 🔔 **Advance reminders** | Sends a heads-up 20 seconds before a break by default so the full-screen overlay never catches you mid-thought. Adjust the lead time or turn it off. |
| ⏳ **Flexible break pacing** | Snooze, skip, or turn on strict mode. Stay in flow when it counts, with a gentle nudge if you miss several breaks in a row. |
| 💤 **Automatic break recognition** | Lock your Mac or put it to sleep for the set duration (5 minutes by default) to start a fresh work timer when you return, with optional inactivity detection. |
| 📽️ **Pause during screen mirroring** | Automatically pauses the timer during AirPlay or wired display mirroring so a full-screen reminder never interrupts your presentation. |
| ⌨️ **Global shortcuts** | Start a break, pause or resume, restart the work timer, or toggle the menu bar popover from any app. |
| 🗓️ **Private 30-day break history** | Review breaks, skips, and snooze details in a 7-day chart or 30-day calendar—stored only on this Mac. |
| 🎨 **11 palettes & 9 icons** | Pick from 11 popover color palettes and 9 built-in menu bar icons to match your desktop in light or dark mode. |
| 🔄 **Quiet release checks** | Automatically checks for stable releases in the background. When a new version is out, jump straight to the GitHub download page from About. |

![A Moment of Quiet full-screen break over a pixel-art mountain landscape](screenshots/rest-overlay-classic.en.png)

## 📦 Download and install

Requires **macOS 15 or later**. The universal DMG supports both Apple silicon and Intel Macs.

### Install with Homebrew

```sh
brew install --cask M3tar/tap/breather
```

Then open Breather from Applications. To update:

```sh
brew update
brew upgrade --cask M3tar/tap/breather
```

### Download the DMG

Download the latest DMG from [GitHub Releases](https://github.com/M3tar/Breather/releases/latest), open it, and drag **Breather** into **Applications**. Launch it from Applications.

> [!TIP]
> **First launch:** Breather is not yet signed with an Apple Developer ID or notarized by Apple. Install only from this project's GitHub Releases or the Homebrew tap above.
>
> If macOS blocks the first launch, try opening Breather once, then go to **System Settings → Privacy & Security → Security** and choose **Open Anyway**. See [Apple's guidance](https://support.apple.com/guide/mac-help/open-a-mac-app-from-an-unknown-developer-mh40616/mac) for details.

<details>
<summary><strong>Migration, checksums, and update checks</strong></summary>

- **Homebrew verification and migration:** Homebrew downloads the original Release DMG and verifies its checksum. To switch from a manual installation to Homebrew, quit Breather, move the existing copy out of Applications, and keep it as a backup. See the [tap instructions](https://github.com/M3tar/homebrew-tap#install) for upgrades, migration, and uninstallation.
- **Automatic update checks:** Breather checks for stable releases in the background, and you can also check manually in **Settings → About**. Starting with 0.6.0, failed GitHub API requests fall back to a static update manifest (both sources require access to GitHub). For a manual installation, download the new DMG and replace the app.

</details>

<a id="see-your-rhythm-at-a-glance"></a>
## 🫧 See your rhythm at a glance

The menu bar popover keeps the current stage, remaining time, and next action together. Pause, resume, reset the timer, or start a break right away. When you are busy, you can snooze or skip a break.

<p align="center">
  <a href="screenshots/timer-popover-running-jade.en.png"><img src="screenshots/timer-popover-running-jade.en.png" width="31%" alt="Breather running a work timer"></a>
  <a href="screenshots/timer-popover-mirroring-light.en.png"><img src="screenshots/timer-popover-mirroring-light.en.png" width="31%" alt="Breather automatically paused during display mirroring"></a>
  <a href="screenshots/timer-popover-paused-jade.en.png"><img src="screenshots/timer-popover-paused-jade.en.png" width="31%" alt="Breather manually paused with a resume action"></a>
</p>

<p align="center"><sub>Left: working / Center: mirroring pause / Right: manual pause<br>Click an image to view full size.</sub></p>

<a id="look-back-at-your-breaks"></a>
## 🗓️ Look back at your breaks

Rest is not a streak to chase, but glancing back makes it easy to spot days you barely stepped away. Open **Settings → Break history** to review your pace:

- **Two views:** Check daily breaks and skips in the seven-day chart, or switch to **Last 30 days** for a monthly calendar. Select any day to see the time and source of each entry.
- **Clear snooze details:** A clock with a clockwise arrow marks days when every break was snoozed. Open a day to see how many times each break was snoozed and for how long.
- **On this Mac only:** Available since 0.7.0, break history stays completely local and keeps today plus the previous 29 days.

<p align="center">
  <a href="screenshots/break-history-7d.en.png"><img src="screenshots/break-history-7d.en.png" width="48%" alt="Seven-day chart showing 23 breaks taken and 6 skipped"></a>
  <a href="screenshots/break-history-30d.en.png"><img src="screenshots/break-history-30d.en.png" width="48%" alt="30-day calendar with December 1 selected, showing 4 breaks taken and 1 skipped that day"></a>
</p>

<p align="center"><sub>Seven-day chart (left) and 30-day calendar (right). Mac screenshots with sample data. Click either image to enlarge.</sub></p>

<details>
<summary><strong>See an all-snoozed day in the chart and calendar</strong></summary>

<p align="center">
  <a href="screenshots/break-history-snoozed-7d.en.png"><img src="screenshots/break-history-snoozed-7d.en.png" width="48%" alt="Seven-day chart comparing days with no records, all skips, all snoozes, and mixed outcomes"></a>
  <a href="screenshots/break-history-snoozed-30d.en.png"><img src="screenshots/break-history-snoozed-30d.en.png" width="48%" alt="30-day calendar with December 3 selected, showing 13 snoozes across seven rounds"></a>
</p>

<p align="center"><sub>Seven-day chart (left) and 30-day calendar (right). Both show December 3, when every break was snoozed. Click either image to enlarge.</sub></p>

</details>

Already stepped away right before a reminder appears? Choose **I just took a break** on the full-screen overlay to log the break and start your next work timer (shown only when skipping is allowed and strict mode is off).

<a id="rest-themes"></a>
## 🎨 Nine full-screen rest themes

Nine scenes for different kinds of pauses. Choose a theme, prompts, and sounds in **Settings → Break screen**. Use **Full-screen preview** at the bottom to experience the animation at any time without affecting your work timer.

The Lock Screen button is on by default. You can hide it in **Settings → Schedule → Break controls**. Your automatic rest settings determine whether time spent locked counts as a completed break.

<p align="center">
  <a href="screenshots/rest-pixel-stroll-light.en.png"><img src="screenshots/rest-pixel-stroll-light.en.png" width="48%" alt="Pixel Stroll full-screen break in light appearance"></a>
  <a href="screenshots/rest-pixel-stroll-dark.en.png"><img src="screenshots/rest-pixel-stroll-dark.en.png" width="48%" alt="Pixel Stroll full-screen break in dark appearance"></a>
</p>

<p align="center"><sub>Pixel Stroll in light and dark appearances. Click either image to enlarge.</sub></p>

[![Rest-theme settings with nine themes and a full-screen preview action](screenshots/rest-theme-picker.en.png)](screenshots/rest-theme-picker.en.png)

<p align="center"><sub>Rest-theme selection (click to view full size)</sub></p>

I put little things I love into these scenes: a game dinosaur, curtains before bed, a breeze through an open window, and a train heading somewhere far away.

### 🦖 Starting with things I love

**A Moment of Quiet:** The first design was meant to be simple and restrained. It holds some of the comfort I find in Stardew Valley: after a busy day, there is still somewhere to rest.

**Pixel Stroll:** I have always liked Chrome's little dinosaur, so I made it green and gave it a home in Breather. It strolls and hops over cacti on its own, with no score and no way to fail.

### 🌙 Curtains, moonlight, and a breeze

**Intermission:** Closing the curtains before bed reminded me of a stage opening and closing. It felt like a gentle transition between work and rest.

**Moonlit Rest:** I designed it as Mid-Autumn Festival approached. Thinking of reunion, I wanted to hang a round moon in the sky.

**Window Shadows and Sunlit Leaves:** Many nights while making Breather, I opened the window and felt a breeze move the leaves and cast shadows on the wall. The nighttime and daytime scenes grew from that same breeze.

<p align="center">
  <a href="screenshots/rest-curtain-countdown.en.png"><img src="screenshots/rest-curtain-countdown.en.png" width="48%" alt="Intermission with curtains and a central countdown"></a>
  <a href="screenshots/rest-leaves-countdown.en.png"><img src="screenshots/rest-leaves-countdown.en.png" width="48%" alt="Window Shadows with a light backdrop and a central countdown"></a>
</p>

<p align="center"><sub>Left: Intermission / Right: Window Shadows (click an image to view full size)</sub></p>

### 🌧️ Rain and snowfall

**Rain at the Window:** I sometimes close my eyes during a break, so I added a continuous rain sound alongside the view. I can listen and slowly relax without looking at the screen.

**Quiet Snowfall:** Beyond sunny and rainy days, I wanted a snowy one. Thank you to beining for the background image; the desert snowfall he shared inspired this theme.

[![Quiet Snowfall full-screen break with snow over a desert landscape](screenshots/rest-snow-countdown.en.png)](screenshots/rest-snow-countdown.en.png)

<p align="center"><sub>Quiet Snowfall / Full-screen break (click to view full size)</sub></p>

### 🚂 Somewhere far away

**Cloudbound Train:** A train crossing a sea of clouds feels as free as a journey in an animated film. I hope we keep a little courage to set out, and stay young at heart.

[![Cloudbound Train full-screen break with a central countdown](screenshots/rest-cloud-train-countdown.en.png)](screenshots/rest-cloud-train-countdown.en.png)

<p align="center"><sub>Cloudbound Train / Full-screen break (click to view full size)</sub></p>

## ⚙️ Native settings, kept calm

Settings opens directly to **Schedule**, keeping everyday timing choices close at hand without clutter:

- **One timing rule for related changes:** Adjustments to work, short breaks, and automatic breaks apply together—either **Apply now** or **Next session**—so a running cycle never mixes old and new rules.
- **Status right where you need it:** Check notification permission beside the advance notice time, tune automatic break duration in seconds, and assign any of the four global shortcuts in **General** (all four start unassigned).
- **Restore defaults per page:** Reset **Schedule**, **Menu bar**, or **Break screen** independently. Review every change before confirming; other pages stay untouched.
- **Instant language switching:** Switch between Simplified Chinese, Traditional Chinese, English, or your system language with immediate effect.

[![Schedule settings with advance reminders, automatic breaks, and break actions](screenshots/settings-schedule.en.png)](screenshots/settings-schedule.en.png)

<p align="center"><sub>Custom schedule configuration with changes saved for the next session (click to view full size)</sub></p>

### How short breaks and automatic breaks work together

The short break duration controls the break-screen countdown. The automatic break duration sets how long your Mac must be locked, asleep, or inactive to count as a completed break. Three rules cover how they interact:

- **Locking or sleeping pauses a short break:** On return, if the time spent locked or asleep reaches the automatic duration active for this session, the break counts as complete and a new work session starts. Otherwise, or if recognition is off, the remaining short break time resumes.
- **Automatic duration is never shorter, and changes apply together:** Raising the short break duration also raises the saved automatic duration. Changes to either duration or to the recognition mode follow the same **Apply now** or **Next session** setting as a group.
- **Break history has a two-hour limit:** If your Mac was locked or asleep long enough to meet the threshold and you were away for less than two hours, Breather logs one break on the day you return (even across midnight). After two hours or more away, such as overnight, the timer rules still apply while your break count stays unchanged.

<details>
<summary><strong>📐 See flowcharts, a one-minute lock example, and how inactivity works</strong></summary>

#### 1. Duration rules and when changes take effect

```mermaid
flowchart TD
    S[Set the short break duration] --> M{Automatically count as a break}
    M -->|Off| OFF[No automatic break recognition]
    M -->|Locked or asleep| L[Automatic duration must be<br/>at least as long as a short break]
    M -->|Locked, asleep or no input| I[Automatic duration must be at least<br/>the short break duration and 60 seconds]
    L --> T[Set the automatic duration in seconds]
    I --> T
    T --> E{When changes take effect}
    OFF --> E
    E -->|Next session| NEXT[Keep the current configuration<br/>Apply all changes next session]
    E -->|Apply now| NOW[Apply all changes<br/>Recalculate the current countdown]
```

For example, the current session uses a **60-second** short break and a **120-second** automatic duration. Raising the short break to **180 seconds** also raises the saved automatic duration to **180 seconds**. With **Next session** selected, the current session keeps **60 / 120 seconds**; the next uses **180 / 180 seconds**. Changes to just the automatic duration or recognition mode follow the same rule.

#### 2. One-minute lock example

For example, lock your Mac with **20 seconds** left in a short break and return after **one minute (60 seconds)**. The break countdown stays paused throughout that minute, so it still has 20 seconds left. On unlock, the current session’s automatic break settings determine whether the break counts as complete:

```mermaid
flowchart TD
    START[20 seconds left in the short break] --> LOCK[Mac locked for 60 seconds<br/>Break countdown paused, still 20 seconds left]
    LOCK --> UNLOCK[Unlock and return]
    UNLOCK --> MODE{Automatic break settings for this session}
    MODE -->|Set to 60 seconds| MET[60 seconds locked meets the threshold]
    MODE -->|Set to 120 seconds| UNMET[60 seconds locked is below the threshold]
    MODE -->|Recognition off| OFF[Do not count the lock as a completed break]
    MET --> FRESH[Count as a completed break<br/>Start a new work session]
    UNMET --> RESUME[Resume the remaining 20-second break]
    OFF --> RESUME
```

The **120-second** setting is how long your Mac must stay locked to count as a completed break. Only 60 seconds have passed, so the threshold has not been met and the paused 20-second break resumes.

#### 3. When inactivity is included

Work timing starts normally after a short break. If you continue without keyboard or mouse input and the total time without input reaches the set duration (including time during the short break), this counts as a completed break. Breather then waits for your next input before starting a new work session.

When reading or watching a video, you may go a long time without using the keyboard or mouse, which can also trigger automatic break recognition. Choose **Locked or asleep** if you want to avoid this.

These examples assume no other pause reason is active. A manual pause or screen mirroring can keep the timer paused.

</details>

### Colors and menu bar icons

Choose a popover palette and menu bar icon in **Settings → Menu bar** to match your desktop in light or dark mode.

<p align="center">
  <a href="screenshots/settings-theme-picker.en.png"><img src="screenshots/settings-theme-picker.en.png" width="48%" alt="Menu bar popover color choices"></a>
  <a href="screenshots/settings-menu-bar-icon-picker.en.png"><img src="screenshots/settings-menu-bar-icon-picker.en.png" width="48%" alt="Menu bar icon picker with nine built-in icons"></a>
</p>

<p align="center"><sub>Left: popover colors / Right: menu bar icons (click an image to view full size)</sub></p>

## 📌 Known limits

- **Screen sharing inside meeting apps is not detected automatically:** Automatic pausing supports AirPlay and wired display mirroring, excluding extended desktops. When sharing through Tencent Meeting, Feishu, Zoom, Microsoft Teams, or similar software, pause Breather manually; you can also set a resume time.
- **macOS controls desktop notifications:** If a reminder does not appear, check permission and desktop-alert status in **Settings → General**.
- **Connecting or disconnecting a display may cause a brief hitch:** This remains a performance observation for follow-up.

## 💌 Feedback and logs

If something feels good—or gets in your way—I would love to hear about it through the email link in **Settings → About** or [GitHub Issues](https://github.com/M3tar/Breather/issues).

For timer issues, export logs from **Settings → About → Feedback → Runtime logs** and choose where to save them. Logging is on by default, stays strictly on your Mac, and uses up to 20 MB (rotating older records automatically). Logs are never uploaded automatically; you can turn logging off or clear stored logs at any time without affecting exported files.

<a id="release-history"></a>
## 📝 Release history

Each row covers the main changes. Follow a version link for full release notes and downloads.

| Version | Main changes |
| --- | --- |
| [0.9.0](https://github.com/M3tar/Breather/releases/tag/v0.9.0) | Lock your Mac during a break, even in Strict Mode. Open the Breather website from About. Fixes a one-second menu bar countdown lag, extra scroll bars in break details and update summaries, and an oversized square Launchpad icon on macOS 15. |
| [0.8.0](https://github.com/M3tar/Breather/releases/tag/v0.8.0) | The 7-day chart and 30-day calendar mark days when every break was snoozed. Break details show snooze counts, total snooze time, and whether a timed-out break was taken later. Adds customizable global shortcuts and monochrome settings sidebar icons. |
| [0.7.0](https://github.com/M3tar/Breather/releases/tag/v0.7.0) | Adds break history, **I just took a break**, and a summary of what’s new in the Settings sidebar after an upgrade. Fixes rain freezing during long breaks and the Pixel Stroll dinosaur stopping early. Full-screen breaks now fade in more smoothly. |
| [0.6.0](https://github.com/M3tar/Breather/releases/tag/v0.6.0) | Export and clear runtime logs; restore default settings for Schedule, Menu bar, or Break screen separately. Set automatic breaks in seconds and apply related settings together. Adds an update-check fallback, clearer theme previews, separate train animation speeds, and improved action feedback. |
| [0.5.0](https://github.com/M3tar/Breather/releases/tag/v0.5.0) | Three interface languages, dedicated Menu bar settings, improved break recognition and notifications, lower background CPU use, and Homebrew installation guidance. |
| [0.4.0](https://github.com/M3tar/Breather/releases/tag/v0.4.0) | Background update checks with quiet menu bar and Settings hints; motion labels on theme cards. |
| [0.3.0](https://github.com/M3tar/Breather/releases/tag/v0.3.0) | Nine rest themes, improved multi-display and preview behavior, and an About page with feedback links. |
| [0.2.0](https://github.com/M3tar/Breather/releases/tag/v0.2.0) | Native settings redesign, mirroring protection, and improved pause, notification, and rule changes. |
| [0.1.0](https://github.com/M3tar/Breather/releases/tag/v0.1.0) | First public preview with the timer and full-screen break experience. |

## 🛠️ Build from source

Requires **macOS 15+** and **Xcode 16+ (Swift 6.0+)**.

Clone the repository, open `Breather.xcodeproj`, select the **Breather** scheme, and press `Command + R`:

```sh
git clone https://github.com/M3tar/Breather.git
cd Breather
open Breather.xcodeproj
```

Xcode Debug builds use the display name **Breather Debug** and bundle identifier `com.mercury.breather.debug`. Installed releases use `com.mercury.breather`, so their settings and notification permissions remain independent.

<details>
<summary><strong>Project structure and command-line tools</strong></summary>

`Core` holds settings, break rules, and scheduling. `System` handles computer activity, mirroring, notifications, sounds, and login items. `Features` groups the interface by menu bar, break screen, and settings. Assets and translations for all three languages live in `Resources`.

You can also run the Swift Package executable:

```sh
swift run Breather
```

Build the Xcode project from the command line:

```sh
xcodebuild \
  -project Breather.xcodeproj \
  -scheme Breather \
  -configuration Debug \
  -derivedDataPath build/DerivedData \
  CLANG_MODULE_CACHE_PATH=build/ModuleCache \
  build
```

Create a compressed release DMG. The first two commands set up the Finder layout tools once per checkout. They are only needed for packaging.

```sh
python3 -m venv build/dmg-tools
build/dmg-tools/bin/python -m pip install ds-store==1.3.4 mac-alias==2.2.4
./scripts/build-dmg.sh 0.9.0
```

The artifact is written to `dist/Breather-0.9.0.dmg`. On a development Mac with stale release registrations, inspect and repair LaunchServices with:

```sh
./scripts/reset-local-release-registration.sh --dry-run
./scripts/reset-local-release-registration.sh --apply
```

The repair tool only changes LaunchServices registration; it never deletes an app or its settings.

</details>

## 📄 License

Breather source code is available under the [MIT License](LICENSE). The original Breather icons were created by M3tar. Copyright in the included sound effects and background images remains with their respective rights holders; those assets are not covered by the source-code license.

Parts of the rain and snow shaders use CC BY-NC-SA 3.0, which includes a noncommercial restriction. The Cloudbound Train shader and blue-noise image are also outside the source code's MIT license.

<details>
<summary><strong>Third-party asset attribution and licenses</strong></summary>

Exception: the Heartfelt rain geometry in `RainGlassMetalBackdrop.swift` is adapted from [Heartfelt by Martijn Steinrucken / BigWings](https://www.shadertoy.com/view/ltffzl) (2017), licensed [CC BY-NC-SA 3.0](https://creativecommons.org/licenses/by-nc-sa/3.0/). That shader adaptation is not offered under MIT and is not available for commercial use under the cited license. The Metal port and generated blue-gray background are modifications; the original Shadertoy background image is not included.

The snowfall geometry in `SnowfallMetalBackdrop.swift` is a Metal port of [Just snow by Andrew Baldwin / baldand](https://www.shadertoy.com/view/ldsGDn) (2013), also licensed [CC BY-NC-SA 3.0](https://creativecommons.org/licenses/by-nc-sa/3.0/). It is not offered under MIT or available for commercial use under that license. The app uses a compressed desert photograph behind the snow and no mouse offset.

The cloud train theme in `CloudTrainMetalBackdrop.swift` adapts [Up in the Cloud Sea by mdb](https://www.shadertoy.com/view/Ndc3zl). Its blue-noise PNG comes from the [Cloudglen Express study](https://github.com/HoytXU/cloudglen_express). The original shader and that PNG are third-party material, not part of Breather's MIT grant. The original shader's `iChannel1` overlay asset is not included.

</details>
