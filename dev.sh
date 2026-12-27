#!/usr/bin/env bash
# Start or stop all of Brightforth locally.   ./dev.sh start | stop | status | rebuild | consoles [start|stop|status]
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(dirname "$HERE")"
LOGS="$HERE/logs"; mkdir -p "$LOGS"
# c2b-hakikisha is the name lookup Safaricom calls before a paybill payment. It is skipped when it is not cloned next to the others.
SERVICES=(auth social messenger funding wallet c2b-hakikisha ai)
port_of() {
  case "$1" in
    auth) echo 9101 ;; social) echo 9102 ;; messenger) echo 9103 ;; funding) echo 9104 ;;
    wallet) echo 9105 ;; ai) echo 9106 ;; c2b-hakikisha) echo 9107 ;;
  esac
}
present() { [ -d "$ROOT/brightforth-$1-service" ]; }
# Each service keeps a browser console in its console/ folder. This serves every one of them with python's own web server on the
# service port plus 100 (auth 9201, social 9202, messenger 9203, funding 9204, wallet 9205, ai 9206, c2b-hakikisha 9207).
CONSOLE_OFFSET="${CONSOLE_OFFSET:-100}"
console_port() { echo $(( $(port_of "$1") + CONSOLE_OFFSET )); }
consoles() {
  local s dir pidf port
  case "${1:-start}" in
    start)
      command -v python3 >/dev/null 2>&1 || { echo "python3 is needed to serve the consoles"; return 0; }
      for s in "${SERVICES[@]}"; do
        present "$s" || continue
        dir="$ROOT/brightforth-$s-service/console"
        [ -d "$dir" ] || continue
        pidf="$LOGS/console-$s.pid"
        if [ -f "$pidf" ] && kill -0 "$(cat "$pidf")" 2>/dev/null; then echo "console $s already running"; continue; fi
        port="$(console_port "$s")"
        (cd "$dir" && exec nohup python3 -m http.server "$port" --bind 127.0.0.1 > "$LOGS/console-$s.log" 2>&1) &
        echo $! > "$pidf"
        echo "console $s   http://localhost:$port"
      done ;;
    stop)
      for s in "${SERVICES[@]}"; do
        pidf="$LOGS/console-$s.pid"
        if [ -f "$pidf" ]; then kill "$(cat "$pidf")" 2>/dev/null || true; rm -f "$pidf"; echo "stopped console $s"; fi
      done ;;
    status)
      for s in "${SERVICES[@]}"; do
        present "$s" || continue
        [ -d "$ROOT/brightforth-$s-service/console" ] || continue
        port="$(console_port "$s")"
        if curl -fsS -m 2 "http://localhost:$port/" >/dev/null 2>&1; then echo "UP    console $s  :$port"; else echo "DOWN  console $s  :$port"; fi
      done ;;
    *) echo "usage: ./dev.sh consoles start|stop|status"; return 1 ;;
  esac
}
case "${1:-start}" in
  start)
    (cd "$HERE" && docker compose up -d livekit)
    echo -n "Waiting for MongoDB "
    for _ in $(seq 60); do
      (exec 3<>/dev/tcp/127.0.0.1/27017) 2>/dev/null && break
      echo -n "."; sleep 2
    done; echo
    for s in "${SERVICES[@]}"; do
      present "$s" || { echo "$s is not cloned here, skipping"; continue; }
      pidf="$LOGS/$s.pid"
      if [ -f "$pidf" ] && kill -0 "$(cat "$pidf")" 2>/dev/null; then echo "$s already running"; continue; fi
      dir="$ROOT/brightforth-$s-service"
      jar="$dir/target/brightforth-$s-service-1.0.0.jar"
      # A jar is only as new as the code it was built from, so a service is built again when its code or pom is newer.
      if [ ! -f "$jar" ] || [ -n "$(find "$dir/src" "$dir/pom.xml" -newer "$jar" -print -quit 2>/dev/null)" ]; then
        echo "building $s (its code is newer than its jar)"
        (cd "$dir" && ./mvnw -q -DskipTests package) || { echo "$s did not build. Scroll up for the reason."; exit 1; }
      fi
      (cd "$ROOT/brightforth-$s-service" && exec nohup java -jar "$jar" > "$LOGS/$s.log" 2>&1) &
      echo $! > "$pidf"
      echo "started $s   (log: brightforth/logs/$s.log)"
    done
    consoles start
    echo "Ports: auth 9101, social 9102, messenger 9103, funding 9104, wallet 9105, ai 9106, c2b-hakikisha 9107"
    echo "Consoles: the same numbers plus 100 (auth http://localhost:9201)"
    ;;
  stop)
    consoles stop
    for s in "${SERVICES[@]}"; do
      pidf="$LOGS/$s.pid"
      [ -f "$pidf" ] && { kill "$(cat "$pidf")" 2>/dev/null || true; rm -f "$pidf"; echo "stopped $s"; }
    done
    (cd "$HERE" && docker compose stop)
    ;;
  status)
    for s in "${SERVICES[@]}"; do
      present "$s" || continue
      port="$(port_of "$s")"
      if curl -fsS -m 2 "http://localhost:$port/health" >/dev/null 2>&1; then echo "UP    $s  :$port"; else echo "DOWN  $s  :$port"; fi
    done
    consoles status
    ;;
  rebuild)
    for s in "${SERVICES[@]}"; do
      present "$s" || continue
      echo "building $s"
      (cd "$ROOT/brightforth-$s-service" && ./mvnw -q -DskipTests package) || { echo "$s did not build. Scroll up for the reason."; exit 1; }
    done ;;
  consoles) consoles "${2:-start}" ;;
  *) echo "usage: ./dev.sh start|stop|status|rebuild|consoles [start|stop|status]"; exit 1 ;;
esac
