#!/usr/bin/env bash
# Löscht den heutigen Run (und Grabstein) eines Spielers, damit er nochmals spielen kann.
# Aufruf im Verzeichnis mit compose.yml:  ./reset-today.sh SPIELERNAME [YYYY-MM-DD]
set -euo pipefail

name=${1:?Aufruf: $0 SPIELERNAME [YYYY-MM-DD]}
day=${2:-$(TZ=${DUNGEON_TZ:-Europe/Zurich} date +%F)}
[[ $name =~ ^[A-Za-z0-9_.-]+$ ]] || { echo "Name enthält unerwartete Zeichen" >&2; exit 1; }

vol=$(docker volume ls -q | grep -E '(^|_)dungeon-data$' | head -1)
[ -n "$vol" ] || { echo "Volume dungeon-data nicht gefunden" >&2; exit 1; }

# ponytail: sqlite3 aus Wegwerf-Container, damit der Host keins braucht
sql() { docker run --rm --user root -v "$vol":/data keinos/sqlite3 sqlite3 /data/dungeon.db "$1"; }

docker compose stop
trap 'docker compose start' EXIT   # Server startet auch bei Fehler wieder

q="(select fp from players where name='$name' collate nocase)"
echo "Vorher:"; sql "select fp, day, score from runs where fp=$q and day='$day';"
sql "delete from tombstones where day='$day' and fp=$q; delete from runs where day='$day' and fp=$q;"
echo "Nachher (leer = gelöscht):"; sql "select fp, day, score from runs where fp=$q and day='$day';"
