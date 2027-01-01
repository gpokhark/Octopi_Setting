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
# "install all" leaves out reboot: it can ruin a print, so it must be named
SAFE_FEATURES=(camera fan wifi)

usage() {
  echo "Usage: $0 install|uninstall|status <feature>... | all"
  echo "Features: ${FEATURES[*]}"
  echo "'install all' does not include reboot; name it to install it."
  exit 1
}

# The unit to enable: the timer if the feature has one, otherwise the service.
main_unit() {
  local units=("$ROOT/$1"/*.timer)
  [[ ${#units[@]} -gt 0 ]] || units=("$ROOT/$1"/*.service)
  basename "${units[0]}"
}

# Two separate answers, typed at a terminal, before the daily reboot is installed.
confirm_reboot() {
  local answer
  if [[ ! -t 0 ]]; then
    echo "reboot can only be installed from an interactive terminal." >&2
    return 1
  fi
  cat <<'WARNING'

!!! WARNING: DAILY REBOOT !!!
This restarts the Raspberry Pi every day at 2:00 AM, even while it is printing.
A print running at that time WILL FAIL.

WARNING
  read -r -p "Confirmation 1 of 2. Continue? [y/N] " answer || return 1
  [[ $answer == [yY] ]] || return 1
  read -r -p "Confirmation 2 of 2. Type REBOOT DAILY to install: " answer || return 1
  [[ $answer == "REBOOT DAILY" ]]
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

if [[ $* == all ]]; then
  if [[ $action == install ]]; then
    set -- "${SAFE_FEATURES[@]}"
    echo "Skipping reboot. To install it: $0 install reboot"
  else
    set -- "${FEATURES[@]}"
  fi
fi

# Check every name before changing anything
for feature in "$@"; do
  [[ " ${FEATURES[*]} " == *" $feature "* ]] || usage
done

# Ask before changing anything, so that declining installs nothing
if [[ $action == install && " $* " == *" reboot "* ]]; then
  confirm_reboot || {
    echo "Cancelled. Nothing was installed." >&2
    exit 1
  }
fi

for feature in "$@"; do
  "${action}_feature" "$feature"
done
