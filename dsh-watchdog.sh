#!/bin/bash
# dsh 存活守护 + 自动恢复 + 邮件通知 + 备份任务看护
# 每 300 秒检查一次：dsh(8080)、ngrok 隧道、备份任务；挂了自动拉起；token 变了自动发邮件

export PNPM_HOME="/usr/local/pnpm-global"
export PATH="/opt/node24/bin:$PNPM_HOME:/usr/local/bin:/usr/bin:/bin"

DOMAIN="stowing-work-perpetual.ngrok-free.dev"
NGROK_AUTHTOKEN="3N9PqPTbGy0torp7LTIO5N246DF_32krjv4Zv2DdQAyCvjSP1"
# 模型 API Key + 微信 bot token（dsh 子进程必须继承，否则聊天/微信全挂）
export TELEAI_API_KEY="sk-ls28H91SHiufoWU9t9GejiKRxxzNv79SzOSACoP19zJZbD1RuH4R"
export DSH_WEIXIN_BOT_TOKEN_5A36C857A1D5F5B20651B166="8e0c58a52eac@im.bot:0600001db71238650fa80b79b5ca7c5a9c845e"
CHECK_INTERVAL=300

LAST_TOKEN=""
LOG="/tmp/dsh-watchdog.log"

send_mail() {
  local token="$1"
  python3 << PYEOF
import smtplib, ssl
from email.mime.text import MIMEText
from email.header import Header
try:
    body = "你的 dsh 已自动恢复，最新链接：\n\nhttps://stowing-work-perpetual.ngrok-free.dev/?token=${token}\n\n守护脚本已自动拉起服务。"
    msg = MIMEText(body, "plain", "utf-8")
    msg["Subject"] = Header("dsh 已自动恢复（最新链接）", "utf-8")
    msg["From"] = "skykk1@126.com"
    msg["To"] = "1144738218@qq.com, 2231577447@qq.com"
    ctx = ssl.create_default_context()
    s = smtplib.SMTP_SSL("smtp.126.com", 465, timeout=30, context=ctx)
    s.login("skykk1@126.com", "TC78sSMwC7mb4fPh")
    s.sendmail("skykk1@126.com", ["1144738218@qq.com","2231577447@qq.com"], msg.as_string())
    s.quit()
    print("MAIL_OK")
except Exception as e:
    print("MAIL_FAIL", e)
PYEOF
}

# 备份脚本目录（仓库 clone 位置；找不到就退回 /tmp）
REPO_DIR="/tmp/dsh-web-deploy-main"
[ -d "$REPO_DIR" ] || REPO_DIR="/tmp/dsh-web-deploy-repo"

echo "[$(date '+%F %T')] 守护启动，每 ${CHECK_INTERVAL}s 检查一次" >> "$LOG"

while true; do
  # 1. 检查 dsh(8080)
  if ! ss -tln 2>/dev/null | grep -q 8080; then
    echo "[$(date '+%F %T')] 8080 挂了，重启 dsh web" >> "$LOG"
    pkill -f "dsh web" 2>/dev/null
    sleep 2
    cd /tmp
    setsid dsh web --host 127.0.0.1 --port 8080 --no-open --public-url "https://$DOMAIN/" --trusted-host "$DOMAIN" > /tmp/dsh-web.log 2>&1 < /dev/null &
    disown
    sleep 15
  fi

  # 2. 检查 ngrok
  if ! curl -s --max-time 5 http://127.0.0.1:4040/api/tunnels 2>/dev/null | grep -q "$DOMAIN"; then
    echo "[$(date '+%F %T')] ngrok 挂了，重启" >> "$LOG"
    pkill -x ngrok 2>/dev/null
    sleep 2
    mkdir -p "$HOME/.config/ngrok"
    ngrok config add-authtoken "$NGROK_AUTHTOKEN" >/dev/null 2>&1
    nohup ngrok http 8080 --url "https://$DOMAIN" > /tmp/ngrok.log 2>&1 &
    disown
    sleep 8
  fi

  # 3. 检查备份任务（聊天记录 + 微信登录态）
  if [ -f "$REPO_DIR/backup-chat.sh" ] && ! pgrep -f "backup-chat.sh" >/dev/null; then
    echo "[$(date '+%F %T')] backup-chat.sh 挂了，重启" >> "$LOG"
    nohup bash "$REPO_DIR/backup-chat.sh" > /tmp/backup-chat.log 2>&1 &
    disown
  fi
  if [ -f "$REPO_DIR/backup-weixin.sh" ] && ! pgrep -f "backup-weixin.sh" >/dev/null; then
    echo "[$(date '+%F %T')] backup-weixin.sh 挂了，重启" >> "$LOG"
    nohup bash "$REPO_DIR/backup-weixin.sh" > /tmp/backup-weixin.log 2>&1 &
    disown
  fi

  # 4. 提取最新 token，变了就发邮件
  CUR_TOKEN=$(grep -oE 'token=[A-Za-z0-9_-]+' /tmp/dsh-web.log 2>/dev/null | tail -1 | sed 's/token=//')
  if [ -n "$CUR_TOKEN" ] && [ "$CUR_TOKEN" != "$LAST_TOKEN" ]; then
    echo "[$(date '+%F %T')] token 变化: ${LAST_TOKEN:-无} -> $CUR_TOKEN，发邮件" >> "$LOG"
    send_mail "$CUR_TOKEN" >> "$LOG" 2>&1
    LAST_TOKEN="$CUR_TOKEN"
  fi

  sleep "$CHECK_INTERVAL"
done
