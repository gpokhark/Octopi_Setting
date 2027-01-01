# Prusa Buddy3D camera (go2rtc)

[go2rtc](https://github.com/AlexxIT/go2rtc) runs on the Pi, reads the camera's RTSP stream and serves it over HTTP to a browser on your network or to OctoPrint. Nothing changes on the camera.

## Before you start

- Turn on RTSP streaming in the camera's web UI under **Settings**.
- Note the camera's IP address and give it a fixed lease in your router.
- The Pi needs OctoPi or Raspberry Pi OS and internet access.

## Install

On the Pi, from the root of this repository:

```bash
cd go2rtc
sudo bash install.sh <camera-ip>       # 1280 px wide
sudo bash install.sh <camera-ip> 640   # lower load on the Pi
```

The script installs `ffmpeg` if needed, downloads the latest go2rtc and checks that the camera delivers a picture before it installs and starts the service. Run it again to change the IP or width, or to update go2rtc.

## Add it to OctoPrint

In **Settings > Webcam & Timelapse** (the Classic Webcam plugin):

| Field | Value |
|---|---|
| Stream URL | `http://<pi-ip>:1984/api/stream.mjpeg?src=buddy_mjpeg` |
| Snapshot URL | `http://127.0.0.1:1984/api/frame.jpeg?src=buddy_mjpeg` |

To watch in a browser without OctoPrint, open `http://<pi-ip>:1984/stream.html?src=buddy`.

## Uninstall

```bash
sudo bash uninstall.sh   # from the go2rtc folder
```

This removes the service and `/opt/go2rtc`. `ffmpeg` stays, because OctoPrint uses it.

## Manual install

1. Install ffmpeg and go2rtc. Use `go2rtc_linux_arm64` for a 64-bit OS, `go2rtc_linux_arm` for 32-bit on a Pi 2 or newer, and `go2rtc_linux_armv6` for a Pi 1 or Zero.

   ```bash
   sudo apt-get update && sudo apt-get install -y ffmpeg curl
   sudo mkdir -p /opt/go2rtc
   sudo curl -fL -o /opt/go2rtc/go2rtc https://github.com/AlexxIT/go2rtc/releases/latest/download/go2rtc_linux_arm64
   sudo chmod 755 /opt/go2rtc/go2rtc
   ```

2. Create `/opt/go2rtc/go2rtc.yaml`:

   ```yaml
   api:
     listen: ":1984"
   rtsp:
     listen: "127.0.0.1:8554"
   webrtc:
     listen: ""
   streams:
     buddy: rtsp://<camera-ip>/live
     buddy_mjpeg: ffmpeg:buddy#video=mjpeg#width=1280#raw=-q:v 5
   ```

3. Test it before installing the service.

   ```bash
   ffprobe -rtsp_transport tcp rtsp://<camera-ip>/live      # should show a Video: line
   /opt/go2rtc/go2rtc -config /opt/go2rtc/go2rtc.yaml       # leave running
   ```

   From another computer, check that the browser, stream and snapshot URLs above work (use `<pi-ip>` for all three). Watch the `ffmpeg` CPU use with `top` on the Pi, then press Ctrl+C.

4. Install the service, from the `go2rtc` folder of this repository:

   ```bash
   sudo cp go2rtc.service /etc/systemd/system/
   sudo systemctl daemon-reload
   sudo systemctl enable --now go2rtc
   ```

## Notes

- `-q:v 5` sets the JPEG quality; lower numbers look better and use more bandwidth. Without it, `ffmpeg` uses a low default bitrate and the picture looks blocky. To change it, edit `/opt/go2rtc/go2rtc.yaml` and run `sudo systemctl restart go2rtc`. Running `install.sh` again resets it to 5.
- Converting to MJPEG takes a lot of CPU. Watch it during a print, and use width 640 if the Pi struggles.
- go2rtc has no password here, and its web page can change its configuration. Use it only on a network you trust, and never forward port 1984 to the internet.
- Logs: `journalctl -u go2rtc -f`.
