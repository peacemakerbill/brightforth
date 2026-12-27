#!/usr/bin/env bash
# Brightforth on Kubernetes.   bash k8s.sh cluster | build | up | forward | status | logs <service> | render | backup | down
# build, up and render also take one service name, for example: bash k8s.sh up auth
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../../.." && pwd)"
NS=brightforth
SERVICES=(auth social messenger funding wallet ai c2b-hakikisha)
MODE=local DOMAIN=example.com ISSUER=letsencrypt IMAGE_PREFIX=brightforth TAG=local MONGO=cluster LIVEKIT=yes FILES=cluster FILES_DIR=
TIME_ZONE=
BACKUP_DIR="$HOME/brightforth-backups" KEEP_DAYS=14 BACKUP_COPY_TO= BACKUP_MONGO_URI=
# shellcheck source=/dev/null
source "$HERE/settings.conf"
# shellcheck source=/dev/null
[ ! -f "$HERE/settings.local.conf" ] || source "$HERE/settings.local.conf"

# Empty means the whole platform.
ONLY=""
case "${1:-}" in build|up|render) ONLY="${2:-}" ;; esac
if [ -n "$ONLY" ]; then
  [[ " ${SERVICES[*]} " == *" $ONLY "* ]] || { echo "  x Unknown service: $ONLY. Use one of: ${SERVICES[*]}" >&2; exit 1; }
  SERVICES=("$ONLY")
fi

die() { echo "  x $*" >&2; exit 1; }
need() { command -v "$1" >/dev/null 2>&1 || die "$1 is not installed"; }
k() { kubectl -n "$NS" "$@"; }
repo() { echo "$ROOT/brightforth-$1-service"; }
# What gets restarted and copied: the chosen service, or every service and the web app.
targets() { if [ -n "$ONLY" ]; then echo "$ONLY"; else echo "${SERVICES[*]} web"; fi; }
# The last value of a name in a .env file. The value is used, never printed.
env_value() { sed -n "s/^[[:space:]]*$2=//p" "$1" | tail -n 1 | sed "s/[[:space:]]*\r\?$//; s/^\"\(.*\)\"$/\1/; s/^'\(.*\)'$/\1/"; }
# The folder on this computer that holds uploaded files.
files_dir() {
  local dir="$FILES_DIR"
  if [ -z "$dir" ] && [ -f "$(repo social)/.env" ]; then dir="$(env_value "$(repo social)/.env" STORAGE_ROOT)"; fi
  dir="${dir:-$HOME/MyProjects/file-storage/BrightForth}"; dir="${dir/#\~/$HOME}"
  [[ "$dir" =~ ^/[A-Za-z0-9._/-]+$ ]] || die "The files folder must be a full path without spaces: $dir"
  echo "${dir%/}"
}
check_mode() {
  case "$FILES" in cluster) ;; computer) [ "$MODE" != server ] || die "FILES=computer does not work with MODE=server. Set FILES=cluster" ;;
    *) die "FILES in settings.conf is computer or cluster" ;; esac
  case "$MODE" in local) ;; server|tunnel) [ "$DOMAIN" != example.com ] || die "Set DOMAIN in settings.local.conf" ;;
    *) die "MODE is local, server or tunnel" ;; esac
}
livekit_on() {
  local f; f="$(repo messenger)/.env"
  [ "$MODE" != tunnel ] && [ "$LIVEKIT" = yes ] && [ -f "$f" ] && [ -n "$(env_value "$f" LIVEKIT_API_KEY)" ] && [ -n "$(env_value "$f" LIVEKIT_API_SECRET)" ] || return 1
  # On this computer, an address elsewhere in the .env (LiveKit Cloud) is used as it is.
  [ "$MODE" != local ] || case "$(env_value "$f" LIVEKIT_URL)" in ""|*//localhost*|*//127.0.0.1*) ;; *) return 1 ;; esac
}
# Services store times as local wall-clock time, so the cluster has to use the same zone as this computer.
time_zone() {
  local z="$TIME_ZONE"
  [ -n "$z" ] || z="$(cat /etc/timezone 2>/dev/null || true)"
  [ -n "$z" ] || z="$(timedatectl show -p Timezone --value 2>/dev/null || true)"
  echo "${z:-UTC}"
}

