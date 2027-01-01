#!/bin/sh
# Fixed focus and exposure settings for the USB camera.
# List the controls your camera supports: v4l2-ctl -d /dev/video0 --list-ctrls
# Older drivers call these controls focus_auto and exposure_auto.

v4l2-ctl -d /dev/video0 --set-ctrl=focus_automatic_continuous=0 # autofocus off
v4l2-ctl -d /dev/video0 --set-ctrl=focus_absolute=65            # tune if the image is blurry
v4l2-ctl -d /dev/video0 --set-ctrl=auto_exposure=3              # aperture priority mode
v4l2-ctl -d /dev/video0 --set-ctrl=backlight_compensation=1     # for a camera facing a window
