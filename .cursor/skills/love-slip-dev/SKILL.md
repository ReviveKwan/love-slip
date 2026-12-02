---
name: love-slip-dev
description: >-
  Develop the Love Slip Flutter couples app (lovelee-like MVP): pairing,
  letters, mood, home widgets, Riverpod, go_router, Go+MySQL API for users/pairing.
  Use when editing love-slip/, love_slip, Love Slip, widget sync, or couples MVP features.
---

# Love Slip 开发 Skill

## 项目位置

`/Users/revivekwan/WorkBuddy AI/2026-11-17-13-13-53/love-slip`

产品名：**Love Slip** · 包名：`love_slip` · Org：`com.loveslip`  
GitHub：https://github.com/ReviveKwan/love-slip

## 产品边界（MVP）

**做：** 游客登录 → 邀请码/本机演示配对 → 信件 → 心情 → 桌面组件（约 1/3 屏）→ 协议/上架清单页  
**后端：** Go + MySQL 存用户与配对（`server/`）

**不做（二期）：** 小船重度装饰、洗衣游戏、宠物、涂鸦画板、订阅付费墙

## 技术栈

| 层 | 选型 |
|----|------|
| Flutter | 3.24+ / Dart 3.5 |
| 状态 | Riverpod (`sessionProvider` 等) |
| 路由 | go_router |
| 客户端 | SharedPreferences 存 token；用户/配对/信件走线上 API |
| 服务端 | Go + MariaDB（生产 `89.117.3.182`） |
| API Base | `http://89.117.3.182/love-slip`（见 `lib/services/api_client.dart`） |
| 组件 | `home_widget` + Android `LoveSlipWidgetProvider` + iOS WidgetKit 草稿 |

## 目录地图

```
lib/
  main.dart
  app/theme.dart, router.dart
  core/models/models.dart
  core/providers/providers.dart
  services/couple_repository.dart   # 本机业务数据（过渡）
  services/widget_sync.dart         # 写入桌面组件
  features/auth|pair|home|letters|settings|legal/
server/                             # Go API
  cmd/server/main.go
  internal/{config,db,model,store,handler,middleware,response}/
  migrations/001_init.sql
  docker-compose.yml
android/.../LoveSlipWidgetProvider.kt
ios/LoveSlipWidget/                   # 需在 Xcode 加 Extension
```

## 后端（Go + MySQL）

### 职责

- **真相源：** `users`（用户）+ `couple_spaces` / `space_members`（配对，最多 2 人）
- **信件：** 表 `letters`；`GET/POST /api/v1/letters`
- **实时：** 当前无 socket；进信件页会拉取；可下拉/点刷新

### 表（见 `server/migrations/001_init.sql`）

| 表 | 要点 |
|----|------|
| `users` | `id`, `nickname`, `mood`, `space_id`, `token` |
| `couple_spaces` | `id`, `invite_code`(6位), `paired_at`, `anniversary` |
| `space_members` | `(space_id, user_id)`，`user_id` 唯一 |

JSON 字段与 Flutter 对齐：`spaceId` / `inviteCode` / `memberIds`（camelCase）。

### API（默认 `:18080`，避免与本机 8080 冲突）

认证：`Authorization: Bearer <token>`（游客登录下发）

| 方法 | 路径 | 说明 |
|------|------|------|
| GET | `/healthz` | 健康检查 |
| POST | `/api/v1/auth/guest` | `{"nickname"}` → `{token,user}` |
| GET | `/api/v1/me` | 用户 + space + partner |
| PATCH | `/api/v1/me/mood` | `{"mood"}` |
| POST | `/api/v1/spaces` | 创建空间 / 邀请码 |
| POST | `/api/v1/spaces/join` | `{"inviteCode"}` |
| DELETE | `/api/v1/spaces/me` | 解除配对（双方清空） |
| POST | `/api/v1/spaces/demo-partner` | 演示：创建另一半账号 |
| GET | `/api/v1/letters` | 当前空间信件列表 |
| POST | `/api/v1/letters` | 发送 `{"body"}` |

### 启动（本地开发）

```bash
cd server
cp .env.example .env
go run ./cmd/server
```

### 生产部署（已上线）

| 项 | 值 |
|----|-----|
| 服务器 | `89.117.3.182` |
| 公网入口 | `http://89.117.3.182/love-slip/` |
| 健康检查 | `GET /love-slip/healthz` |
| 进程 | systemd `love-slip-api`（`/opt/love-slip`） |
| 监听 | `127.0.0.1:18080`（nginx 反代） |
| 数据库 | 本机 MariaDB，库 `love_slip`，用户 `loveslip` |

更新二进制：

```bash
cd server
GOOS=linux GOARCH=amd64 CGO_ENABLED=0 go build -ldflags='-s -w' -o /tmp/love-slip-api ./cmd/server
# scp 到 /opt/love-slip/bin/love-slip-api 后：
ssh root@89.117.3.182 'systemctl restart love-slip-api'
```

改配对/用户逻辑时改 `server/internal/store`；路由在 `cmd/server/main.go`。

## 桌面组件同步（非 socket）

1. 写信/改心情 → `SessionNotifier` → `WidgetSync.sync`
2. `home_widget` 写入本机：`partnerName` / `moodEmoji` / `letterPreview` / `daysTogether`
3. `updateWidget` 刷新本机组件

「切换另一半」是**同机换 `currentUserId`** 演示，不是跨设备推送。

## 常用命令

```bash
# Flutter
cd love-slip && flutter pub get && flutter run && flutter analyze

# API（连已有 Docker mysql:3306）
cd server && go run ./cmd/server
```

## 改功能时注意

1. **写信/改心情后**必须走 `SessionNotifier`（会 `WidgetSync.sync` + `lettersTickProvider++`），不要只写 prefs。
2. **组件字段名**与原生一致：`partnerName` / `moodEmoji` / `letterPreview` / `daysTogether`。
3. **Android** receiver：`com.loveslip.love_slip.LoveSlipWidgetProvider`，layout `love_slip_widget`，约 4×2。
4. **iOS** App Group：`group.com.loveslip.shared`；见 `ios/LoveSlipWidget/README_IOS_WIDGET.md`。
5. **跨设备配对：** 服务端用 Go+MySQL；Flutter 侧将 `CoupleRepository` 逐步换成 HTTP 客户端（保留 token）；推送接 FCM/APNs，**不默认上 WebSocket**。

## 验收路径

1. 登录填昵称并勾选协议  
2. 「一键配对并进入」  
3. 信件页发送 → 首页/组件预览更新  
4. 「切换到另一半账号」再回信  
5. 安卓长按桌面添加 Love Slip 组件  
6. （后端）`POST /auth/guest` → `POST /spaces` → 另一用户 `join` → `GET /me` 见 partner  

## 上架

应用内「我的 → 上架清单」或 `README.md` 中的 Store 章节。
