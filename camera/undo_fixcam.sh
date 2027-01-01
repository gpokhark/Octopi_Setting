#!/bin/sh
# Turn autofocus back on. Exposure and backlight settings match fixcam.sh.

v4l2-ctl -d /dev/video0 --set-ctrl=focus_automatic_continuous=1 # autofocus on
v4l2-ctl -d /dev/video0 --set-ctrl=auto_exposure=3              # aperture priority mode
v4l2-ctl -d /dev/video0 --set-ctrl=backlight_compensation=1
