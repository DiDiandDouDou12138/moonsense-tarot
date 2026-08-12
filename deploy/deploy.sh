#!/usr/bin/env bash
# 慕月 Moonsense · 一键部署
#
#   ECS / 轻量应用服务器:  ./deploy.sh server
#   OSS 静态网站托管:      ./deploy.sh oss
#
# 首次使用前:改下面的配置区。之后每次更新内容,跑一次就行。
set -euo pipefail

# ─────────── 配置区(改这里) ───────────
SSH_HOST="root@1.2.3.4"              # 服务器登录地址,建议先配好 SSH 密钥免密
REMOTE_DIR="/var/www/moonsense"      # 服务器上的站点根目录(要和 nginx 配置里的 root 一致)

OSS_BUCKET="oss://your-bucket-name"  # OSS 方案才用得到
# ──────────────────────────────────────

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/../site" && pwd)"
[ -f "$SRC/index.html" ] || { echo "✗ 找不到 $SRC/index.html"; exit 1; }

echo "→ 源目录: $SRC  ($(du -sh "$SRC" | cut -f1))"

# 上传前自检:确保没有残留外链(有外链国内就会白图)
if grep -qE 'https://(fonts\.(googleapis|gstatic)|images\.unsplash|commons\.wikimedia)\.com' "$SRC/index.html"; then
  echo "✗ index.html 里还有外链资源,国内访问会加载失败。中止。"
  grep -oE 'https://[^"'"'"']+' "$SRC/index.html" | sort -u
  exit 1
fi
echo "✓ 自检通过:无外链资源"

case "${1:-}" in
  server)
    echo "→ 部署到 $SSH_HOST:$REMOTE_DIR"
    ssh "$SSH_HOST" "mkdir -p '$REMOTE_DIR'"
    # --delete 会清掉服务器上多余的旧文件,保证目录干净
    rsync -avz --delete --progress "$SRC/" "$SSH_HOST:$REMOTE_DIR/"
    ssh "$SSH_HOST" "chown -R www-data:www-data '$REMOTE_DIR' 2>/dev/null || chown -R nginx:nginx '$REMOTE_DIR' 2>/dev/null || true"
    ssh "$SSH_HOST" "nginx -t && systemctl reload nginx"
    echo "✓ 完成"
    ;;

  oss)
    # 需要 ossutil 2.x。先跑一次 `ossutil config` 配好 AK,或用环境变量:
    #   export OSS_ACCESS_KEY_ID=... OSS_ACCESS_KEY_SECRET=... OSS_REGION=cn-hangzhou
    echo "→ 同步到 $OSS_BUCKET"
    command -v ossutil >/dev/null || { echo "✗ 没装 ossutil"; exit 1; }
    echo "  ossutil $(ossutil version 2>&1 | head -1)"
    # 静态资源:长缓存。先传资源再传入口页
    ossutil sync "$SRC/assets/" "$OSS_BUCKET/assets/" \
      --cache-control "public, max-age=2592000" -f
    # 入口页:不缓存,保证更新立刻生效
    ossutil cp "$SRC/index.html" "$OSS_BUCKET/index.html" \
      --cache-control "no-cache, must-revalidate" \
      --content-type "text/html; charset=utf-8" -f
    echo "✓ 完成"
    echo "  注意:大陆区 OSS 的默认域名访问 HTML 会被强制下载,必须绑定已备案的自有域名。"
    ;;

  *)
    echo "用法: $0 {server|oss}"
    exit 1
    ;;
esac
