#!/bin/sh
# Watchdog for single-radio AP+STA/WDS mode:
# If the STA uplink disconnects (e.g., source AP changed channel), reload wifi
# so hostapd + wpa_supplicant resync to the source AP's new channel.

uci show wireless | grep -q "\.mode='sta'" || exit 0

STA_IF="$(iw dev | awk '/Interface/{i=$2} /type managed/{print i; exit}')"

if [ -n "$STA_IF" ] && iw dev "$STA_IF" link 2>/dev/null | grep -q "Connected to"; then
    exit 0
fi

# Double-check after 5s to avoid unnecessary reloads on brief glitches
sleep 5
STA_IF="$(iw dev | awk '/Interface/{i=$2} /type managed/{print i; exit}')"
if [ -n "$STA_IF" ] && iw dev "$STA_IF" link 2>/dev/null | grep -q "Connected to"; then
    exit 0
fi

logger -t sta-watchdog "STA (${STA_IF:-missing}) disconnected; restarting wifi to resync channel"
wifi down
sleep 2
wifi up
