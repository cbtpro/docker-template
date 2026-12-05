#!/usr/bin/env bash
# 初始化或补齐 ~/.docker-template/.env，保留已有变量。
set -euo pipefail

REPO_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
TARGET="$HOME/.docker-template/.env"
PLATFORM="${1:-unix}"
case "$PLATFORM" in
  unix) DEFAULT_PATH="$HOME/docker/docker_files" ;;
  win) DEFAULT_PATH='D:/docker_files' ;;
  *) echo "用法: $0 [unix|win]" >&2; exit 1 ;;
esac
if [ "$#" -gt 1 ]; then
  echo "用法: $0 [unix|win]。已有配置只补齐缺失项。" >&2
  exit 1
fi
umask 077
mkdir -p "$(dirname "$TARGET")"
TMP=$(mktemp "$(dirname "$TARGET")/.env.XXXXXX")
trap 'rm -f "$TMP"' EXIT
cp "$REPO_ROOT/.env.template" "$TMP"

set_value() {
  local key="$1" value="$2" next
  next=$(mktemp "$(dirname "$TARGET")/.env.XXXXXX")
  KEY="$key" VALUE="$value" awk '
    index($0, ENVIRON["KEY"] "=") == 1 {
      print ENVIRON["KEY"] "=" ENVIRON["VALUE"]; next
    }
    { print }
  ' "$TMP" > "$next"
  mv "$next" "$TMP"
}
set_value DOCKER_FILE_PATH "'$DEFAULT_PATH'"
for key in OMNIROUTE_INITIAL_PASSWORD OMNIROUTE_WS_BRIDGE_SECRET JWT_SECRET API_KEY_SECRET STORAGE_ENCRYPTION_KEY REDIS_PASSWORD; do
  set_value "$key" "$(openssl rand -hex 32)"
done

# 已有全局文件优先，其次导入当前平台的旧文件。
SOURCE="$TARGET"
if [ ! -f "$SOURCE" ]; then
  SOURCE="$REPO_ROOT/.env.$PLATFORM"
fi
if [ -f "$SOURCE" ]; then
  MERGED=$(mktemp "$(dirname "$TARGET")/.env.XXXXXX")
  awk '
    FILENAME == ARGV[1] {
      print
      line=$0
      sub(/^[[:space:]]*(export[[:space:]]+)?/, "", line)
      if (line ~ /^[A-Za-z_][A-Za-z0-9_]*=/) {
        sub(/=.*/, "", line); seen[line]=1
      }
      next
    }
    FNR == 1 { print "\n# 从仓库配置样板补充的缺失项" }
    /^[A-Za-z_][A-Za-z0-9_]*=/ {
      key=$0; sub(/=.*/, "", key)
      if (!(key in seen)) print
    }
  ' "$SOURCE" "$TMP" > "$MERGED"
  mv "$MERGED" "$TMP"
fi
if [ -f "$TARGET" ]; then
  # 比较配置赋值，缺失项为空时不改写、不生成多余备份。
  if diff -q <(awk '!/^[[:space:]]*(#|$)/' "$TARGET") \
             <(awk '!/^[[:space:]]*(#|$)/' "$TMP") >/dev/null; then
    echo "全局配置已包含全部变量，保留 $TARGET。"
    exit 0
  fi
  cp -p "$TARGET" "$TARGET.backup-$(date +%Y%m%d-%H%M%S)-$$"
fi
mv "$TMP" "$TARGET"
chmod 600 "$TARGET"
echo "已初始化或补齐 $TARGET，已有配置值已保留。"
