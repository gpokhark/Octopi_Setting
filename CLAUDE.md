# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

Shell scripts and systemd units for a Raspberry Pi running OctoPrint. There is no build step and no test suite. The code only works on the Pi (`vcgencmd`, `pinctrl`, `nmcli`, `v4l2-ctl`, systemd).

## Commands

```bash
for f in setup.sh */*.sh; do bash -n "$f"; done   # syntax check
shellcheck setup.sh */*.sh                        # lint, if installed
systemd-analyze verify */*.service */*.timer      # on Linux, after scripts are installed
./setup.sh install|uninstall|status <feature>...  # on the Pi; features or "all"
journalctl -u <unit>                              # on the Pi; script output
```

## Architecture

`go2rtc/` is separate from `setup.sh`: its `install.sh` takes a camera IP, downloads a binary to `/opt/go2rtc` and generates the config there. Do not add it to `FEATURES`. The config in `install.sh` is repeated in the manual steps of `go2rtc/README.md`.

`setup.sh` installs everything else. Each feature folder (`camera`, `fan`, `wifi`, `reboot`) is handled by convention:

- every `*.sh` is copied to `/usr/local/bin`
- every `*.service` and `*.timer` is copied to `/etc/systemd/system`
- the timer is enabled if there is one, otherwise the service

So `ExecStart` must point to `/usr/local/bin/<script>`, script names must be unique across folders, and a folder has at most one timer (or one service if it has no timer). A new feature also needs its name in the `FEATURES` array.

Services run as root, so scripts called by them need no `sudo`.

## Constraints

- `reboot` can destroy a running print. Keep it out of `SAFE_FEATURES` (what `install all` installs) and keep the two interactive confirmations, with no flag to skip them.
- Keep personal data out of the repository: use placeholders for network names, passwords, addresses, usernames and home directory paths.
- User documentation is `README.md`, plus `go2rtc/README.md` for go2rtc. The feature table in `README.md` repeats the timer intervals and thresholds, so update both together.
