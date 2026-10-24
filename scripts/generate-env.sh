#!/usr/bin/env bash
#
# 从 .env.template 生成本地环境文件，并自动填充随机密钥。
#
# 用法（在仓库根目录执行）：
#   ./scripts/generate-env.sh              # 生成 .env.unix（Linux / macOS）
#   ./scripts/generate-env.sh win          # 生成 .env.win（Windows）
#   ./scripts/generate-env.sh unix --force # 已存在时覆盖
#
# 生成的文件包含密钥，已在 .gitignore 中排除，不要提交到 Git。
# 需要重新生成密钥时：先备份旧文件，再带 --force 执行，然后重启对应容器。

set -euo pipefail

REPO_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
TEMPLATE="$REPO_ROOT/.env.template"
SCRIPT_NAME=$(basename "${BASH_SOURCE[0]}")

PLATFORM="${1:-unix}"
FORCE=0
[ "${2:-}" = "--force" ] && FORCE=1

case "$PLATFORM" in
  unix) TARGET="$REPO_ROOT/.env.unix"; DEFAULT_PATH="$HOME/docker/docker_files" ;;
  win)  TARGET="$REPO_ROOT/.env.win";  DEFAULT_PATH='D:\docker_files' ;;
  *)
    echo "用法: $SCRIPT_NAME [unix|win] [--force]" >&2
    exit 1
    ;;
esac

if [ ! -f "$TEMPLATE" ]; then
  echo "找不到模板文件：$TEMPLATE" >&2
  exit 1
fi

if [ -f "$TARGET" ] && [ "$FORCE" -eq 0 ]; then
  echo "已存在 $(basename "$TARGET")，不覆盖。需要重新生成请执行：" >&2
  echo "  $SCRIPT_NAME $PLATFORM --force" >&2
  exit 1
fi

# 生成随机值：十六进制，避免在 env 文件里出现引号和转义问题
rand() { openssl rand -hex "$1"; }

# 就地替换模板里的 KEY= 行，保留原有位置和注释
set_kv() {
  local file="$1" key="$2" val="$3" tmp
  tmp=$(mktemp)
  awk -v k="$key" -v v="$val" '
    $0 ~ "^" k "=" { print k "=" v; found = 1; next }
    { print }
    END { if (!found) print k "=" v }
  ' "$file" > "$tmp"
  mv "$tmp" "$file"
}

cp "$TEMPLATE" "$TARGET"

set_kv "$TARGET" DOCKER_FILE_PATH "$DEFAULT_PATH"

# OmniRoute：单容器模板首次启动要设置初始密码
set_kv "$TARGET" OMNIROUTE_INITIAL_PASSWORD "$(rand 12)"
# OmniRoute：会话签名与 API Key 加密
set_kv "$TARGET" OMNIROUTE_WS_BRIDGE_SECRET "$(rand 32)"
set_kv "$TARGET" JWT_SECRET "$(rand 32)"
set_kv "$TARGET" API_KEY_SECRET "$(rand 32)"
# OmniRoute：对象存储加密密钥
set_kv "$TARGET" STORAGE_ENCRYPTION_KEY "$(rand 32)"
# Redis 集群：6 个节点共用
set_kv "$TARGET" REDIS_PASSWORD "$(rand 24)"

echo "已生成 $(basename "$TARGET")"
echo "  DOCKER_FILE_PATH = $DEFAULT_PATH"
echo "  密钥已随机生成（OmniRoute、Redis）"
echo
echo "还需要手工设置的两处（不在 .env.* 里，直接写在 compose 中）："
echo "  project-management/plane/docker-compose.yml"
echo "    SECRET_KEY=$(rand 32)"
echo "    LIVE_SERVER_SECRET_KEY=$(rand 32)"
echo "  project-management/open-project/docker-compose.yml"
echo "    SECRET_KEY_BASE=$(rand 32)"
echo
echo "以上值每次执行都不一样。把它们填进 compose 后执行 up -d 重建容器。"
echo "生成的文件含密钥，不要提交到 Git。"
