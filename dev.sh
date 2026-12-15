#!/usr/bin/env bash
# Start or stop all of Brightforth locally.   ./dev.sh start | stop | status
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(dirname "$HERE")"
LOGS="$HERE/logs"; mkdir -p "$LOGS"
SERVICES=(auth social messenger funding wallet ai)
case "${1:-start}" in
  start)
    (cd "$HERE" && docker compose up -d)
    echo -n "Waiting for MongoDB "
    for _ in $(seq 60); do
      (cd "$HERE" && docker compose ps mongo | grep -q '(healthy)') && break
      echo -n "."; sleep 2
    done; echo
    for s in "${SERVICES[@]}"; do
      pidf="$LOGS/$s.pid"
      if [ -f "$pidf" ] && kill -0 "$(cat "$pidf")" 2>/dev/null; then echo "$s already running"; continue; fi
      jar="$ROOT/brightforth-$s-service/target/brightforth-$s-service-1.0.0.jar"
      [ -f "$jar" ] || (cd "$ROOT/brightforth-$s-service" && ./mvnw -q -DskipTests package)
      (cd "$ROOT/brightforth-$s-service" && exec nohup java -jar "$jar" > "$LOGS/$s.log" 2>&1) &
      echo $! > "$pidf"
      echo "started $s   (log: brightforth/logs/$s.log)"
    done
    echo "Ports: auth 9101, social 9102, messenger 9103, funding 9104, wallet 9105, ai 9106"
    ;;
  stop)
    for s in "${SERVICES[@]}"; do
      pidf="$LOGS/$s.pid"
      [ -f "$pidf" ] && { kill "$(cat "$pidf")" 2>/dev/null || true; rm -f "$pidf"; echo "stopped $s"; }
    done
    (cd "$HERE" && docker compose stop)
    ;;
  status)
    port=9101
    for s in "${SERVICES[@]}"; do
      if curl -fsS -m 2 "http://localhost:$port/health" >/dev/null 2>&1; then echo "UP    $s  :$port"; else echo "DOWN  $s  :$port"; fi
      port=$((port+1))
    done
    ;;
  *) echo "usage: ./dev.sh start|stop|status"; exit 1 ;;
esac
