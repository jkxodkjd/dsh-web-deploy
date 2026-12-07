# dsh web 部署包（双隧道冗余）

DeepSeek Harness（dsh）浏览器 UI 的一键部署配置，已固化以下内容，下次部署无需再手动设置。

## 已固化的配置

| 项目 | 内容 |
| --- | --- |
| 内网穿透 | 双隧道冗余（Cloudflare 临时隧道 + ngrok 固定域名） |
| 模型提供方 | TeleAI 星辰 `xing4.1-preview`（`https://api-maas.teleai.com.cn/v1`） |
| 模型凭证 | `TELEAI_API_KEY`（已写入 `.credentials.yaml`） |
| 权限 | `danger-full-access`（完全权限，永不询问） |
| 工作区 | 默认工作区 `/home/user/Documents/deepseek-harness/default-workspace` |

## 双隧道说明

同时启动两条隧道，都指向同一个 8080 后端：

- ① Cloudflare 临时隧道（trycloudflare.com，无需账号，但 URL 每次重启会变）
- ② ngrok 固定域名（stowing-work-perpetual.ngrok-free.dev，URL 固定不变）

dsh 通过 `--trusted-host` 同时信任两个域名，**两个链接共用同一个 token**。
任意一条隧道挂了，另一条自动顶上，无需重新认证。

## 文件说明

- `deploy.sh` — 一键部署：恢复配置 → 写凭证 → 建工作区 → 起双隧道 → 启动 dsh → 输出两个链接
- `config/cordis.patch.yml` — dsh profile 补丁（权限、模型、工作区）
- `config/credentials.yaml` — 凭证快照（含模型 API Key）

## 部署

```bash
bash deploy.sh
```

跑完脚本会打印两个访问链接（共用同一个 token），浏览器任选一个打开即可。

## 改动固定参数

编辑 `deploy.sh` 顶部变量区即可：
- `NGROK_AUTHTOKEN` / `NGROK_DOMAIN` — ngrok 账号与固定域名
- `TELEAI_API_KEY` — 模型 API Key
- `TELEAI_BASE` / `MODEL_ID` — 模型网关与模型名
- `DOCS_DIR` — 工作区 Documents 目录
