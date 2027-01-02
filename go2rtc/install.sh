#!/bin/bash
# Install or update go2rtc to serve a Prusa Buddy3D camera over HTTP.
# Usage: sudo bash install.sh <camera-ip> [width]

set -euo pipefail

APP_DIR=/opt/go2rtc
UNIT=/etc/systemd/system/go2rtc.service
SRC_DIR=$(cd "$(dirname "$0")" && pwd)

die() {
  echo "Error: $*" >&2
  exit 1
}

[[ $# -ge 1 && $# -le 2 ]] || die "usage: sudo bash $0 <camera-ip> [width]"
camera_ip=$1
width=${2:-1280}
# Both values are written into the YAML config, so accept only plain ones
[[ $camera_ip =~ ^[A-Za-z0-9.-]+$ ]] || die "invalid camera address: $camera_ip"
[[ $width =~ ^[1-9][0-9]{2,3}$ ]] || die "width must be a number from 100 to 9999"
[[ $(id -u) -eq 0 ]] || die "run with sudo"

case $(dpkg --print-architecture) in
  arm64) asset=go2rtc_linux_arm64 ;;
  armhf)
    if [[ $(uname -m) == armv6l ]]; then
      asset=go2rtc_linux_armv6
    else
      asset=go2rtc_linux_arm
    fi
    ;;
  *) die "unsupported architecture: $(dpkg --print-architecture)" ;;
esac

if ! command -v ffmpeg >/dev/null || ! command -v curl >/dev/null; then
  apt-get update
  apt-get install -y ffmpeg curl
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

echo "Downloading $asset..."
curl -fL -o "$tmp/go2rtc" "https://github.com/AlexxIT/go2rtc/releases/latest/download/$asset"
chmod 755 "$tmp/go2rtc"
"$tmp/go2rtc" -version || die "the downloaded go2rtc does not run"

# Nothing is installed or changed unless the camera delivers a picture
echo "Checking the camera at $camera_ip..."
timeout 30 ffmpeg -nostdin -loglevel error -rtsp_transport tcp \
  -i "rtsp://$camera_ip/live" -frames:v 1 -f null - ||
  die "no picture from rtsp://$camera_ip/live. Check the IP and that RTSP is on."

cat >"$tmp/go2rtc.yaml" <<YAML
api:
  listen: ":1984"
rtsp:
  listen: "127.0.0.1:8554"
webrtc:
  listen: ""
streams:
  buddy: rtsp://$camera_ip/live
  buddy_mjpeg: ffmpeg:buddy#video=mjpeg#width=$width#raw=-q:v 5
YAML

install -d -m 755 "$APP_DIR"
install -m 755 "$tmp/go2rtc" "$APP_DIR/go2rtc"
install -m 644 "$tmp/go2rtc.yaml" "$APP_DIR/go2rtc.yaml"
install -m 644 "$SRC_DIR/go2rtc.service" "$UNIT"
systemctl daemon-reload
systemctl enable go2rtc.service
systemctl restart go2rtc.service

echo "Waiting for a snapshot from go2rtc..."
curl -fsS -o /dev/null --retry 5 --retry-delay 2 --retry-connrefused --max-time 30 \
  "http://127.0.0.1:1984/api/frame.jpeg?src=buddy_mjpeg" ||
  die "installed, but no snapshot. See: journalctl -u go2rtc -n 50"

pi_ip=$(hostname -I | awk '{print $1}')
cat <<DONE

go2rtc is running. In OctoPrint, under Settings > Webcam & Timelapse:
  Stream URL:   http://$pi_ip:1984/api/stream.mjpeg?src=buddy_mjpeg
  Snapshot URL: http://127.0.0.1:1984/api/frame.jpeg?src=buddy_mjpeg
Browser view:   http://$pi_ip:1984/stream.html?src=buddy

go2rtc has no password. Never forward port 1984 to the internet.
DONE
