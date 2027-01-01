#!/bin/bash
# Install, remove or inspect the features in this repository.
# Each feature is a folder: its *.sh files go to /usr/local/bin and its
# systemd units go to /etc/systemd/system.

set -euo pipefail
shopt -s nullglob # a feature need not have every file type

ROOT=$(cd "$(dirname "$0")" && pwd)
BIN_DIR=/usr/local/bin
UNIT_DIR=/etc/systemd/system
FEATURES=(camera fan wifi reboot)

usage() {
  echo "Usage: $0 install|uninstall|status <feature>... | all"
  echo "Features: ${FEATURES[*]}"
  exit 1
}

# The unit to enable: the timer if the feature has one, otherwise the service.
main_unit() {
  local units=("$ROOT/$1"/*.timer)
  [[ ${#units[@]} -gt 0 ]] || units=("$ROOT/$1"/*.service)
  basename "${units[0]}"
}

install_feature() {
  local file unit
  unit=$(main_unit "$1")
  for file in "$ROOT/$1"/*.sh; do
    sudo install -m 755 "$file" "$BIN_DIR/"
  done
  for file in "$ROOT/$1"/*.{service,timer}; do
    sudo install -m 644 "$file" "$UNIT_DIR/"
  done
  sudo systemctl daemon-reload
  sudo systemctl enable "$unit"
  # restart, not start, so that reinstalling applies changes
  sudo systemctl restart "$unit"
  echo "Installed $1 ($unit)"
}

uninstall_feature() {
  local file unit
  unit=$(main_unit "$1")
  sudo systemctl disable --now "$unit" || true
  for file in "$ROOT/$1"/*.{service,timer}; do
    sudo rm -f "$UNIT_DIR/$(basename "$file")"
  done
  for file in "$ROOT/$1"/*.sh; do
    sudo rm -f "$BIN_DIR/$(basename "$file")"
  done
  sudo systemctl daemon-reload
  echo "Removed $1"
}

status_feature() {
  systemctl status --no-pager "$(main_unit "$1")" || true
}

[[ $# -ge 2 ]] || usage
action=$1
shift
case $action in
  install | uninstall | status) ;;
  *) usage ;;
esac

[[ $* == all ]] && set -- "${FEATURES[@]}"

# Check every name before changing anything
for feature in "$@"; do
  [[ " ${FEATURES[*]} " == *" $feature "* ]] || usage
done

for feature in "$@"; do
  "${action}_feature" "$feature"
done
