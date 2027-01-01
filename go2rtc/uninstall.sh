#!/bin/bash
# Remove go2rtc and its service. ffmpeg stays, because OctoPrint uses it.
# Usage: sudo bash uninstall.sh

set -euo pipefail

if [[ $(id -u) -ne 0 ]]; then
  echo "Error: run with sudo" >&2
  exit 1
fi

systemctl disable --now go2rtc.service || true
rm -f /etc/systemd/system/go2rtc.service
rm -rf /opt/go2rtc
systemctl daemon-reload

echo "go2rtc removed. Clear its stream and snapshot URLs in OctoPrint."
