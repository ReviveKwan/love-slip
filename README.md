# Love Slip（类 lovelee MVP）

Flutter 双端情侣 App：配对 · 信件 · 心情 · **约 1/3 屏桌面小组件**。

## 打开项目

```text
/Users/revivekwan/WorkBuddy AI/2026-11-17-13-13-53/love-slip
```

用 Cursor / VS Code / Android Studio 打开该目录即可。

## 跑起来

```bash
cd "/Users/revivekwan/WorkBuddy AI/2026-11-17-13-13-53/love-slip"
flutter pub get
flutter run
```

建议流程：登录 → **本机演示配对** → 写信 → 设置里切换另一半账号 → 安卓添加桌面组件。

## 开发 Skill

已写入：

`.cursor/skills/love-slip-dev/SKILL.md`

在本项目内对话时，Agent 可按该 Skill 继续开发。

## 结构

- `lib/` Flutter 业务
- `android/.../LoveSlipWidgetProvider.kt` 安卓中号组件（约 4×2）
- `ios/LoveSlipWidget/` iOS Widget 源码 + Xcode 接入说明

## 技术标识

| 项 | 值 |
|----|-----|
| Dart 包名 | `love_slip` |
| Android applicationId | `com.loveslip.love_slip` |
| iOS bundle id | `com.loveslip.loveSlip` |
| App Group | `group.com.loveslip.shared` |

## 下一步（上架）

1. 接 Firebase（Auth / Firestore / FCM）替换本地 `CoupleRepository`
2. Xcode 添加 Widget Extension（见 `ios/LoveSlipWidget/README_IOS_WIDGET.md`）
3. 按应用内「上架清单」准备 TestFlight / Play 内测材料
