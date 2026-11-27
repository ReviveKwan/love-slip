---
name: love-slip-dev
description: >-
  Develop the Love Slip Flutter couples app (lovelee-like MVP): pairing,
  letters, mood, home widgets, Riverpod, go_router, local repo → Firebase.
  Use when editing love-slip/, love_slip, Love Slip, widget sync, or couples MVP features.
---

# Love Slip 开发 Skill

## 项目位置

`/Users/revivekwan/WorkBuddy AI/2026-11-17-13-13-53/love-slip`

产品名：**Love Slip** · 包名：`love_slip` · Org：`com.loveslip`

## 产品边界（MVP）

**做：** 游客登录 → 邀请码/本机演示配对 → 信件 → 心情 → 桌面组件（约 1/3 屏）→ 协议/上架清单页  

**不做（二期）：** 小船重度装饰、洗衣游戏、宠物、涂鸦画板、订阅付费墙

## 技术栈

| 层 | 选型 |
|----|------|
| Flutter | 3.24+ / Dart 3.5 |
| 状态 | Riverpod (`sessionProvider` 等) |
| 路由 | go_router |
| 存储 | SharedPreferences 本地仓库（可换 Firebase） |
| 组件 | `home_widget` + Android `LoveSlipWidgetProvider` + iOS WidgetKit 草稿 |

## 目录地图

```
lib/
  main.dart
  app/theme.dart, router.dart
  core/models/models.dart
  core/providers/providers.dart
  services/couple_repository.dart   # 业务数据
  services/widget_sync.dart         # 写入桌面组件
  features/auth|pair|home|letters|settings|legal/
android/.../LoveSlipWidgetProvider.kt
ios/LoveSlipWidget/                   # 需在 Xcode 加 Extension
```

## 常用命令

```bash
cd love-slip
flutter pub get
flutter run
flutter analyze
```

## 改功能时注意

1. **写信/改心情后**必须走 `SessionNotifier`（会 `WidgetSync.sync` + `lettersTickProvider++`），不要只写 prefs。
2. **组件字段名**与原生一致：`partnerName` / `moodEmoji` / `letterPreview` / `daysTogether`。
3. **Android** receiver：`com.loveslip.love_slip.LoveSlipWidgetProvider`，layout `love_slip_widget`，约 4×2。
4. **iOS** App Group：`group.com.loveslip.shared`；见 `ios/LoveSlipWidget/README_IOS_WIDGET.md`。
5. **跨设备配对**：当前是本机演示仓库；上架前替换 `CoupleRepository` 为 Firebase Auth + Firestore，并接 FCM。

## 验收路径

1. 登录填昵称并勾选协议  
2. 「一键配对并进入」  
3. 信件页发送 → 首页/组件预览更新  
4. 「切换到另一半账号」再回信  
5. 安卓长按桌面添加 Love Slip 组件  

## 上架

应用内「我的 → 上架清单」或 `README.md` 中的 Store 章节。