# A local cluster that can see the files folder. The folder has to be named when the cluster is made.
cluster() {
  need kind; need docker; check_mode
  ! kind get clusters 2>/dev/null | grep -qx brightforth || die "The cluster exists already. Remove it first: kind delete cluster --name brightforth"
  if [ "$FILES" != computer ]; then kind create cluster --name brightforth; restart_at_boot; return; fi
  local dir; dir="$(files_dir)"
  mkdir -p "$dir"
  kind create cluster --name brightforth --config - <<YAML
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
nodes:
  - role: control-plane
    extraMounts:
      - hostPath: $dir
        containerPath: $dir
YAML
  restart_at_boot
}
# So the platform comes back by itself after a power cut or restart.
restart_at_boot() { docker update --restart unless-stopped brightforth-control-plane >/dev/null; }

# With FILES=computer the services use your folder, at the same path, and run as you so the files stay yours.
use_my_files() {
  if [ "$FILES" != computer ]; then cat; return; fi
  local dir; dir="$(files_dir)"
  sed -e "s#/data/files#$dir#g" \
      -e "s#runAsUser: 65534\$#runAsUser: $(id -u)#" -e "s#runAsGroup: 65534\$#runAsGroup: $(id -g)#" -e "s#fsGroup: 65534\$#fsGroup: $(id -g)#" \
      -e "/persistentVolumeClaim:\$/{N;s#persistentVolumeClaim:\n\( *\)claimName: [a-z]*-files#hostPath:\n\1path: $dir\n\1type: Directory#}"
}

render() {
  local pull=IfNotPresent from="$HERE/base"
  [ -z "$ONLY" ] || from="$(repo "$ONLY")/deploy/kubernetes"
  [ "$MODE" != server ] || pull=Always
  kubectl kustomize "$from" | sed -e "s#image: brightforth/brightforth-\([a-z0-9-]*\):local#image: $IMAGE_PREFIX/brightforth-\1:$TAG#" -e "s#imagePullPolicy: IfNotPresent#imagePullPolicy: $pull#" | use_my_files
}

build() {
  need docker; need kubectl; check_mode
  [ -n "$ONLY" ] || need flutter
  local s
  for s in "${SERVICES[@]}"; do
    echo "building $s"
    docker build -q -t "$IMAGE_PREFIX/brightforth-$s:$TAG" "$(repo "$s")" >/dev/null || die "$s did not build"
  done
  [ -z "$ONLY" ] || { load; return; }
  echo "building the web app"
  local defines=()
  if [ "$MODE" != local ]; then
    local pair
    for pair in AUTH_URL:auth SOCIAL_URL:social MESSENGER_URL:messenger FUNDING_URL:funding WALLET_URL:wallet AI_URL:ai HAKIKISHA_URL:hakikisha; do
      defines+=("--dart-define=${pair%%:*}=https://${pair##*:}.$DOMAIN")
    done
  fi
  (cd "$ROOT/brightforth-flutter-frontend" && flutter build web --release "${defines[@]}") || die "The web app did not build"
  docker build -q -t "$IMAGE_PREFIX/brightforth-web:$TAG" -f "$HERE/web/Dockerfile" "$ROOT/brightforth-flutter-frontend/build/web" >/dev/null
  load
}

