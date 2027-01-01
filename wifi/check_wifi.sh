#!/bin/bash
# Restart the Wi-Fi radio if the router stops answering pings.

router_ip=$(ip route | awk '/^default/ {print $3; exit}')

if [ -n "$router_ip" ] && ping -c3 "$router_ip"; then
  echo "Wi-Fi working normally."
else
  echo "No network connection, restarting Wi-Fi."
  nmcli radio wifi off
  sleep 30
  nmcli radio wifi on
fi
