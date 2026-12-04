#!/usr/bin/env bash
set -euo pipefail

IB_VER="19.07.10"
IB_NAME="openwrt-imagebuilder-${IB_VER}-ar71xx-tiny.Linux-x86_64"
IB_URL="https://archive.openwrt.org/releases/${IB_VER}/targets/ar71xx/tiny/${IB_NAME}.tar.xz"

# Ensure Unix LF line endings and executable bits on custom files
find files -type f -exec sed -i 's/\r$//' {} +
chmod +x files/etc/uci-defaults/99-custom files/usr/bin/auto-channel.sh

if [ ! -d "$IB_NAME" ]; then
    echo "Downloading OpenWrt ${IB_VER} (ar71xx/tiny) ImageBuilder..."
    curl -fLO "$IB_URL"
    tar -xf "${IB_NAME}.tar.xz"
fi

ABS_FILES="$(pwd)/files"
cd "$IB_NAME"

# 19.07.10 is archived; switch opkg feed URLs from downloads.openwrt.org to archive.openwrt.org
sed -i 's|downloads.openwrt.org|archive.openwrt.org|g' repositories.conf

# Use luci-light (avoids luci-proto-ppp & luci-proto-ipv6 dependency conflicts)
make image PROFILE="tl-mr3420-v2" \
    PACKAGES="luci-light -opkg -ppp -ppp-mod-pppoe -odhcp6c -odhcpd-ipv6only -ip6tables -kmod-ip6tables -kmod-usb-core -kmod-usb2 -kmod-usb-ledtrig-usbport" \
    FILES="$ABS_FILES"

ls -lh bin/targets/ar71xx/tiny/*mr3420-v2*
echo "Build complete! Firmware images are in: $(pwd)/bin/targets/ar71xx/tiny/"
