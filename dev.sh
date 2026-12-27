#!/usr/bin/env bash
# Start or stop all of BrightSist locally.   ./dev.sh start | stop | status | rebuild | consoles [start|stop|status]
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
present() { [ -d "$ROOT/brightsist-$1-service" ]; }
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
        dir="$ROOT/brightsist-$s-service/console"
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
        [ -d "$ROOT/brightsist-$s-service/console" ] || continue
        port="$(console_port "$s")"
        if curl -fsS -m 2 "http://localhost:$port/" >/dev/null 2>&1; then echo "UP    console $s  :$port"; else echo "DOWN  console $s  :$port"; fi
      done ;;
    *) echo "usage: ./dev.sh consoles start|stop|status"; return 1 ;;
  esac
}
# Messages anyone can read. Colour only when a person is watching.
if [ -t 1 ]; then G=$'\033[32m'; R=$'\033[31m'; Y=$'\033[33m'; N=$'\033[0m'; else G=""; R=""; Y=""; N=""; fi
ok()   { echo "${G}OK     ${N} $*"; }
bad()  { echo "${R}PROBLEM${N} $*"; }
note() { echo "${Y}NOTE   ${N} $*"; }

# The database addresses the services use, as host:port, read from their .env files. Names and passwords are dropped.
mongo_addresses() {
  local s env uri part
  {
    for s in "${SERVICES[@]}"; do
      env="$ROOT/brightsist-$s-service/.env"
      [ -f "$env" ] || continue
      uri="$(grep -m1 '^MONGODB_URI=' "$env" | cut -d= -f2- | tr -d "\"'\r" || true)"
      case "$uri" in mongodb://*) ;; *) continue ;; esac
      uri="${uri#mongodb://}"; uri="${uri%%/*}"; uri="${uri%%\?*}"; uri="${uri##*@}"
      for part in ${uri//,/ }; do
        case "$part" in *:*) echo "$part" ;; *) echo "$part:27017" ;; esac
      done
    done
  } | sort -u
}
answers() { timeout 3 bash -c 'exec 3<>"/dev/tcp/$0/$1"' "${1%:*}" "${1##*:}" 2>/dev/null; }
on_this_computer() {
  case "${1%:*}" in localhost|127.*) return 0 ;; esac
  ip -o -4 addr show 2>/dev/null | grep -qF " ${1%:*}/"
}
# Sets ADDRESSES and SILENT (the ones that do not answer).
look_at_mongo() {
  local a
  ADDRESSES="$(mongo_addresses)"; [ -n "$ADDRESSES" ] || ADDRESSES="127.0.0.1:27017"
  SILENT=""
  for a in $ADDRESSES; do answers "$a" || SILENT="$SILENT $a"; done
}
as_admin() {
  if [ "$(id -u)" = 0 ]; then "$@"; elif [ -t 0 ]; then sudo "$@"; else sudo -n "$@"; fi
}
restart_mongo() {
  if command -v systemctl >/dev/null 2>&1 && systemctl cat mongod >/dev/null 2>&1; then
    note "Restarting MongoDB. Your computer may ask for your password."
    as_admin systemctl restart mongod
  elif docker inspect brightsist-mongo >/dev/null 2>&1; then
    note "Starting the MongoDB container."
    docker restart brightsist-mongo >/dev/null
  else
    bad "This script does not know how MongoDB was installed here, so start it yourself."
    return 1
  fi
}
# Makes sure the database answers before any service is started, restarting it when it is on this computer.
ensure_mongo() {
  local a local_one=""
  echo "Checking the database (MongoDB)..."
  look_at_mongo
  if [ -z "$SILENT" ]; then ok "MongoDB is answering on" $ADDRESSES; return 0; fi
  bad "MongoDB is not answering on$SILENT. The services cannot work without it."
  for a in $SILENT; do
    if on_this_computer "$a"; then local_one=yes; else
      note "${a%:*} is not an address of this computer right now. If it is a Docker address, start Docker. If it is another server, check that server."
    fi
  done
  if [ -n "$local_one" ]; then
    if ! restart_mongo; then
      bad "MongoDB could not be restarted. Try: sudo systemctl restart mongod"
      return 1
    fi
    for _ in $(seq 15); do
      look_at_mongo; [ -z "$SILENT" ] && break; sleep 2
    done
  fi
  if [ -z "$SILENT" ]; then ok "MongoDB is back and answering on" $ADDRESSES; return 0; fi
  bad "MongoDB is still not answering on$SILENT."
  echo "        See why:    sudo systemctl status mongod --no-pager"
  echo "        If it runs but not on that address, add the address to bindIp in /etc/mongod.conf and restart it."
  return 1
}
# Why a service stopped, in plain words.
why() {
  local log="$LOGS/$1.log" missing
  if grep -qE 'MongoSocketOpenException|MongoTimeoutException|DataAccessResourceFailureException' "$log" 2>/dev/null; then
    echo "it could not reach the database (MongoDB)"
  elif grep -qE 'was already in use|Address already in use' "$log" 2>/dev/null; then
    echo "another program is already using port $(port_of "$1")"
  elif missing="$(grep -m1 -oE "Could not resolve placeholder '[A-Za-z0-9_.-]+'" "$log" 2>/dev/null)"; then
    echo "a setting is missing from its .env: ${missing##*placeholder }"
  else
    echo "it stopped while starting. Read brightsist/logs/$1.log"
  fi
}
alive() { [ -f "$LOGS/$1.pid" ] && kill -0 "$(cat "$LOGS/$1.pid")" 2>/dev/null; }
failed() { grep -q 'Application run failed' "$LOGS/$1.log" 2>/dev/null; }
healthy() { curl -fsS -m 2 "http://localhost:$(port_of "$1")/health" >/dev/null 2>&1; }

