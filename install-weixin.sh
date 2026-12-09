#!/usr/bin/env bash
# =============================================================
#  微信插件 + 登录态 一键恢复（从 Git 仓库，不依赖 FTP）
#
#  作用：
#    1. 用 npm 从公开 registry 安装微信插件 @xmanrui/dsh-im
#       （插件是公开 npm 包，无需把 node_modules 塞进 git）
#    2. 从仓库恢复微信登录态（bot token / 账号绑定 / 同步游标）
#    3. 恢复 profile 配置（bundles 声明加载插件）
#    4. 恢复本地 MCP 插件 aide-mcp（profile 依赖）
#
#  重装沙箱后运行： bash install-weixin.sh
#  完成后重启 dsh web 即自动在线，无需重新扫码。
# =============================================================
set -u

PLUGIN_VERSION="5.12.0"      # 微信插件版本（npm 公开包）
NODE_BIN="/opt/node24/bin"    # node24 运行时路径

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTDSH="$HOME/.dsh"
PROFILE="$DOTDSH/profiles/web"
WX="$DOTDSH/integrations/dsh-weixin"
IMDIR="$DOTDSH/im"

log() { echo "[$(date +%H:%M:%S)] $*"; }

# 确保 node 环境
[ -x "$NODE_BIN/node" ] && export PATH="$NODE_BIN:$PATH"
command -v npm >/dev/null 2>&1 || { log "❌ 找不到 npm，请先安装 node24"; exit 1; }

log "1/5 准备目录..."
mkdir -p "$PROFILE" "$WX/accounts" "$IMDIR"

log "2/5 恢复 profile 配置..."
cp "$SCRIPT_DIR/config/cordis.patch.yml" "$PROFILE/cordis.patch.yml"
cp "$SCRIPT_DIR/config/package.json" "$PROFILE/package.json"
# cordis.yml 是空清单（固定内容），直接生成
printf '# dsh profile root — an empty entry list. The tree is composed as patches:\n# each bundle in package.json\n[ ]\n' > "$PROFILE/cordis.yml"

log "3/5 恢复本地 MCP 插件 aide-mcp..."
[ -d "$SCRIPT_DIR/aide-mcp" ] && cp -r "$SCRIPT_DIR/aide-mcp/." "$IMDIR/aide-mcp/"

log "4/5 npm 安装微信插件 @xmanrui/dsh-im@$PLUGIN_VERSION ..."
cd "$PROFILE" || exit 1
npm install "@xmanrui/dsh-im@$PLUGIN_VERSION" --no-audit --no-fund --loglevel=error \
  || { log "❌ 插件安装失败"; exit 1; }
log "✅ 插件安装完成"

log "5/5 恢复微信登录态..."
cp "$SCRIPT_DIR/dsh-weixin/config.json" "$WX/config.json"
cp "$SCRIPT_DIR/dsh-weixin/workspaces.json" "$WX/workspaces.json"
cp -r "$SCRIPT_DIR/dsh-weixin/accounts/." "$WX/accounts/" 2>/dev/null
cp "$SCRIPT_DIR/config/credentials.yaml" "$DOTDSH/.credentials.yaml"
chmod 600 "$DOTDSH/.credentials.yaml" 2>/dev/null
log "✅ 登录态恢复完成"

log "全部完成。重启 dsh web 即自动在线，无需重新扫码。"
