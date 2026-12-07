#!/usr/bin/env bash
# =============================================================
#  dsh web 一键部署脚本
#  下次部署（新机器/重装/沙箱重建）直接运行本脚本即可，
#  无需再手动配置模型、权限、凭证、隧道。
#
#  隧道方案：Cloudflare 临时隧道（trycloudflare.com）
#  说明：临时隧道 URL 每次启动都会变，脚本会自动抓取并输出。
# =============================================================
set -euo pipefail

export HOME="${HOME:-/home/user}"
export PATH="/opt/node24/bin:/usr/local/bin:/usr/bin:/bin:$PATH"

# ---- 固定参数（改动只需改这里）----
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
chmod 600 "$HOME/.dsh/.credentials.yaml"

echo "==> [3/6] 创建默认工作区目录"
mkdir -p "$DOCS_DIR/deepseek-harness/default-workspace"

echo "==> [4/6] 启动 Cloudflare 临时隧道"
pkill -x cloudflared 2>/dev/null || true
sleep 1
DOMAIN=""
for i in $(seq 1 12); do
  pkill -x cloudflared 2>/dev/null || true
  sleep 2
  nohup cloudflared tunnel --url "http://127.0.0.1:$PORT" > /tmp/cloudflared.log 2>&1 &
  sleep 10
  DOMAIN=$(grep -oE 'https://[a-z0-9-]+\.trycloudflare\.com' /tmp/cloudflared.log | grep -v 'api\.' | head -1)
  [ -n "$DOMAIN" ] && break
  echo "    第 $i 次未拿到 URL（可能 429 限流），重试..."
done
if [ -z "$DOMAIN" ]; then
  echo "❌ Cloudflare 临时隧道获取失败，稍后再试。"
  exit 1
fi
echo "    隧道 URL: $DOMAIN"

echo "==> [5/6] 启动 dsh web"
pkill -f "bin.js web" 2>/dev/null || true
sleep 1
setsid dsh web --host 127.0.0.1 --port "$PORT" --no-open \
  --public-url "$DOMAIN/" \
  --trusted-host "$(echo "$DOMAIN" | sed -E 's#https?://##')" \
  > /tmp/dsh-web.log 2>&1 < /dev/null &
disown
sleep 12

echo "==> [6/6] 输出访问链接"
TOKEN=$(grep -oE 'token=[A-Za-z0-9_-]{20,}' /tmp/dsh-web.log | head -1 | cut -d= -f2)
echo ""
echo "=============================================="
echo "  部署完成 ✅"
echo "  访问链接："
echo "  $DOMAIN/?token=${TOKEN:-<见 /tmp/dsh-web.log>}"
echo "=============================================="