# A cluster on this computer does not look in Docker for images, so they are copied in. A real cluster pulls them.
load() {
  need kubectl
  local context s; context="$(kubectl config current-context 2>/dev/null || true)"
  for s in $(targets); do
    local image="$IMAGE_PREFIX/brightforth-$s:$TAG"
    if [ "$MODE" = server ]; then echo "pushing $image"; docker push -q "$image" >/dev/null || die "Could not push $image. Sign in with docker login"
    else case "$context" in
      kind-*) kind load docker-image "$image" --name "${context#kind-}" ;;
      k3d-*) k3d image import "$image" -c "${context#k3d-}" ;;
      minikube) minikube image load "$image" ;;
    esac; fi
  done
  echo "images ready"
}

secrets() {
  local s dir file
  for s in "${SERVICES[@]}"; do
    dir="$(repo "$s")"
    [ -f "$dir/.env" ] || die "No .env in $dir. Copy .env.example and fill it in"
    git -C "$dir" check-ignore -q .env 2>/dev/null || die "$dir/.env is not ignored by git. Fix that first"
    # Goes straight from the file to the cluster. Nothing is written to disk or shown.
    k create secret generic "$s-env" --from-file=.env="$dir/.env" --dry-run=client -o yaml | k apply -f - >/dev/null
  done
  file=""
  [[ " ${SERVICES[*]} " != *" auth "* ]] || file="$(env_value "$(repo auth)/.env" FIREBASE_CREDENTIALS_FILE)"
  file="${file/#\~/$HOME}"
  if [ -n "$file" ] && [ "${file#/}" = "$file" ]; then file="$(repo auth)/$file"; fi
  if [ -n "$file" ] && [ -f "$file" ]; then
    k create secret generic auth-firebase --from-file=firebase.json="$file" --dry-run=client -o yaml | k apply -f - >/dev/null
  fi
  if [[ " ${SERVICES[*]} " == *" messenger "* ]] && livekit_on; then
    local f; f="$(repo messenger)/.env"
    k create secret generic livekit-keys --from-env-file=<(printf 'LIVEKIT_KEYS=%s: %s\n' "$(env_value "$f" LIVEKIT_API_KEY)" "$(env_value "$f" LIVEKIT_API_SECRET)") \
      --dry-run=client -o yaml | k apply -f - >/dev/null
  fi
  if [ "$MODE" = tunnel ]; then
    local t="$HERE/tunnel.env"
    [ -f "$t" ] && [ -n "$(env_value "$t" TUNNEL_TOKEN)" ] || die "Put the Cloudflare tunnel token in $t (see tunnel.env.example)"
    git -C "$HERE" check-ignore -q tunnel.env || die "$t is not ignored by git. Fix that first"
    k create secret generic tunnel --from-env-file="$t" --dry-run=client -o yaml | k apply -f - >/dev/null
  fi
  echo "secrets set from the .env files"
}

