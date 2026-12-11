# 学生助手 iOS 工程（StudentHelper）

一个面向高校学生的 iOS 应用，SwiftUI 编写，包含四大功能：

| 功能 | 说明 |
| --- | --- |
| 🎙 课堂录音笔记 | AVAudioRecorder 录制 m4a；停止后用系统 Speech 框架自动语音转文字（中文）；支持要点记录、回放、一键整理成结构化笔记并分享导出 |
| ⏰ 日程提醒 | 系统本地通知（UNUserNotificationCenter），锁屏、退出应用也会响；支持仅一次 / 每天 / 每周重复 |
| 📋 每日安排 | 按日期管理待办，可指定时间、勾选完成、进度统计，并联动显示当天课程 |
| 📌 待办事项 | 不限日期的长期待办，星标置顶、勾选完成、已完成一键清除 |
| 🗓 课程表 | 周一到周日 × 12 节课网格，点空白格添加课程，点课程块编辑 / 删除，8 种配色 |

所有数据（课程、待办、提醒、笔记文字）以 JSON 持久化在应用 Documents 目录，录音为独立 m4a 文件，无需网络与后端。

## 环境要求

- macOS 14.5 及以上 + **Xcode 16 及以上**（工程使用 Xcode 16 的文件系统同步分组格式）
- 部署目标 iOS 16.0，仅 iPhone 竖屏
- 一个 Apple ID 即可真机安装（免费账号即可，无需付费开发者）

## 没有 Mac 怎么编译（推荐方案：GitHub Actions 云编译，免费）

本工程已内置云编译配置 `.github/workflows/build-ipa.yml`，苹果云端 macOS 机器自动编译出 .ipa，你只需要 Windows + iPhone：

1. 注册/登录 github.com，新建一个仓库（建议 Public，Actions 完全免费；Private 每月 2000 分钟额度，macOS 按 10 倍计费，约够 20 次构建）。
2. 把本压缩包解压后的**全部内容**上传到仓库根目录（`StudentHelper.xcodeproj`、`StudentHelper/`、`.github/` 都要在根目录；网页端 Add file → Upload files 可直接拖文件夹）。
3. 推送后 Actions 会自动开始构建；也可进 **Actions → Build IPA → Run workflow** 手动触发。
4. 构建完成（约 5–10 分钟）后，进入该次运行页面，在 **Artifacts** 下载 `StudentHelper-unsigned-ipa`，解压得到 `StudentHelper-unsigned.ipa`（未签名包）。
5. 在 Windows 上安装 **Sideloadly**（sideloadly.io）或 **AltStore**：iPhone 数据线连电脑，拖入 .ipa，输入你的 Apple ID，工具会自动用免费个人证书签名并装进手机。
6. iPhone：设置 → 通用 → VPN与设备管理 → 信任你的开发者证书，即可打开使用。

注意：免费 Apple ID 签名 **7 天有效**、最多同时 3 个自签应用；AltStore 配合电脑端 AltServer 可在同一 Wi-Fi 下自动续签。想长期稳定使用可升级付费开发者账号（$99/年，签名 1 年）或走 TestFlight。

其他备选：
- **租云 Mac**：MacinCloud、AWS EC2 Mac 等按小时租用，远程桌面进去用完整 Xcode（约 $1/小时起），适合需要反复调试的场景。
- **借 Mac**：学校机房/同学的 MacBook，装 Xcode 后按上文「编译运行」步骤操作，一次搞定。
- 日常使用其实**手机版网页（PWA）已覆盖全部功能**，不装 .ipa 也够用。

## 编译运行（有 Mac 时，真机）

1. 双击打开 `StudentHelper.xcodeproj`。
2. 左侧选中项目 → TARGETS `StudentHelper` → **Signing & Capabilities**：
   - 勾选 Automatically manage signing；
   - Team 选择你的 Apple ID（Xcode → Settings → Accounts 里先登录）；
   - 若 Bundle Identifier `com.student.helper2026` 提示冲突，改成独一无二的，如 `com.你的名字.studenthelper`。
3. iPhone 用数据线连接 Mac，手机上点「信任此电脑」。
4. Xcode 顶部运行目标选你的 iPhone，按 **Cmd + R**。
5. 首次安装后手机会提示「不受信任的开发者」：设置 → 通用 → VPN与设备管理 → 信任你的开发者证书。
6. 首次录音会请求麦克风与语音识别权限，请允许。

## 导出 .ipa 安装包

1. Xcode 顶部运行目标选 **Any iOS Device (arm64)**。
2. 菜单 **Product → Archive**，等待归档完成并弹出 Organizer。
3. 选中归档 → **Distribute App** → 选 **Debugging**（或 Custom → Development）→ 按提示选择签名 Team → Export。
4. 导出目录中的 `StudentHelper.ipa` 即安装包，可用 Apple Configurator 2、iMazing 或 AltStore/Sideloadly 等工具装到 iPhone。

### 签名有效期说明

- **免费 Apple ID**：签名 7 天有效，到期需重新安装（AltStore 可自动续签）。
- **付费开发者账号（$99/年）**：Development 签名 1 年有效；上架 App Store 或 TestFlight 则不受此限制。
- .ipa 只能安装到签名描述文件覆盖的设备；给别人的 iPhone 安装需把对方设备 UDID 加入描述文件，或走 TestFlight。

## 已知边界

- 语音转写依赖系统 Speech 框架：新机型（支持设备端中文识别）可离线转写长录音；老机型走苹果服务器，超长录音可能只转写前一段，可在笔记详情里点「重新语音转文字」或手动补记。
- 录音时请保持应用在前台或后台存活（已声明后台音频模式）；被系统强杀会中断录音。
- 本工程源码在 Windows 上编写，未经 Xcode 实际编译验证；如个别 API 在你的 Xcode 版本报废弃警告，按提示替换即可，不影响功能设计。

## 文件结构

```
StudentHelper.xcodeproj      Xcode 工程文件（含共享 Scheme，支持命令行/CI 构建）
.github/workflows/build-ipa.yml  GitHub Actions 云编译配置（产出未签名 .ipa）
StudentHelper/
  StudentHelperApp.swift     应用入口
  Models.swift               数据模型 + JSON 持久化存储
  Helpers.swift              日期/时长/路径工具
  RootView.swift             底部五标签框架
  DailyView.swift            每日安排（联动今日课程）
  TodosView.swift            待办事项（星标置顶/完成清除）
  TimetableView.swift        课程表网格 + 课程编辑
  NotesView.swift            录音入口 + 笔记列表
  NoteDetailView.swift       笔记详情：要点/文字稿/整理导出
  Recorder.swift             录音、语音转写、回放、本地通知
  Info.plist                 权限声明（麦克风/语音识别/后台音频）
```