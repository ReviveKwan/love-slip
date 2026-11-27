# Love Slip API（Go + MySQL）

用户信息与情侣配对后端。信件/心情桌面组件仍可由 Flutter 本地仓库过渡；配对真相源以本服务 MySQL 为准。

## 快速启动（本机 MySQL）

默认连本机 MAMP：`root` / `root` @ `127.0.0.1:3306`。

```bash
cd server
cp .env.example .env
mysql -h127.0.0.1 -uroot -proot < migrations/001_init.sql   # 首次
go mod tidy
go run ./cmd/server
```

默认监听 `:8080`。可选 `docker compose up -d` 起容器库（勿与本机 3306 冲突）。

## 认证

游客登录返回 `token`，后续请求带：

```http
Authorization: Bearer <token>
```

## API

| 方法 | 路径 | 说明 |
|------|------|------|
| GET | `/healthz` | 健康检查 |
| POST | `/api/v1/auth/guest` | 游客登录 `{"nickname"}` → `{token,user}` |
| GET | `/api/v1/me` | 当前用户 + space + partner |
| PATCH | `/api/v1/me/mood` | 更新心情 `{"mood"}` |
| POST | `/api/v1/spaces` | 创建空间，返回邀请码 |
| POST | `/api/v1/spaces/join` | 邀请码加入 `{"inviteCode"}` |
| DELETE | `/api/v1/spaces/me` | 解除配对 |
| POST | `/api/v1/spaces/demo-partner` | 本机演示：创建另一半账号 |

字段命名与 Flutter `AppUser` / `CoupleSpace` 对齐（camelCase：`spaceId`、`inviteCode`、`memberIds`）。
