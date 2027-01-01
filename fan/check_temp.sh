#!/bin/bash
# Turn the fan on GPIO 23 on or off according to the SoC temperature.

set -euo pipefail

FAN_PIN=23
ON_TEMP=48 # degrees C

temp=$(vcgencmd measure_temp | grep -oE '[0-9]+\.[0-9]+')
temp=${temp%.*}

if [ "$temp" -gt "$ON_TEMP" ]; then
  echo "CPU ${temp}C > ${ON_TEMP}C: fan on"
  level=dh
else
  echo "CPU ${temp}C <= ${ON_TEMP}C: fan off"
  level=dl
fi

# On older OS releases without pinctrl, use raspi-gpio with the same arguments
pinctrl set "$FAN_PIN" op
pinctrl set "$FAN_PIN" "$level"
