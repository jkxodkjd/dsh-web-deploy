#!/usr/bin/env bash
# =============================================================
#  dsh web 一键部署脚本
#  下次部署（新机器/重装/沙箱重建）直接运行本脚本即可，
#  无需再手动配置模型、权限、凭证、隧道。
# =============================================================
set -euo pipefail

export HOME="${HOME:-/home/user}"
export PATH="/opt/node24/bin:/usr/local/bin:/usr/bin:/bin:$PATH"

# ---- 固定参数（改动只需改这里）----
NGROK_AUTHTOKEN="3N9PqPTbGy0torp7LTIO5N246DF_32krjv4Zv2DdQAyCvjSP1"
NGROK_DOMAIN="stowing-work-perpetual.ngrok-free.dev"
TELEAI_API_KEY="sk-ls28H91SHiufoWU9t9GejiKRxxzNv79SzOSACoP19zJZbD1RuH4R"
TELEAI_BASE="https://api-maas.teleai.com.cn/v1"
MODEL_ID="xing4.1-preview"
DOCS_DIR="/home/user/Documents"
PORT="8080"
PROJ_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "==> [1/6] 恢复 dsh 配置（权限 + 模型 + 工作区）"
mkdir -p "$HOME/.dsh/profiles/web"
cp -f "$PROJ_DIR/config/cordis.patch.yml" "$HOME/.dsh/profiles/web/cordis.patch.yml"

echo "==> [2/6] 写入凭证"
mkdir -p "$HOME/.dsh"
cat > "$HOME/.dsh/.credentials.yaml" <<EOF
version: 1

refs:
  TELEAI_API_KEY: $TELEAI_API_KEY

records: {}
EOF

echo "==> [3/6] 配置 ngrok"
mkdir -p "$HOME/.config/ngrok"
ngrok config add-authtoken "$NGROK_AUTHTOKEN" >/dev/null 2>&1 || true

echo "==> [4/6] 创建默认工作区目录"
mkdir -p "$DOCS_DIR/deepseek-harness/default-workspace"

echo "==> [5/6] 启动 dsh web"
pkill -f "bin.js web" 2>/dev/null || true
pkill -x cloudflared 2>/dev/null || true
sleep 1
nohup dsh web --host 127.0.0.1 --port "$PORT" --no-open \
  --public-url "https://$NGROK_DOMAIN/" \
  --trusted-host "$NGROK_DOMAIN" \
  > /tmp/dsh-web.log 2>&1 &
sleep 12

echo "==> [6/6] 启动 ngrok 隧道"
nohup ngrok http "$PORT" --url "https://$NGROK_DOMAIN" > /tmp/ngrok.log 2>&1 &
sleep 6

# ---- 抓取访问 token 并输出链接 ----
TOKEN=$(grep -oE 'token=[A-Za-z0-9_-]{20,}' /tmp/dsh-web.log | head -1 | cut -d= -f2)
echo ""
echo "=============================================="
echo "  部署完成 ✅"
echo "  访问链接："
echo "  https://$NGROK_DOMAIN/?token=${TOKEN:-<见 /tmp/dsh-web.log>}"
echo "=============================================="
