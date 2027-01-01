# OctoPi Settings

Scripts and systemd units for a Raspberry Pi running [OctoPrint](https://octoprint.org/).

For a Prusa Buddy3D network camera, see [Prusa Buddy3D camera](#prusa-buddy3d-camera-go2rtc). It has its own installer.

| Feature  | What it does | When it runs |
|----------|--------------|--------------|
| `camera` | Sets fixed focus and exposure on the USB camera | At boot |
| `fan`    | Turns a fan on GPIO 23 on above 48 °C | 3 min after boot, then every 5 min |
| `wifi`   | Restarts Wi-Fi if the router stops answering | 2 min after boot, then every 4 min |
| `reboot` | Reboots the Pi | Daily at 2 AM |

## Install

```bash
git clone <repo-url> Octopi_Setting
cd Octopi_Setting
./setup.sh install camera fan wifi   # pick any of these, or: all
```

> **Warning:** `reboot` restarts the Pi at 2 AM even if a print is running, and that print will fail.
> `install all` leaves it out. To install it, run `./setup.sh install reboot` in a terminal and confirm twice.

Scripts are copied to `/usr/local/bin`, so run `install` again after editing or pulling changes.

```bash
./setup.sh status fan
./setup.sh uninstall fan
journalctl -u fan-control.service -n 30   # logs for any service
sudo systemctl start fan-control.service  # run once now
```

Service names: `fixcam`, `fan-control`, `wifi-keepalive`, `daily-reboot`.

### Upgrading from an earlier layout

Run `./setup.sh install` for each feature you use. The camera service used to run from the clone directory, so it stops working until reinstalled. Also delete any old lines that call these scripts from `~/.bashrc`, `/etc/rc.local` or `sudo crontab -e`.

## Camera

This section is for a USB camera.

Needs `v4l2-ctl` (package `v4l-utils`). The values in `camera/fixcam.sh` suit one particular camera and position, so check what yours supports:

```bash
v4l2-ctl -d /dev/video0 --list-ctrls
v4l2-ctl -d /dev/video0 --all
```

To turn autofocus back on, run `camera/undo_fixcam.sh`.

To set the stream resolution and frame rate, add this to `/boot/octopi.txt`:

```bash
camera_usb_options="-r 1920x1080 -f 30"
```

## Fan

Connect the fan control to GPIO 23. To change the pin or threshold, edit `FAN_PIN` or `ON_TEMP` in `fan/check_temp.sh`. `pi_temp.sh` prints the current temperatures.

## Wi-Fi

Needs NetworkManager (`nmcli`).

A static IP address is optional. Replace the placeholders with values for your network:

```bash
nmcli connection show   # find the connection name
sudo nmcli connection modify "<connection>" ipv4.method manual \
  ipv4.addresses <static-ip>/24 ipv4.gateway <router-ip> ipv4.dns <router-ip>
sudo nmcli connection up "<connection>"
```

## Prusa Buddy3D camera (go2rtc)

Serves the camera's RTSP stream over HTTP for OctoPrint or a browser. See [go2rtc/README.md](go2rtc/README.md).