start_service() {
  local s="$1" dir jar
  dir="$ROOT/brightsist-$s-service"
  jar="$dir/target/brightsist-$s-service-1.0.0.jar"
  if alive "$s"; then
    if failed "$s"; then kill "$(cat "$LOGS/$s.pid")" 2>/dev/null || true; sleep 1
    else echo "$s already running"; return 0; fi
  fi
  # A jar is only as new as the code it was built from, so a service is built again when its code or pom is newer.
  if [ ! -f "$jar" ] || [ -n "$(find "$dir/src" "$dir/pom.xml" -newer "$jar" -print -quit 2>/dev/null)" ]; then
    echo "building $s (its code is newer than its jar)"
    (cd "$dir" && ./mvnw -q -DskipTests package) || { bad "$s did not build. Scroll up for the reason."; exit 1; }
  fi
  (cd "$dir" && exec nohup java -jar "$jar" > "$LOGS/$s.log" 2>&1) &
  echo $! > "$LOGS/$s.pid"
  echo "started $s   (log: brightsist/logs/$s.log)"
}
# Waits for each service to be ready or to fail. Sets NOT_READY and NEEDS_MONGO.
wait_for() {
  local pending="$*" left s end
  end=$((SECONDS + ${WAIT_SECONDS:-300}))
  NOT_READY=""; NEEDS_MONGO=""
  echo "Waiting for the services to be ready. This can take a few minutes..."
  while [ -n "$pending" ] && [ "$SECONDS" -lt "$end" ]; do
    left=""
    for s in $pending; do
      if healthy "$s"; then ok "$s is ready"
      elif failed "$s" || ! alive "$s"; then
        bad "$s did not start: $(why "$s")"
        NOT_READY="$NOT_READY $s"
        case "$(why "$s")" in *MongoDB*) NEEDS_MONGO="$NEEDS_MONGO $s" ;; esac
      else left="$left $s"; fi
    done
    pending="${left# }"
    [ -z "$pending" ] || sleep "${POLL_SECONDS:-3}"
  done
  for s in $pending; do
    note "$s is taking longer than usual. Check again with ./dev.sh status"
    NOT_READY="$NOT_READY $s"
  done
}
case "${1:-start}" in
  start)
    (cd "$HERE" && docker compose up -d livekit)
    ensure_mongo || { bad "Nothing else was started. Fix MongoDB, then run ./dev.sh start again."; exit 1; }
    wanted=()
    for s in "${SERVICES[@]}"; do
      present "$s" || { echo "$s is not cloned here, skipping"; continue; }
      start_service "$s"
      wanted+=("$s")
    done
    consoles start
    wait_for "${wanted[@]}"
    if [ -n "$NEEDS_MONGO" ]; then
      note "The database stopped answering while the services were starting. Trying once more."
      again="$NEEDS_MONGO"; others="$NOT_READY"
      for s in $again; do others="${others/ $s/}"; done
      if ensure_mongo; then
        for s in $again; do start_service "$s"; done
        wait_for $again
        NOT_READY="$others$NOT_READY"
      fi
    fi
    echo "Ports: auth 9101, social 9102, messenger 9103, funding 9104, wallet 9105, ai 9106, c2b-hakikisha 9107"
    echo "Consoles: the same numbers plus 100 (auth http://localhost:9201)"
    if [ -z "$NOT_READY" ]; then ok "Everything is ready."; else bad "Not ready:$NOT_READY"; exit 1; fi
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
    look_at_mongo
    if [ -z "$SILENT" ]; then ok "MongoDB is answering on" $ADDRESSES
    else bad "MongoDB is not answering on$SILENT. Run ./dev.sh start and it will try to restart it."; fi
    for s in "${SERVICES[@]}"; do
      present "$s" || continue
      port="$(port_of "$s")"
      if healthy "$s"; then echo "UP    $s  :$port"
      elif failed "$s" || { [ -f "$LOGS/$s.pid" ] && ! alive "$s"; }; then echo "DOWN  $s  :$port   $(why "$s")"
      elif alive "$s"; then echo "DOWN  $s  :$port   still starting, check again in a minute"
      else echo "DOWN  $s  :$port   not started"; fi
    done
    consoles status
    ;;
  rebuild)
    for s in "${SERVICES[@]}"; do
      present "$s" || continue
      echo "building $s"
      (cd "$ROOT/brightsist-$s-service" && ./mvnw -q -DskipTests package) || { echo "$s did not build. Scroll up for the reason."; exit 1; }
    done ;;
  consoles) consoles "${2:-start}" ;;
  *) echo "usage: ./dev.sh start|stop|status|rebuild|consoles [start|stop|status]"; exit 1 ;;
esac