# The settings that differ inside the cluster. They win over the same names in .env.
urls() {
  local s db app="https://app.$DOMAIN"
  for s in "${SERVICES[@]}"; do
    local opts=("--from-literal=TZ=$(time_zone)")
    if [ $s = messenger ] && livekit_on; then
      opts+=(--from-literal=LIVEKIT_API_URL=http://livekit:7880)
      # 9107 is the port ./dev.sh uses; forward opens it here too.
      [ "$MODE" != local ] || opts+=(--from-literal=LIVEKIT_URL=ws://localhost:9107)
    fi
    if [ "$MONGO" = cluster ]; then
      case $s in wallet) db=brightforth_wallet_usd ;; c2b-hakikisha) db=brightforth_hakikisha ;; *) db=brightforth_$s ;; esac
      opts+=("--from-literal=MONGODB_URI=mongodb://mongo:27017/$db?replicaSet=rs0")
    fi
    if [ $s = auth ] && k get secret auth-firebase >/dev/null 2>&1; then opts+=(--from-literal=FIREBASE_CREDENTIALS_FILE=/app/secrets/firebase.json); fi
    if [ "$MODE" != local ]; then
      opts+=("--from-literal=ALLOWED_ORIGINS=$app" --from-literal=CONSOLE_ENABLED=false --from-literal=SERVER_FORWARD_HEADERS_STRATEGY=native)
      case $s in
        auth) opts+=("--from-literal=AUTH_PUBLIC_URL=https://auth.$DOMAIN" "--from-literal=APP_WEB_URL=$app" "--from-literal=PASSKEY_RP_ID=$DOMAIN") ;;
        messenger) opts+=("--from-literal=STORAGE_PUBLIC_BASE_URL=https://messenger.$DOMAIN" "--from-literal=CALLS_LINK_BASE_URL=$app/#/call"
                     "--from-literal=GROUP_INVITE_BASE_URL=$app/#/join")
                   # Without its own LiveKit the address in the messenger .env is used.
                   if [ "$MODE" = server ] && livekit_on; then opts+=("--from-literal=LIVEKIT_URL=wss://calls.$DOMAIN"); fi ;;
        wallet) opts+=("--from-literal=PUBLIC_URL=https://wallet.$DOMAIN" "--from-literal=FRONTEND_URL=$app" "--from-literal=APP_URL=$app"
                     "--from-literal=CORS_ALLOWED_ORIGINS=$app" "--from-literal=APP_OPEN_URL=https://auth.$DOMAIN/api/v1/auth/open") ;;
      esac
    fi
    k delete configmap "$s-urls" --ignore-not-found >/dev/null
    [ ${#opts[@]} -eq 0 ] || k create configmap "$s-urls" "${opts[@]}" >/dev/null
  done
}

# On this computer the browser sends call audio and video straight to the cluster node's address.
run_livekit() {
  local file="$HERE/livekit/livekit.yaml" ip=""
  if [ "$MODE" = local ]; then
    ip="$(kubectl get nodes -o 'jsonpath={.items[0].status.addresses[?(@.type=="InternalIP")].address}')"
    ip="${ip%% *}"
    [ -n "$ip" ] || die "Could not read the address of the cluster node"
    sed "s/^\( *\)use_external_ip: true$/\1use_external_ip: false\n\1node_ip: $ip/" "$file" | k apply -f -
  else
    k apply -f "$file"
  fi
  k rollout status deployment/livekit --timeout=300s || die "LiveKit did not start. See: bash k8s.sh logs livekit"
}

up() {
  need kubectl; need git; check_mode
  if [ "$FILES" = computer ] && [[ "$(kubectl config current-context 2>/dev/null)" == kind-* ]]; then
    local node; node="$(kubectl config current-context)"; node="${node#kind-}-control-plane"
    docker exec "$node" test -d "$(files_dir)" || die "This cluster cannot see $(files_dir). Make it again: kind delete cluster --name brightforth, then bash k8s.sh cluster"
  fi
  kubectl apply -f "$HERE/namespace.yaml"
  secrets
  urls
  [ "$MONGO" != cluster ] || { k apply -f "$HERE/mongo.yaml"; k rollout status statefulset/mongo --timeout=300s; }
  render | kubectl apply -f -
  if [[ " ${SERVICES[*]} " != *" messenger "* ]]; then :; elif livekit_on; then run_livekit; else echo "calls: LiveKit is not being run"; fi
  if [ "$MODE" = server ]; then sed "s/__DOMAIN__/$DOMAIN/g; s/__ISSUER__/$ISSUER/g" "$HERE/ingress.yaml" | k apply -f -; fi
  if [ "$MODE" = tunnel ] && [ -z "$ONLY" ]; then
    sed "s/__DOMAIN__/$DOMAIN/g" "$HERE/tunnel.yaml" | k apply -f -
    k rollout restart deployment/gateway deployment/cloudflared >/dev/null
  fi
  # Restarted so that a changed .env or a newly built image is picked up.
  local s
  for s in $(targets); do k rollout restart "deployment/$s" >/dev/null; done
  for s in $(targets); do k rollout status "deployment/$s" --timeout=600s || die "$s did not start. See: bash k8s.sh logs $s"; done
  if [ -n "$ONLY" ]; then echo "$ONLY is running"; elif [ "$MODE" != local ]; then echo "Open https://app.$DOMAIN"; else echo "Now run: bash k8s.sh forward"; fi
}

# The same addresses as ./dev.sh, so the app and the consoles work unchanged. Stop ./dev.sh first.
forward() {
  need kubectl
  [ "$MODE" = local ] || die "forward is for MODE=local. Open https://app.$DOMAIN"
  local pids=() x
  trap 'kill "${pids[@]}" 2>/dev/null || true' EXIT INT TERM
  local calls=""
  ! k get deployment livekit >/dev/null 2>&1 || calls=livekit:9107:7880
  for x in $calls auth:9101:9101 social:9102:9102 messenger:9103:9103 funding:9104:9104 wallet:9105:9105 ai:9106:9106 c2b-hakikisha:9110:9110 web:2000:80; do
    IFS=: read -r name from to <<<"$x"
    k port-forward "service/$name" "$from:$to" >/dev/null &
    pids+=($!)
  done
  echo "App       http://localhost:2000"
  echo "Consoles  http://localhost:9101/console/ (and 9102 to 9106, 9110)"
  echo "Press Ctrl+C to stop."
  wait
}

# The database and the uploaded files, kept for KEEP_DAYS days and copied to another machine when one is set.
backup() {
  check_mode
  local stamp s uri; stamp="$(date +%F-%H%M)"
  umask 077
  mkdir -p "$BACKUP_DIR"
  if [ "$MONGO" = cluster ]; then
    need kubectl
    k exec statefulset/mongo -- mongodump --quiet --archive --gzip > "$BACKUP_DIR/brightforth-db-$stamp.gz"
  else
    need mongodump
    uri="${BACKUP_MONGO_URI:-$(env_value "$(repo auth)/.env" MONGODB_URI | sed -E 's#(//[^/]+)/[^?]*#\1/#')}"
    [ -n "$uri" ] || uri="mongodb://localhost:27017/?directConnection=true"
    # Passed through a config so that a password does not show in the process list.
    mongodump --quiet --config=<(printf 'uri: "%s"\n' "$uri") --archive="$BACKUP_DIR/brightforth-db-$stamp.gz" --gzip
  fi
  if [ "$FILES" = computer ]; then
    local dir; dir="$(files_dir)"
    tar -czf "$BACKUP_DIR/brightforth-files-$stamp.tar.gz" -C "$(dirname "$dir")" "$(basename "$dir")"
  else
    need kubectl
    for s in auth social messenger; do
      k exec "deployment/$s" -- tar -C /data -czf - files > "$BACKUP_DIR/brightforth-files-$s-$stamp.tar.gz"
    done
  fi
  find "$BACKUP_DIR" -maxdepth 1 -type f -name 'brightforth-*.gz' -mtime +"$KEEP_DAYS" -delete
  echo "saved in $BACKUP_DIR"
  if [ -n "$BACKUP_COPY_TO" ]; then
    need rsync
    rsync -a "$BACKUP_DIR/" "$BACKUP_COPY_TO/"
    echo "copied to $BACKUP_COPY_TO"
  fi
}

case "${1:-}" in
  cluster) cluster ;;
  backup) backup ;;
  build) build ;;
  up) up ;;
  forward) forward ;;
  status) need kubectl; k get pods,services,ingress ;;
  logs) need kubectl; k logs -f "deployment/${2:?which service, for example auth}" ;;
  render) need kubectl; render ;;
  # Volumes (the database and uploaded files) and secrets are kept.
  down) need kubectl; k delete deployment,statefulset,ingress --all ;;
  *) sed -n '2p' "$0" | sed 's/^# //'; exit 1 ;;
esac
