#!/data/data/com.termux/files/usr/bin/bash
# Синхронизация исходников игры в GitHub-репозиторий.
# Игра правится в ~/storage/downloads/lovegame (её видит мобильная IDE),
# а репозиторий — только зеркало для релизов.
set -euo pipefail

SRC="${SRC:-$HOME/storage/downloads/lovegame}"
DST="$(cd "$(dirname "$0")/.." && pwd)"

[ -f "$SRC/main.lua" ] || { echo "Нет $SRC/main.lua" >&2; exit 1; }

cp -f "$SRC"/*.lua "$DST"/
rm -rf "$DST/assets"
cp -r "$SRC/assets" "$DST/assets"

git -C "$DST" add -A
if git -C "$DST" diff --cached --quiet; then
    echo "Изменений нет."
    exit 0
fi

git -C "$DST" -c user.name="merzkiyrazrab" \
    -c user.email="merzkiyrazrab@users.noreply.github.com" \
    commit -m "${1:-sync: исходники из lovegame}"
git -C "$DST" push origin main
echo "Готово: https://github.com/merzkiyrazrab/MerzkiyBullet"
